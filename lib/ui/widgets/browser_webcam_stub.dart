import 'dart:typed_data';

import 'package:flutter/material.dart';

class BrowserWebcamController {
  bool get isSupported => false;
  bool get isReady => false;
  String? get errorMessage => 'Browser webcam preview is only supported on web.';

  Future<void> initialize() async {}

  Future<Uint8List?> captureFrame() async => null;

  Future<void> dispose() async {}

  Widget buildView() => const SizedBox.shrink();
}

BrowserWebcamController createBrowserWebcamController() =>
    BrowserWebcamController();
