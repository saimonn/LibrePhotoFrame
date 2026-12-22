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
      switch (rotation) {
        case 1:
        case 90:
          return 90;
        case 2:
        case 180:
          return 180;
        case 3:
        case 270:
          return 270;
        case 0:
        default:
          return 0;
      }
    } catch (e) {
      debugPrint('Error reading display rotation: $e');
      return 0;
    }
  }
}
