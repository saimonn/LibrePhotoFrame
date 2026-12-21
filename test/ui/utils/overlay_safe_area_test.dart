import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/ui/utils/overlay_safe_area.dart';

void main() {
  const insets = OverlaySafeAreaInsets(
    left: 10,
    top: 20,
    right: 30,
    bottom: 40,
  );

  group('OverlaySafeAreaInsets.resolve', () {
    test('rotation 0 keeps the physical edges', () {
      expect(
        insets.resolve(0, 2),
        const EdgeInsets.only(left: 5, top: 10, right: 15, bottom: 20),
      );
    });

    test('rotation 90 maps physical edges to the rotated layout', () {
      expect(
        insets.resolve(90, 2),
        const EdgeInsets.only(left: 20, top: 5, right: 10, bottom: 15),
      );
    });

    test('rotation 180 maps physical edges to the rotated layout', () {
      expect(
        insets.resolve(180, 2),
        const EdgeInsets.only(left: 15, top: 20, right: 5, bottom: 10),
      );
    });

    test('rotation 270 maps physical edges to the rotated layout', () {
      expect(
        insets.resolve(270, 2),
        const EdgeInsets.only(left: 10, top: 15, right: 20, bottom: 5),
      );
    });

    test('invalid density falls back to one', () {
      expect(
        insets.resolve(0, 0),
        const EdgeInsets.only(left: 10, top: 20, right: 30, bottom: 40),
      );
    });
  });
}
