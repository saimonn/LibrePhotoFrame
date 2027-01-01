import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DisplayMetrics {
  const DisplayMetrics({
    required this.xdpi,
    required this.ydpi,
    required this.density,
    required this.widthPx,
    required this.heightPx,
    required this.rotationDegrees,
  });

  final double xdpi;
  final double ydpi;
  final double density;
  final int widthPx;
  final int heightPx;
  final int rotationDegrees;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DisplayMetrics &&
          other.xdpi == xdpi &&
          other.ydpi == ydpi &&
          other.density == density &&
          other.widthPx == widthPx &&
          other.heightPx == heightPx &&
          other.rotationDegrees == rotationDegrees;

  @override
  int get hashCode => Object.hash(
        xdpi,
        ydpi,
        density,
        widthPx,
        heightPx,
        rotationDegrees,
      );
}

class DisplayRotationService {
  static const _channel = MethodChannel(
    'io.github.saimonn.librephotoframe/display_rotation',
  );

  static bool get isSupported => Platform.isAndroid;

  static Future<DisplayMetrics?> currentDisplayMetrics() async {
    if (!isSupported) return null;

    try {
      final data = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getDisplayMetrics',
      );
      if (data == null) return null;

      double asDouble(Object? value) => (value as num?)?.toDouble() ?? 0.0;
      int asInt(Object? value) => (value as num?)?.toInt() ?? 0;

      final xdpi = asDouble(data['xdpi']);
      final ydpi = asDouble(data['ydpi']);
      final density = asDouble(data['density']);
      final widthPx = asInt(data['widthPx']);
      final heightPx = asInt(data['heightPx']);
      final rotation = asInt(data['rotation']);

      if (xdpi <= 0 || ydpi <= 0 || density <= 0 || widthPx <= 0 || heightPx <= 0) {
        return null;
      }

      return DisplayMetrics(
        xdpi: xdpi,
        ydpi: ydpi,
        density: density,
        widthPx: widthPx,
        heightPx: heightPx,
        rotationDegrees: rotation,
      );
    } catch (e) {
      debugPrint('Error reading display metrics: $e');
      return null;
    }
  }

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
