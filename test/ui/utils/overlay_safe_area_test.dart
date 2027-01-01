import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/ui/utils/overlay_safe_area.dart';

void main() {
  const density = 1.5;
  const xdpi = 225.78;
  const ydpi = 225.78;
  const logicalPerMm = 225.78 / (25.4 * 1.5);
  const nativePortrait = Size(800, 1280);
  const landscape = Size(1280, 800);

  const edges = OverlaySafeAreaInsets(
    mode: 'edges',
    leftMm: 10,
    topMm: 20,
    rightMm: 30,
    bottomMm: 40,
  );

  void expectEdgeInsetsClose(EdgeInsets actual, EdgeInsets expected) {
    expect(actual.left, closeTo(expected.left, 0.01));
    expect(actual.top, closeTo(expected.top, 0.01));
    expect(actual.right, closeTo(expected.right, 0.01));
    expect(actual.bottom, closeTo(expected.bottom, 0.01));
  }

  group('nativePhysicalDpi', () {
    test('keeps native axes independent of rotation', () {
      expect(nativePhysicalDpi(xdpi: 100, ydpi: 200), (xdpi: 100, ydpi: 200));
    });
  });

  group('OverlaySafeAreaInsets.resolve anisotropic axes', () {
    test('uses native xdpi for left/right and ydpi for top/bottom after rotation', () {
      expectEdgeInsetsClose(
        edges.resolve(
          rotationDegrees: 90,
          density: density,
          xdpi: 200,
          ydpi: 100,
          screenSize: landscape,
        ),
        EdgeInsets.fromLTRB(
          40 * 100 / (25.4 * density),
          10 * 200 / (25.4 * density),
          20 * 100 / (25.4 * density),
          30 * 200 / (25.4 * density),
        ),
      );
    });
  });

  group('OverlaySafeAreaInsets.resolve edges', () {
    test('rotation 0 keeps the physical native edges', () {
      expectEdgeInsetsClose(
        edges.resolve(
          rotationDegrees: 0,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: nativePortrait,
        ),
        EdgeInsets.fromLTRB(
          10 * logicalPerMm,
          20 * logicalPerMm,
          30 * logicalPerMm,
          40 * logicalPerMm,
        ),
      );
    });

    test('rotation 90 maps native edges to the rotated layout', () {
      expectEdgeInsetsClose(
        edges.resolve(
          rotationDegrees: 90,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: landscape,
        ),
        EdgeInsets.fromLTRB(
          40 * logicalPerMm,
          10 * logicalPerMm,
          20 * logicalPerMm,
          30 * logicalPerMm,
        ),
      );
    });

    test('rotation 180 maps native edges to the rotated layout', () {
      expectEdgeInsetsClose(
        edges.resolve(
          rotationDegrees: 180,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: nativePortrait,
        ),
        EdgeInsets.fromLTRB(
          30 * logicalPerMm,
          40 * logicalPerMm,
          10 * logicalPerMm,
          20 * logicalPerMm,
        ),
      );
    });

    test('rotation 270 maps native edges to the rotated layout', () {
      expectEdgeInsetsClose(
        edges.resolve(
          rotationDegrees: 270,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: landscape,
        ),
        EdgeInsets.fromLTRB(
          20 * logicalPerMm,
          30 * logicalPerMm,
          40 * logicalPerMm,
          10 * logicalPerMm,
        ),
      );
    });

    test('invalid density falls back to one with 160 dpi', () {
      final inset = edges.resolve(rotationDegrees: 0, density: 0);
      expect(inset.left, closeTo(10 * 160 / 25.4, 0.01));
    });

    test('insets exceeding the display are scaled down proportionally', () {
      final padding = edges.resolve(
        rotationDegrees: 0,
        density: density,
        xdpi: xdpi,
        ydpi: ydpi,
        screenSize: const Size(10, 10),
      );
      expect(padding.left + padding.right, closeTo(10, 0.01));
      expect(padding.top + padding.bottom, closeTo(10, 0.01));
    });
  });

  group('OverlaySafeAreaInsets.resolve window', () {
    const window = OverlaySafeAreaInsets(
      mode: 'window',
      windowWidthMm: defaultOverlayWindowWidthMm,
      windowHeightMm: defaultOverlayWindowHeightMm,
    );

    test('centers a 130x180 mm window on a 135x216 mm landscape display', () {
      expectEdgeInsetsClose(
        window.resolve(
          rotationDegrees: 90,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: landscape,
        ),
        EdgeInsets.fromLTRB(
          (216 - 180) / 2 * logicalPerMm,
          (135 - 130) / 2 * logicalPerMm,
          (216 - 180) / 2 * logicalPerMm,
          (135 - 130) / 2 * logicalPerMm,
        ),
      );
    });

    test('clamps windows larger than the display to full screen', () {
      expectEdgeInsetsClose(
        const OverlaySafeAreaInsets(
          mode: 'window',
          windowWidthMm: 300,
          windowHeightMm: 300,
        ).resolve(
          rotationDegrees: 0,
          density: density,
          xdpi: xdpi,
          ydpi: ydpi,
          screenSize: nativePortrait,
        ),
        EdgeInsets.zero,
      );
    });
  });
}
