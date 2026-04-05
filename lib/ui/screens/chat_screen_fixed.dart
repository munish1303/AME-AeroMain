import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/maintenance_models.dart';
import '../../services/chat_service.dart';
import '../../services/database_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final TextEditingController _controller;
  late final ScrollController _scrollController;
  final ChatService _chatService = ChatService();
  final List<ChatMessage> _messages = [];
  String _userMode = 'engineer';
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _scrollController = ScrollController();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    final db = context.read<DatabaseService>();
    await _chatService.init(db);
    _chatService.userMode = _userMode;

    final history = await _chatService.getChatHistory();
    if (!mounted) return;

    setState(() {
      _messages
        ..clear()
        ..addAll(
          history.isEmpty
              ? [
                  ChatMessage(
                    text:
                        'Hi! I\'m AeroAssistant, your ${_userMode == 'engineer' ? 'Engineering' : 'Aircraft'} AI Assistant. How can I help you today?',
                    isUser: false,
                  ),
                ]
              : history,
        );
      _isInitializing = false;
    });
  }

  void _switchMode() {
    setState(() {
      _userMode = _userMode == 'engineer' ? 'passenger' : 'engineer';
      _chatService.userMode = _userMode;
      _isInitializing = true;
    });
    _initializeChat();
  }

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text.trim();
    _controller.clear();

    setState(() {
      _messages.add(ChatMessage(text: userMessage, isUser: true));
    });
    _scrollToBottom();

    try {
      final response = await _chatService.getResponse(userMessage);
      if (!mounted) return;

      setState(() {
        _messages.add(ChatMessage(text: response, isUser: false));
      });

      await _chatService.saveChatMessage(userMessage, response);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(
            text: 'Error processing request: ${e.toString()}',
            isUser: false,
          ),
        );
      });
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Text(
                'Aero',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              Text(
                'Assistant',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFFFC107),
                ),
              ),
            ],
          ),
          elevation: 1,
          backgroundColor: AppTheme.primaryColor,
          actions: [
            Tooltip(
              message: _chatService.ollamaInitialized
                  ? 'Ollama Connected (AI Powered)'
                  : 'Ollama Offline (Keyword Search)',
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 12.h),
                child: Row(
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _chatService.ollamaInitialized
                            ? const Color(0xFF00FF00)
                            : Colors.grey,
                        boxShadow: _chatService.ollamaInitialized
                            ? [
                                BoxShadow(
                                  color:
                                      const Color(0xFF00FF00).withOpacity(0.6),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                ),
                              ]
                            : [],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Tooltip(
              message:
                  'Switch to ${_userMode == 'engineer' ? 'Passenger' : 'Engineer'} Mode',
              child: IconButton(
                icon: Icon(
                  _userMode == 'engineer' ? Icons.person : Icons.engineering,
                ),
                onPressed: _switchMode,
                tooltip: 'Switch Mode',
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _isInitializing && _messages.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        controller: _scrollController,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 12.h,
                        ),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) =>
                            _buildMessageBubble(_messages[index]),
                      ),
              ),
              _buildInputArea(),
            ],
          ),
        ),
      );

  Widget _buildMessageBubble(ChatMessage message) {
    final timeFormat = DateFormat('HH:mm');
    final timestamp = timeFormat.format(message.timestamp);

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Align(
        alignment:
            message.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (!message.isUser)
              _buildAIResponseBubble(message.text)
            else
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                constraints: BoxConstraints(
                  maxWidth: 0.75 * MediaQuery.of(context).size.width,
                ),
                child: SelectableText(
                  message.text,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: 4.h, left: 12.w, right: 12.w),
              child: Text(
                timestamp,
                style: TextStyle(
                  fontSize: 8.sp,
                  color: AppTheme.textGrey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIResponseBubble(String text) => Container(
        padding: EdgeInsets.all(12.w),
        constraints: BoxConstraints(
          maxWidth: 0.8 * MediaQuery.of(context).size.width,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: SelectableText.rich(
          TextSpan(
            children: _buildMarkdownSpans(
              text,
              TextStyle(
                color: Colors.black,
                fontSize: 10.sp,
                height: 1.5,
              ),
            ),
          ),
        ),
      );

  List<InlineSpan> _buildMarkdownSpans(String text, TextStyle baseStyle) {
    final normalized = text.replaceAll('\r\n', '\n');
    final lines = normalized.split('\n');
    final spans = <InlineSpan>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trimLeft();
      final isBullet = trimmed.startsWith('* ') || trimmed.startsWith('- ');

      if (isBullet) {
        spans.add(
          TextSpan(
            text: '• ',
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryColor,
            ),
          ),
        );
        spans.addAll(_parseBoldSegments(trimmed.substring(2), baseStyle));
      } else {
        spans.addAll(_parseBoldSegments(line, baseStyle));
      }

      if (i < lines.length - 1) {
        spans.add(const TextSpan(text: '\n'));
      }
    }

    return spans;
  }

  List<TextSpan> _parseBoldSegments(String text, TextStyle baseStyle) {
    final spans = <TextSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    var start = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(
          TextSpan(
            text: text.substring(start, match.start),
            style: baseStyle,
          ),
        );
      }

      final boldText = match.group(1);
      if (boldText != null && boldText.isNotEmpty) {
        spans.add(
          TextSpan(
            text: boldText,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }
      start = match.end;
    }

    if (start < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(start),
          style: baseStyle,
        ),
      );
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(text: text, style: baseStyle));
    }

    return spans;
  }

  Widget _buildInputArea() => Container(
        padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE8E8E8), width: 1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: 'Ask a question...',
                  hintStyle: TextStyle(
                    fontSize: 10.sp,
                    color: const Color(0xFFAAAAAA),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide:
                        const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide:
                        const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: const BorderSide(
                      color: AppTheme.primaryColor,
                      width: 2,
                    ),
                  ),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                ),
                style: TextStyle(fontSize: 10.5.sp),
                minLines: 1,
                maxLines: 3,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              height: 42.h,
              width: 42.h,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _sendMessage,
                  borderRadius: BorderRadius.circular(8.r),
                  child: Center(
                    child: Icon(
                      Icons.send,
                      size: 18.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
