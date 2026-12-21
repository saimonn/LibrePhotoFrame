import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DisplayRotationService {
  static const _channel = MethodChannel(
    'io.github.saimonn.librephotoframe/display_rotation',
  );

  static bool get isSupported => Platform.isAndroid;

  static Future<int> currentRotation() async {
    if (!isSupported) return 0;

    try {
      final rotation = await _channel.invokeMethod<int>('getRotation') ?? 0;
      return rotation == 90 || rotation == 180 || rotation == 270
          ? rotation
          : 0;
    } catch (e) {
      debugPrint('Error reading display rotation: $e');
      return 0;
    }
  }
}
