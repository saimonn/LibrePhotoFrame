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

  group('resolveDisplayWindow', () {
    DisplayWindow window(DateTime now, {
      int dayStartHour = 8,
      int nightStartHour = 22,
      int? fridaySaturdayNightStartHour,
    }) {
      return resolveDisplayWindow(
        now: now,
        dayStartHour: dayStartHour,
        dayStartMinute: 0,
        nightStartHour: nightStartHour,
        nightStartMinute: 0,
        fridaySaturdayNightStartHour: fridaySaturdayNightStartHour,
        fridaySaturdayNightStartMinute: fridaySaturdayNightStartHour == null ? null : 0,
      );
    }

    test('resolves typical overnight schedule with future transitions', () {
      final day = window(DateTime(2026, 7, 1, 12, 0));
      expect(day.isNight, isFalse);
      expect(day.nextTransition, DateTime(2026, 7, 1, 22, 0));

      final evening = window(DateTime(2026, 7, 1, 23, 0));
      expect(evening.isNight, isTrue);
      expect(evening.nextTransition, DateTime(2026, 7, 2, 8, 0));

      final earlyMorning = window(DateTime(2026, 7, 2, 3, 0));
      expect(earlyMorning.isNight, isTrue);
      expect(earlyMorning.nextTransition, DateTime(2026, 7, 2, 8, 0));

      final wakeUp = window(DateTime(2026, 7, 2, 8, 0));
      expect(wakeUp.isNight, isFalse);
      expect(wakeUp.nextTransition, DateTime(2026, 7, 2, 22, 0));
    });

    test('never schedules a wake-up in the past when night starts before day', () {
      final night = window(DateTime(2026, 7, 1, 7, 0), nightStartHour: 6);
      expect(night.isNight, isTrue);
      expect(night.nextTransition, DateTime(2026, 7, 1, 8, 0));

      final day = window(DateTime(2026, 7, 1, 10, 0), nightStartHour: 6);
      expect(day.isNight, isFalse);
      expect(day.nextTransition, DateTime(2026, 7, 2, 6, 0));
      expect(day.nextTransition.isAfter(DateTime(2026, 7, 1, 10, 0)), isTrue);
    });

    test('uses local wall-clock time for epoch scheduling (UTC+2 Berlin)', () {
      final now = DateTime(2026, 7, 1, 7, 0);
      final result = window(now);
      expect(result.nextTransition.millisecondsSinceEpoch,
          DateTime(2026, 7, 1, 8, 0).millisecondsSinceEpoch);
      expect(result.nextTransition.difference(now), const Duration(hours: 1));
      if (now.timeZoneOffset == const Duration(hours: 2)) {
        expect(result.nextTransition.toUtc(), DateTime.utc(2026, 7, 1, 6, 0));
      }
    });

    test('handles DST transition using calendar days', () {
      final result = window(DateTime(2026, 3, 28, 23, 0));
      expect(result.isNight, isTrue);
      expect(result.nextTransition, DateTime(2026, 3, 29, 8, 0));
      expect(result.nextTransition.isAfter(DateTime(2026, 3, 28, 23, 0)), isTrue);
    });

    test('respects Friday/Saturday night start override', () {
      final fridayNight = window(
        DateTime(2026, 7, 3, 23, 45),
        fridaySaturdayNightStartHour: 23,
      );
      expect(fridayNight.isNight, isTrue);
      expect(fridayNight.nextTransition, DateTime(2026, 7, 4, 8, 0));

      final sundayNight = window(
        DateTime(2026, 7, 5, 23, 45),
        fridaySaturdayNightStartHour: 23,
      );
      expect(sundayNight.isNight, isTrue);
      expect(sundayNight.nextTransition, DateTime(2026, 7, 6, 8, 0));
    });
  });
}
