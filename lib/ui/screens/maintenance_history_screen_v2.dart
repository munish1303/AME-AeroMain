import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/maintenance_models.dart';
import '../../services/database_service.dart';

class MaintenanceHistoryScreen extends StatefulWidget {
  const MaintenanceHistoryScreen({super.key});

  @override
  State<MaintenanceHistoryScreen> createState() =>
      _MaintenanceHistoryScreenState();
}

class _MaintenanceHistoryScreenState extends State<MaintenanceHistoryScreen>
    with TickerProviderStateMixin {
  late DatabaseService _db;
  late Future<List<MaintenanceLog>> _logsFuture;
  late Future<List<Map<String, dynamic>>> _historyFuture;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _db = Provider.of<DatabaseService>(context, listen: false);
    _tabController = TabController(length: 2, vsync: this);
    _refreshData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshData() {
    _logsFuture = _db.getLogs();
    _historyFuture = _db.getHistory(limit: 100);
  }

  Future<void> _handleRefresh() async {
    setState(_refreshData);
    await Future.wait([_logsFuture, _historyFuture]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0A1929),
        appBar: AppBar(
          title: const Text('Maintenance History'),
          backgroundColor: const Color(0xFF0A1929),
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFF00D4FF),
            labelColor: const Color(0xFF00D4FF),
            unselectedLabelColor: const Color(0xFF8FA3B8),
            tabs: const [
              Tab(text: 'Maintenance Logs'),
              Tab(text: 'Activity History'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh history',
              onPressed: () {
                setState(_refreshData);
              },
            ),
          ],
        ),
        body: Container(
          color: const Color(0xFF0A1929),
          child: TabBarView(
            controller: _tabController,
            children: [
              FutureBuilder<List<MaintenanceLog>>(
                future: _logsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildStateMessage(
                      icon: Icons.error_outline,
                      title: 'Unable to load maintenance logs',
                      subtitle: 'Pull to refresh and try again.',
                      color: AppTheme.errorColor,
                    );
                  }

                  final logs = snapshot.data ?? [];
                  if (logs.isEmpty) {
                    return _buildRefreshWrapper(
                      child: _buildStateMessage(
                        icon: Icons.build_circle_outlined,
                        title: 'No maintenance records yet',
                        subtitle:
                            'Start a maintenance procedure and completed logs will appear here.',
                        color: const Color(0xFF00D4FF),
                      ),
                    );
                  }

                  return _buildRefreshWrapper(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 24.h),
                      itemCount: logs.length,
                      itemBuilder: (context, index) =>
                          _buildLogCard(logs[index]),
                    ),
                  );
                },
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _historyFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildStateMessage(
                      icon: Icons.error_outline,
                      title: 'Unable to load activity history',
                      subtitle: 'Pull to refresh and try again.',
                      color: AppTheme.errorColor,
                    );
                  }

                  final history = snapshot.data ?? [];
                  if (history.isEmpty) {
                    return _buildRefreshWrapper(
                      child: _buildStateMessage(
                        icon: Icons.history_outlined,
                        title: 'No activity history yet',
                        subtitle:
                            'Chat searches and maintenance activity will appear here.',
                        color: const Color(0xFFFFB020),
                      ),
                    );
                  }

                  return _buildRefreshWrapper(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 24.h),
                      itemCount: history.length,
                      itemBuilder: (context, index) =>
                          _buildHistoryCard(history[index]),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );

  Widget _buildRefreshWrapper({required Widget child}) => RefreshIndicator(
        color: const Color(0xFF00D4FF),
        backgroundColor: const Color(0xFF13293D),
        onRefresh: _handleRefresh,
        child: child,
      );

  Widget _buildStateMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) =>
      ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 120.h),
          Icon(icon, size: 52.sp, color: color),
          SizedBox(height: 16.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                color: const Color(0xFF8FA3B8),
              ),
            ),
          ),
        ],
      );

  Widget _buildLogCard(MaintenanceLog log) {
    final duration = log.endTime?.difference(log.startTime);
    final dateFormat = DateFormat('dd MMM yyyy');
    final timeFormat = DateFormat('HH:mm');
    final isCompleted = log.status.toLowerCase() == 'completed';
    final accentColor =
        isCompleted ? const Color(0xFF1DB954) : const Color(0xFFFFB020);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: const Color(0xFF13293D),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: accentColor.withOpacity(0.5), width: 1.2),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.procedureId,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'Technician: ${log.technician}',
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: const Color(0xFF8FA3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(999.r),
                    border: Border.all(color: accentColor.withOpacity(0.45)),
                  ),
                  child: Text(
                    log.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: [
                _buildMetricChip(Icons.event_outlined,
                    dateFormat.format(log.startTime), accentColor),
                _buildMetricChip(
                    Icons.schedule_outlined,
                    '${timeFormat.format(log.startTime)} - ${timeFormat.format(log.endTime ?? DateTime.now())}',
                    accentColor),
                _buildMetricChip(
                    Icons.format_list_numbered,
                    '${log.stepLogs.where((step) => step.completed).length}/${log.stepLogs.length} steps',
                    accentColor),
                _buildMetricChip(Icons.photo_library_outlined,
                    '${log.imagePaths.length} photos', accentColor),
                if (duration != null)
                  _buildMetricChip(Icons.timer_outlined,
                      '${duration.inMinutes} min', accentColor),
              ],
            ),
            if ((log.notes ?? '').trim().isNotEmpty) ...[
              SizedBox(height: 14.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2233),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notes',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      log.notes!,
                      style: TextStyle(
                        fontSize: 10.sp,
                        height: 1.4,
                        color: const Color(0xFFD8E3EC),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.description_outlined,
                    label: 'Report',
                    onPressed: () => _showReport(log),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.photo_library_outlined,
                    label: 'Images',
                    onPressed: () => _showImages(log),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.ios_share_outlined,
                    label: 'Export',
                    onPressed: () => _exportLog(log),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricChip(IconData icon, String label, Color accentColor) =>
      Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: const Color(0xFF0F2233),
          borderRadius: BorderRadius.circular(999.r),
          border: Border.all(color: accentColor.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.sp, color: accentColor),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFD8E3EC),
              ),
            ),
          ],
        ),
      );

  Widget _buildHistoryCard(Map<String, dynamic> history) {
    final timestamp = DateTime.tryParse(history['timestamp'] as String? ?? '');
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final query = history['query'] as String? ?? '';
    final type = history['type'] as String? ?? 'search';

    IconData typeIcon = Icons.search_outlined;
    Color typeColor = const Color(0xFF00D4FF);
    String typeLabel = 'Search';

    switch (type) {
      case 'technical':
        typeIcon = Icons.precision_manufacturing_outlined;
        typeColor = const Color(0xFFFF8C42);
        typeLabel = 'Technical';
        break;
      case 'error':
        typeIcon = Icons.error_outline;
        typeColor = const Color(0xFFFF5A5F);
        typeLabel = 'Issue';
        break;
      case 'procedure':
        typeIcon = Icons.assignment_turned_in_outlined;
        typeColor = const Color(0xFF1DB954);
        typeLabel = 'Procedure';
        break;
      default:
        typeIcon = Icons.search_outlined;
        typeColor = const Color(0xFF00D4FF);
        typeLabel = 'Search';
    }

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: const Color(0xFF13293D),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFF204865), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(typeIcon, size: 18.sp, color: typeColor),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(999.r),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w700,
                            color: typeColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        timestamp != null
                            ? dateFormat.format(timestamp.toLocal())
                            : 'Unknown time',
                        style: TextStyle(
                          fontSize: 9.sp,
                          color: const Color(0xFF8FA3B8),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    query,
                    style: TextStyle(
                      fontSize: 11.sp,
                      height: 1.45,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 14.sp),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF00D4FF),
          side: const BorderSide(color: Color(0xFF204865)),
          padding: EdgeInsets.symmetric(vertical: 10.h),
        ),
      );

  void _showReport(MaintenanceLog log) {
    final completedSteps = log.stepLogs.where((step) => step.completed).length;
    final report = '''
Procedure: ${log.procedureId}
Technician: ${log.technician}
Status: ${log.status}
Started: ${DateFormat('dd MMM yyyy HH:mm').format(log.startTime.toLocal())}
Completed Steps: $completedSteps/${log.stepLogs.length}
Captured Photos: ${log.imagePaths.length}

Notes:
${(log.notes ?? 'No notes recorded').trim()}
''';

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Maintenance Report'),
        content: SingleChildScrollView(child: Text(report)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showImages(MaintenanceLog log) {
    if (log.imagePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No images captured for this procedure.')),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Captured Images'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: log.imagePaths.length,
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: Text('Image ${index + 1}: ${log.imagePaths[index]}'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _exportLog(MaintenanceLog log) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export prepared for ${log.procedureId}.'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }
}
