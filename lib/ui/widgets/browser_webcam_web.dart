import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class BrowserWebcamController {
  BrowserWebcamController()
      : _viewType = 'browser-webcam-${DateTime.now().microsecondsSinceEpoch}' {
    _videoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..controls = false
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.border = '0'
      ..style.backgroundColor = '#091521';

    _container = html.DivElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.overflow = 'hidden'
      ..style.borderRadius = '18px'
      ..append(_videoElement);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (viewId) => _container,
    );
  }

  final String _viewType;
  late final html.VideoElement _videoElement;
  late final html.DivElement _container;
  html.MediaStream? _stream;
  bool _isReady = false;
  String? _errorMessage;

  bool get isSupported => true;
  bool get isReady => _isReady;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    await dispose();

    try {
      final mediaDevices = html.window.navigator.mediaDevices;
      if (mediaDevices == null) {
        _errorMessage = 'Camera access is not available in this browser.';
        _isReady = false;
        return;
      }

      final stream = await mediaDevices.getUserMedia(
        <String, dynamic>{
          'video': <String, dynamic>{
            'facingMode': 'user',
            'width': <String, int>{'ideal': 1280},
            'height': <String, int>{'ideal': 720},
          },
          'audio': false,
        },
      );

      _stream = stream;
      _videoElement.srcObject = stream;
      await _videoElement.play();
      _isReady = true;
      _errorMessage = null;
    } catch (error) {
      _isReady = false;
      _errorMessage =
          'Chrome could not start the webcam. Allow camera permission and close other apps using the camera.';
    }
  }

  Future<Uint8List?> captureFrame() async {
    if (!_isReady) return null;

    final width = _videoElement.videoWidth;
    final height = _videoElement.videoHeight;
    if (width <= 0 || height <= 0) return null;

    final canvas = html.CanvasElement()
      ..width = width
      ..height = height;

    final context = canvas.context2D;
    if (context == null) return null;

    context.drawImage(_videoElement, 0, 0);
    final dataUrl = canvas.toDataUrl('image/jpeg', 0.92);
    return UriData.parse(dataUrl).contentAsBytes();
  }

  Future<void> dispose() async {
    final tracks = _stream?.getTracks() ?? const <html.MediaStreamTrack>[];
    for (final track in tracks) {
      track.stop();
    }
    _stream = null;
    _videoElement.srcObject = null;
    _isReady = false;
  }

  Widget buildView() => HtmlElementView(viewType: _viewType);
}

BrowserWebcamController createBrowserWebcamController() =>
    BrowserWebcamController();
