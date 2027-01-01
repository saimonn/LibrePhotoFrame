import 'package:flutter/material.dart';

const int defaultOverlayWindowWidthMm = 130;
const int defaultOverlayWindowHeightMm = 180;

({double xdpi, double ydpi}) nativePhysicalDpi({
  required double xdpi,
  required double ydpi,
}) {
  return (xdpi: xdpi, ydpi: ydpi);
}

class OverlaySafeAreaInsets {
  const OverlaySafeAreaInsets({
    this.mode = 'edges',
    this.leftMm = 0,
    this.topMm = 0,
    this.rightMm = 0,
    this.bottomMm = 0,
    this.windowWidthMm = defaultOverlayWindowWidthMm,
    this.windowHeightMm = defaultOverlayWindowHeightMm,
  });

  final String mode;
  final int leftMm;
  final int topMm;
  final int rightMm;
  final int bottomMm;
  final int windowWidthMm;
  final int windowHeightMm;

  EdgeInsets resolve({
    required int rotationDegrees,
    required double density,
    double? xdpi,
    double? ydpi,
    Size? screenSize,
  }) {
    final scale = density > 0 ? density : 1.0;
    final rotation = ((rotationDegrees % 360) + 360) % 360;
    final swapped = rotation == 90 || rotation == 270;

    final physicalDpi = nativePhysicalDpi(
      xdpi: xdpi != null && xdpi > 0 ? xdpi : scale * 160.0,
      ydpi: ydpi != null && ydpi > 0 ? ydpi : scale * 160.0,
    );

    final logicalPerMmX = physicalDpi.xdpi / (25.4 * scale);
    final logicalPerMmY = physicalDpi.ydpi / (25.4 * scale);

    final nativeLogicalWidth = swapped ? screenSize?.height : screenSize?.width;
    final nativeLogicalHeight = swapped ? screenSize?.width : screenSize?.height;

    double l;
    double t;
    double r;
    double b;

    if (mode == 'window') {
      if (nativeLogicalWidth == null ||
          nativeLogicalHeight == null ||
          nativeLogicalWidth <= 0 ||
          nativeLogicalHeight <= 0) {
        return EdgeInsets.zero;
      }

      final displayWidthMm = nativeLogicalWidth / logicalPerMmX;
      final displayHeightMm = nativeLogicalHeight / logicalPerMmY;
      final wMm = windowWidthMm.clamp(0, displayWidthMm).toDouble();
      final hMm = windowHeightMm.clamp(0, displayHeightMm).toDouble();
      l = r = (nativeLogicalWidth - wMm * logicalPerMmX) / 2.0;
      t = b = (nativeLogicalHeight - hMm * logicalPerMmY) / 2.0;
    } else {
      l = leftMm.clamp(0, 100000).toDouble() * logicalPerMmX;
      t = topMm.clamp(0, 100000).toDouble() * logicalPerMmY;
      r = rightMm.clamp(0, 100000).toDouble() * logicalPerMmX;
      b = bottomMm.clamp(0, 100000).toDouble() * logicalPerMmY;

      if (nativeLogicalWidth != null && nativeLogicalWidth > 0) {
        final total = l + r;
        if (total > nativeLogicalWidth) {
          final factor = nativeLogicalWidth / total;
          l *= factor;
          r *= factor;
        }
      }
      if (nativeLogicalHeight != null && nativeLogicalHeight > 0) {
        final total = t + b;
        if (total > nativeLogicalHeight) {
          final factor = nativeLogicalHeight / total;
          t *= factor;
          b *= factor;
        }
      }
    }

    return _rotateLogical(
      left: l,
      top: t,
      right: r,
      bottom: b,
      rotation: rotation,
    );
  }

  EdgeInsets _rotateLogical({
    required double left,
    required double top,
    required double right,
    required double bottom,
    required int rotation,
  }) {
    switch (rotation) {
      case 90:
        return EdgeInsets.fromLTRB(bottom, left, top, right);
      case 180:
        return EdgeInsets.fromLTRB(right, bottom, left, top);
      case 270:
        return EdgeInsets.fromLTRB(top, right, bottom, left);
      case 0:
      default:
        return EdgeInsets.fromLTRB(left, top, right, bottom);
    }
  }
}
