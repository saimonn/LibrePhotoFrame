import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/infrastructure/services/display_rotation_service.dart';
import 'package:libre_photo_frame/infrastructure/services/json_config_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('json_config_service_test_');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  JsonConfigService createService({
    Future<DisplayMetrics?> Function()? displayMetricsProvider,
  }) {
    return JsonConfigService(
      displayMetricsProvider: displayMetricsProvider,
      defaultConfigLoader: () async => json.encode({
        'slide_duration_seconds': 600,
        'transition_duration_ms': 2000,
        'blur_borders': true,
        'sync_interval_minutes': 15,
        'delete_orphaned_files': true,
        'active_source': '',
        'sources': {
          'nextcloud_link': {
            'url': '',
            'folder_sync_mode': 'all',
            'selected_folders': <String>[],
          },
        },
      }),
      documentsDirectoryProvider: () async => tempDir,
    );
  }

  Directory configDirectory() {
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      return Directory('${tempDir.path}/LibrePhotoFrame');
    }
    return tempDir;
  }

  File configFile() => File('${configDirectory().path}/config.json');
  File backupFile() => File('${configFile().path}.bak');

  test('load falls back to backup when config is unreadable', () async {
    await configDirectory().create(recursive: true);
    await configFile().writeAsString('');
    await backupFile().writeAsString(json.encode({
      'sync_interval_minutes': 7,
      'active_source': 'nextcloud_link',
    }));

    final service = createService();

    await service.load();

    expect(service.lastLoadResult.state, ConfigLoadState.recoveredFromBackup);
    expect(service.syncIntervalMinutes, 7);
    expect(service.activeSourceType, 'nextcloud_link');

    final repairedConfig = json.decode(await configFile().readAsString()) as Map<String, dynamic>;
    expect(repairedConfig['sync_interval_minutes'], 7);
    expect(repairedConfig['active_source'], 'nextcloud_link');
    expect(await backupFile().readAsString(), await configFile().readAsString());
  });

  test('load falls back to defaults when config and backup are unreadable', () async {
    await configDirectory().create(recursive: true);
    await configFile().writeAsString('');
    await backupFile().writeAsString('{');

    final service = createService();

    await service.load();

    expect(service.lastLoadResult.state, ConfigLoadState.resetToDefaults);
    expect(service.syncIntervalMinutes, 15);
    expect(service.activeSourceType, '');

    final repairedConfig = json.decode(await configFile().readAsString()) as Map<String, dynamic>;
    expect(repairedConfig['sync_interval_minutes'], 15);
    expect(repairedConfig['active_source'], '');
    expect(await backupFile().readAsString(), await configFile().readAsString());
  });

  test('save updates primary and backup config atomically from memory', () async {
    final service = createService();

    await service.load();
    service.syncIntervalMinutes = 23;
    service.activeSourceType = 'nextcloud_link';

    await service.save();

    final mainConfig = await configFile().readAsString();
    final backupConfig = await backupFile().readAsString();

    expect(mainConfig, backupConfig);

    final decoded = json.decode(mainConfig) as Map<String, dynamic>;
    expect(decoded['sync_interval_minutes'], 23);
    expect(decoded['active_source'], 'nextcloud_link');
  });

  group('language', () {
    test('is empty until a supported language is set', () async {
      final service = createService();

      await service.load();
      expect(service.language, '');

      service.language = 'fr';
      expect(service.language, 'fr');
    });

    test('ignores a language the app does not translate', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({'language': 'it'}));

      final service = createService();

      await service.load();

      expect(service.language, '');
    });
  });

  group('poll interval', () {
    test('is one minute until another offered interval is set', () async {
      final service = createService();

      await service.load();
      expect(service.pollIntervalSeconds, 60);

      service.pollIntervalSeconds = 300;
      expect(service.pollIntervalSeconds, 300);
    });

    test('ignores an interval the settings do not offer', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({'poll_interval_seconds': 7}));

      final service = createService();

      await service.load();

      expect(service.pollIntervalSeconds, 60);
    });
  });

  group('settings level', () {
    test('shows every setting until another level is set', () async {
      final service = createService();

      await service.load();
      expect(service.settingsLevel, 3);

      service.settingsLevel = 1;
      expect(service.settingsLevel, 1);
    });

    test('stays within the three levels', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({'settings_level': 9}));

      final service = createService();

      await service.load();

      expect(service.settingsLevel, 3);
    });
  });

  group('night tap wake', () {
    test('wakes for one hour until another duration is set', () async {
      final service = createService();

      await service.load();
      expect(service.nightTapWakeMinutes, 60);

      service.nightTapWakeMinutes = 0;
      expect(service.nightTapWakeMinutes, 0);
    });
  });

  group('clock format', () {
    test('is automatic until 12 or 24 hours is set', () async {
      final service = createService();

      await service.load();
      expect(service.clockFormat, 'auto');

      service.clockFormat = '12';
      expect(service.clockFormat, '12');

      service.clockFormat = '24';
      expect(service.clockFormat, '24');
    });

    test('ignores an unknown hour cycle', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({'clock_format': '36'}));

      final service = createService();

      await service.load();

      expect(service.clockFormat, 'auto');
    });
  });

  group('calendar events', () {
    test('are hidden until switched on', () async {
      final service = createService();

      await service.load();
      expect(service.showCalendarEvents, false);
      expect(service.calendarPosition, 'topRight');
      expect(service.calendarSize, 'medium');

      service.showCalendarEvents = true;
      service.calendarPosition = 'bottomLeft';
      service.calendarSize = 'large';
      expect(service.showCalendarEvents, true);
      expect(service.calendarPosition, 'bottomLeft');
      expect(service.calendarSize, 'large');
    });
  });

  group('overlay safe area metric migration', () {
    test('converts legacy pixel insets to millimeters once and persists them', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({
        'overlay_inset_left': 50,
        'overlay_inset_top': 190,
        'overlay_inset_right': 50,
      }));

      final service = createService(
        displayMetricsProvider: () async => const DisplayMetrics(
          xdpi: 225.78,
          ydpi: 225.78,
          density: 1.5,
          widthPx: 1920,
          heightPx: 1200,
          rotationDegrees: 90,
        ),
      );

      await service.load();

      expect(service.overlaySafeAreaMode, 'edges');
      expect(service.overlayInsetLeftMm, 6);
      expect(service.overlayInsetTopMm, 21);
      expect(service.overlayInsetRightMm, 6);
      expect(service.overlayInsetBottomMm, 0);
      expect(service.overlayWindowWidthMm, 130);
      expect(service.overlayWindowHeightMm, 180);

      final decoded = json.decode(await configFile().readAsString()) as Map<String, dynamic>;
      expect(decoded.containsKey('overlay_inset_left'), false);
      expect(decoded['overlay_inset_left_mm'], 6);
      expect(decoded['overlay_safe_area_metric_migrated'], true);
      expect(decoded['overlay_window_width_mm'], 130);
      expect(decoded['overlay_window_height_mm'], 180);

      final reloaded = createService(
        displayMetricsProvider: () async => const DisplayMetrics(
          xdpi: 100,
          ydpi: 100,
          density: 1.0,
          widthPx: 100,
          heightPx: 100,
          rotationDegrees: 0,
        ),
      );
      await reloaded.load();
      expect(reloaded.overlayInsetLeftMm, 6);
      expect(reloaded.overlayInsetTopMm, 21);
    });

    test('uses native dpi axes when converting legacy pixels after rotation', () async {
      await configDirectory().create(recursive: true);
      await configFile().writeAsString(json.encode({
        'overlay_inset_left': 100,
        'overlay_inset_top': 100,
      }));

      final service = createService(
        displayMetricsProvider: () async => const DisplayMetrics(
          xdpi: 200,
          ydpi: 100,
          density: 1.5,
          widthPx: 1920,
          heightPx: 1200,
          rotationDegrees: 90,
        ),
      );

      await service.load();

      expect(service.overlayInsetLeftMm, 13);
      expect(service.overlayInsetTopMm, 25);
    });
  });
}