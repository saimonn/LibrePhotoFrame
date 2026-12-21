import 'package:flutter/material.dart';

class OverlaySafeAreaInsets {
  const OverlaySafeAreaInsets({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final int left;
  final int top;
  final int right;
  final int bottom;

  EdgeInsets resolve(int rotationDegrees, double devicePixelRatio) {
    final scale = devicePixelRatio > 0 ? devicePixelRatio : 1.0;
    final l = left / scale;
    final t = top / scale;
    final r = right / scale;
    final b = bottom / scale;

    switch (rotationDegrees % 360) {
      case 90:
        return EdgeInsets.only(left: b, top: l, right: t, bottom: r);
      case 180:
        return EdgeInsets.only(left: r, top: b, right: l, bottom: t);
      case 270:
        return EdgeInsets.only(left: t, top: r, right: b, bottom: l);
      case 0:
      default:
        return EdgeInsets.only(left: l, top: t, right: r, bottom: b);
    }
  }
}
