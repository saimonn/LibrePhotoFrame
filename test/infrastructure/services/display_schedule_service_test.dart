import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/domain/interfaces/display_controller.dart';
import 'package:libre_photo_frame/infrastructure/services/display_schedule_service.dart';

void main() {
  group('DisplaySchedule.shouldWakeForScreenOn', () {
    final now = DateTime(2026, 1, 1, 23, 0);

    test('returns true during night mode when display is off', () {
      final result = DisplaySchedule.shouldWakeForScreenOn(
        scheduleEnabled: true,
        nightTapWakeMinutes: 10,
        isNight: true,
        isDisplayOff: true,
        useNativeScreenOff: false,
        wakeUntil: null,
        now: now,
      );

      expect(result, isTrue);
    });

    test('returns false during daytime', () {
      final result = DisplaySchedule.shouldWakeForScreenOn(
        scheduleEnabled: true,
        nightTapWakeMinutes: 10,
        isNight: false,
        isDisplayOff: false,
        useNativeScreenOff: false,
        wakeUntil: null,
        now: now,
      );

      expect(result, isFalse);
    });

    test('returns false when wake window is already active', () {
      final result = DisplaySchedule.shouldWakeForScreenOn(
        scheduleEnabled: true,
        nightTapWakeMinutes: 10,
        isNight: true,
        isDisplayOff: true,
        useNativeScreenOff: false,
        wakeUntil: now.add(const Duration(minutes: 3)),
        now: now,
      );

      expect(result, isFalse);
    });

    test('returns false when schedule or wake duration is disabled', () {
      expect(
        DisplaySchedule.shouldWakeForScreenOn(
          scheduleEnabled: false,
          nightTapWakeMinutes: 10,
          isNight: true,
          isDisplayOff: true,
          useNativeScreenOff: false,
          wakeUntil: null,
          now: now,
        ),
        isFalse,
      );
      expect(
        DisplaySchedule.shouldWakeForScreenOn(
          scheduleEnabled: true,
          nightTapWakeMinutes: 0,
          isNight: true,
          isDisplayOff: true,
          useNativeScreenOff: false,
          wakeUntil: null,
          now: now,
        ),
        isFalse,
      );
    });

    test('allows native night mode wake when overlay is not active', () {
      final result = DisplaySchedule.shouldWakeForScreenOn(
        scheduleEnabled: true,
        nightTapWakeMinutes: 10,
        isNight: true,
        isDisplayOff: false,
        useNativeScreenOff: true,
        wakeUntil: null,
        now: now,
      );

      expect(result, isTrue);
    });
  });

  group('DisplaySchedule.isActiveAt', () {
    test('handles normal and midnight-spanning ranges', () {
      const day = DisplaySchedule(
        startTime: TimeOfDay(hour: 8, minute: 0),
        endTime: TimeOfDay(hour: 22, minute: 0),
        mode: DisplayMode.normal,
      );
      const night = DisplaySchedule(
        startTime: TimeOfDay(hour: 22, minute: 0),
        endTime: TimeOfDay(hour: 7, minute: 0),
        mode: DisplayMode.off,
      );

      expect(day.isActiveAt(DateTime(2026, 1, 1, 12, 0)), isTrue);
      expect(day.isActiveAt(DateTime(2026, 1, 1, 23, 0)), isFalse);
      expect(night.isActiveAt(DateTime(2026, 1, 1, 23, 0)), isTrue);
      expect(night.isActiveAt(DateTime(2026, 1, 1, 6, 0)), isTrue);
      expect(night.isActiveAt(DateTime(2026, 1, 1, 12, 0)), isFalse);
    });
  });
}
