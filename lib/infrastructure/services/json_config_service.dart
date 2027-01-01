import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/interfaces/config_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/utils/overlay_safe_area.dart';
import '../strategies/playlist_strategies.dart';
import 'display_rotation_service.dart';

enum ConfigLoadState {
  clean,
  recoveredFromBackup,
  resetToDefaults,
}

class ConfigLoadResult {
  const ConfigLoadResult._(
    this.state, {
    this.primaryError,
    this.backupError,
  });

  const ConfigLoadResult.clean()
    : this._(ConfigLoadState.clean);

  const ConfigLoadResult.recoveredFromBackup({Object? primaryError})
    : this._(
        ConfigLoadState.recoveredFromBackup,
        primaryError: primaryError,
      );

  const ConfigLoadResult.resetToDefaults({
    Object? primaryError,
    Object? backupError,
  }) : this._(
         ConfigLoadState.resetToDefaults,
         primaryError: primaryError,
         backupError: backupError,
       );

  final ConfigLoadState state;
  final Object? primaryError;
  final Object? backupError;

  bool get requiresUserNotice => state != ConfigLoadState.clean;
}

class JsonConfigService extends ConfigProvider {
  JsonConfigService({
    Future<String> Function()? defaultConfigLoader,
    Future<Directory> Function()? documentsDirectoryProvider,
    Future<DisplayMetrics?> Function()? displayMetricsProvider,
  }) : _defaultConfigLoader =
           defaultConfigLoader ??
           (() => rootBundle.loadString('assets/config.json')),
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _displayMetricsProvider =
           displayMetricsProvider ?? DisplayRotationService.currentDisplayMetrics;

  final _log = Logger('JsonConfigService');
  final Future<String> Function() _defaultConfigLoader;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final Future<DisplayMetrics?> Function() _displayMetricsProvider;
  Map<String, dynamic> _config = {};
  File? _configFile;
  ConfigLoadResult _lastLoadResult = const ConfigLoadResult.clean();

  ConfigLoadResult get lastLoadResult => _lastLoadResult;

  @override
  Future<void> load() async {
    try {
      // 1. Load asset config as base (contains all defaults)
      final defaultJsonString = await _defaultConfigLoader();
      _config = _decodeConfigJson(defaultJsonString, source: 'assets/config.json');
      _lastLoadResult = const ConfigLoadResult.clean();
      _log.info("Loaded default config from assets");
      
      // 2. Determine user config path
      final dir = await _documentsDirectoryProvider();
      // Use a subfolder on Desktop to keep things tidy
      final configDir = (Platform.isLinux || Platform.isWindows || Platform.isMacOS)
          ? Directory('${dir.path}/LibrePhotoFrame')
          : dir;
          
      if (!await configDir.exists()) {
        await configDir.create(recursive: true);
      }

      _configFile = File('${configDir.path}/config.json');
      final backupFile = _backupFileFor(_configFile!);

      // 3. Load user config and merge over defaults
      if (await _configFile!.exists()) {
        _log.info("Loading user config from ${_configFile!.path}");
        _lastLoadResult = await _loadUserConfigWithRecovery(
          primaryFile: _configFile!,
          backupFile: backupFile,
        );
      } else {
        _log.info("No user config found at ${_configFile!.path}");
      }

      await _migrateOverlaySafeAreaToMetric();

      _log.info("Config loaded successfully. Active source: $activeSourceType");
    } catch (e) {
      _log.severe("Failed to load config", e);
      rethrow;
    }
  }

  Future<void> _migrateOverlaySafeAreaToMetric() async {
    const legacyKeys = [
      'overlay_inset_left',
      'overlay_inset_top',
      'overlay_inset_right',
      'overlay_inset_bottom',
    ];
    final hasLegacyInsets = legacyKeys.any(_config.containsKey);
    final alreadyMigrated = _config['overlay_safe_area_metric_migrated'] == true;

    if (hasLegacyInsets && !alreadyMigrated) {
      final metrics = await _displayMetricsProvider();
      final fallbackDpi = (metrics?.density ?? 1.0) * 160.0;
      final nativeDpi = nativePhysicalDpi(
        xdpi: metrics?.xdpi ?? fallbackDpi,
        ydpi: metrics?.ydpi ?? fallbackDpi,
      );

      int pxToMm(Object? value, double dpi) {
        final px = value is num && value >= 0 ? value.toDouble() : 0.0;
        return (px * 25.4 / dpi).round();
      }

      _config.putIfAbsent(
        'overlay_inset_left_mm',
        () => pxToMm(_config['overlay_inset_left'], nativeDpi.xdpi),
      );
      _config.putIfAbsent(
        'overlay_inset_top_mm',
        () => pxToMm(_config['overlay_inset_top'], nativeDpi.ydpi),
      );
      _config.putIfAbsent(
        'overlay_inset_right_mm',
        () => pxToMm(_config['overlay_inset_right'], nativeDpi.xdpi),
      );
      _config.putIfAbsent(
        'overlay_inset_bottom_mm',
        () => pxToMm(_config['overlay_inset_bottom'], nativeDpi.ydpi),
      );
    }

    for (final key in legacyKeys) {
      _config.remove(key);
    }

    _config.putIfAbsent('overlay_safe_area_mode', () => 'edges');
    _config.putIfAbsent('overlay_inset_left_mm', () => 0);
    _config.putIfAbsent('overlay_inset_top_mm', () => 0);
    _config.putIfAbsent('overlay_inset_right_mm', () => 0);
    _config.putIfAbsent('overlay_inset_bottom_mm', () => 0);
    _config.putIfAbsent('overlay_window_width_mm', () => defaultOverlayWindowWidthMm);
    _config.putIfAbsent('overlay_window_height_mm', () => defaultOverlayWindowHeightMm);
    _config['overlay_safe_area_metric_migrated'] = true;

    if (hasLegacyInsets && !alreadyMigrated && _configFile != null) {
      await _persistCurrentConfig(
        primaryFile: _configFile!,
        backupFile: _backupFileFor(_configFile!),
      );
    }
  }

  Future<ConfigLoadResult> _loadUserConfigWithRecovery({
    required File primaryFile,
    required File backupFile,
  }) async {
    try {
      final userConfig = await _readConfigFile(primaryFile);
      _mergeConfig(_config, userConfig);
      return const ConfigLoadResult.clean();
    } catch (primaryError) {
      _log.warning(
        'Failed to read config from ${primaryFile.path}. Trying backup...',
        primaryError,
      );

      if (await backupFile.exists()) {
        try {
          final backupConfig = await _readConfigFile(backupFile);
          _mergeConfig(_config, backupConfig);
          await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
          return ConfigLoadResult.recoveredFromBackup(primaryError: primaryError);
        } catch (backupError) {
          _log.warning(
            'Failed to read backup config from ${backupFile.path}. Falling back to defaults...',
            backupError,
          );
          await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
          return ConfigLoadResult.resetToDefaults(
            primaryError: primaryError,
            backupError: backupError,
          );
        }
      }

      _log.warning(
        'No backup config found at ${backupFile.path}. Falling back to defaults...',
      );
      await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
      return ConfigLoadResult.resetToDefaults(primaryError: primaryError);
    }
  }

  Future<Map<String, dynamic>> _readConfigFile(File file) async {
    final jsonString = await file.readAsString();
    return _decodeConfigJson(jsonString, source: file.path);
  }

  Map<String, dynamic> _decodeConfigJson(String jsonString, {required String source}) {
    if (jsonString.trim().isEmpty) {
      throw FormatException('Config file is empty: $source');
    }

    final decoded = json.decode(jsonString);
    if (decoded is! Map) {
      throw FormatException('Config root must be an object: $source');
    }

    return Map<String, dynamic>.from(decoded as Map);
  }
  
  /// Recursively merges [overlay] into [base], modifying [base] in place.
  void _mergeConfig(Map<String, dynamic> base, Map<String, dynamic> overlay) {
    for (final key in overlay.keys) {
      if (base[key] is Map<String, dynamic> && overlay[key] is Map<String, dynamic>) {
        _mergeConfig(base[key] as Map<String, dynamic>, overlay[key] as Map<String, dynamic>);
      } else {
        base[key] = overlay[key];
      }
    }
  }

  File _backupFileFor(File file) => File('${file.path}.bak');

  Future<void> _repairConfigFilesIfPossible({
    required File primaryFile,
    required File backupFile,
  }) async {
    try {
      await _persistCurrentConfig(primaryFile: primaryFile, backupFile: backupFile);
    } catch (e) {
      _log.warning('Failed to repair config files after recovery', e);
    }
  }

  Future<void> _persistCurrentConfig({
    required File primaryFile,
    required File backupFile,
  }) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(_config);
    await _writeConfigAtomically(primaryFile, jsonString);
    await _writeConfigAtomically(backupFile, jsonString);
  }

  Future<void> _writeConfigAtomically(File file, String jsonString) async {
    await file.parent.create(recursive: true);
    final tempFile = File('${file.path}.tmp');
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
    await tempFile.writeAsString(jsonString, flush: true);
    await tempFile.rename(file.path);
  }

  @override
  Future<void> save() async {
    if (_configFile == null) {
      _log.warning("Cannot save config: config file not initialized");
      return;
    }
    try {
      await _persistCurrentConfig(
        primaryFile: _configFile!,
        backupFile: _backupFileFor(_configFile!),
      );
      _log.info("Config saved successfully");
      notifyListeners(); // Notify UI to rebuild with new config values
    } catch (e) {
      _log.severe("Failed to save config", e);
    }
  }

  @override
  String get activeSourceType => _config['active_source'] ?? '';
  
  @override
  set activeSourceType(String value) {
    _config['active_source'] = value;
  }

  @override
  Map<String, dynamic> getSourceConfig(String type) {
    final sources = _config['sources'] as Map<String, dynamic>?;
    return Map<String, dynamic>.from(sources?[type] ?? {});
  }
  
  @override
  void setSourceConfig(String type, Map<String, dynamic> config) {
    _config['sources'] ??= <String, dynamic>{};
    (_config['sources'] as Map<String, dynamic>)[type] = config;
  }
  
  // Slideshow settings with defaults
  @override
  int get slideDurationSeconds => _config['slide_duration_seconds'] ?? 30;
  
  @override
  set slideDurationSeconds(int value) {
    _config['slide_duration_seconds'] = value;
  }
  
  @override
  int get transitionDurationMs => _config['transition_duration_ms'] ?? 1000;
  
  @override
  set transitionDurationMs(int value) {
    _config['transition_duration_ms'] = value;
  }

  @override
  bool get blurBorders => _config['blur_borders'] ?? false;

  @override
  set blurBorders(bool value) {
    _config['blur_borders'] = value;
  }

  @override
  bool get pairPhotosEnabled => _config['pair_photos_enabled'] ?? true;

  @override
  set pairPhotosEnabled(bool value) {
    _config['pair_photos_enabled'] = value;
  }

  @override
  String get photoOrder {
    final value = _config['photo_order'];
    return PlaylistStrategies.orders.contains(value)
        ? value as String
        : PlaylistStrategies.fallback;
  }

  @override
  set photoOrder(String value) {
    _config['photo_order'] = value;
  }


  // Sync settings
  @override
  int get syncIntervalMinutes => _config['sync_interval_minutes'] ?? 15;
  
  @override
  set syncIntervalMinutes(int value) {
    _config['sync_interval_minutes'] = value;
  }
  
  @override
  bool get watchPhotoFolder => _config['watch_photo_folder'] ?? true;
  
  @override
  set watchPhotoFolder(bool value) {
    _config['watch_photo_folder'] = value;
  }

  @override
  int get pollIntervalSeconds {
    final value = _config['poll_interval_seconds'];
    return value is int && pollIntervalChoices.contains(value)
        ? value
        : defaultPollIntervalSeconds;
  }

  @override
  set pollIntervalSeconds(int value) {
    _config['poll_interval_seconds'] = value;
  }
  
  @override
  bool get deleteOrphanedFiles => _config['delete_orphaned_files'] ?? true;
  
  @override
  set deleteOrphanedFiles(bool value) {
    _config['delete_orphaned_files'] = value;
  }
  
  @override
  DateTime? get lastSuccessfulSync {
    final timestamp = _config['last_successful_sync'];
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }
  
  @override
  set lastSuccessfulSync(DateTime? value) {
    _config['last_successful_sync'] = value?.toIso8601String();
  }
  
  @override
  bool get autostartOnBoot => _config['autostart_on_boot'] ?? false;
  
  @override
  set autostartOnBoot(bool value) {
    _config['autostart_on_boot'] = value;
  }
  
  @override
  bool get keepAliveEnabled => _config['keep_alive_enabled'] ?? false;

  @override
  set keepAliveEnabled(bool value) {
    _config['keep_alive_enabled'] = value;
  }

  // Auto-update settings
  @override
  bool get autoUpdateEnabled => _config['auto_update_enabled'] ?? false;

  @override
  set autoUpdateEnabled(bool value) {
    _config['auto_update_enabled'] = value;
  }

  @override
  bool get autoUpdateSilent => _config['auto_update_silent'] ?? false;

  @override
  set autoUpdateSilent(bool value) {
    _config['auto_update_silent'] = value;
  }

  @override
  String get updateChannel => _config['auto_update_channel'] ?? 'stable';

  @override
  set updateChannel(String value) {
    _config['auto_update_channel'] = value;
  }

  @override
  String? get autoUpdateSkippedVersion => _config['auto_update_skipped_version'];

  @override
  set autoUpdateSkippedVersion(String? value) {
    if (value == null) {
      _config.remove('auto_update_skipped_version');
    } else {
      _config['auto_update_skipped_version'] = value;
    }
  }

  @override
  DateTime? get autoUpdateLastCheck {
    final timestamp = _config['auto_update_last_check'];
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }

  @override
  set autoUpdateLastCheck(DateTime? value) {
    if (value == null) {
      _config.remove('auto_update_last_check');
    } else {
      _config['auto_update_last_check'] = value.toIso8601String();
    }
  }

  // Clock display settings
  @override
  bool get showClock => _config['show_clock'] ?? true;
  
  @override
  set showClock(bool value) {
    _config['show_clock'] = value;
  }
  
  @override
  String get clockSize => _config['clock_size'] ?? 'large';
  
  @override
  set clockSize(String value) {
    _config['clock_size'] = value;
  }
  
  @override
  String get clockPosition => _config['clock_position'] ?? 'bottomRight';
  
  @override
  set clockPosition(String value) {
    _config['clock_position'] = value;
  }
  
  // Display schedule settings (day/night mode)
  @override
  bool get scheduleEnabled => _config['schedule_enabled'] ?? false;
  
  @override
  set scheduleEnabled(bool value) {
    _config['schedule_enabled'] = value;
  }
  
  @override
  int get dayStartHour => _config['day_start_hour'] ?? 8;
  
  @override
  set dayStartHour(int value) {
    _config['day_start_hour'] = value;
  }
  
  @override
  int get dayStartMinute => _config['day_start_minute'] ?? 0;
  
  @override
  set dayStartMinute(int value) {
    _config['day_start_minute'] = value;
  }
  
  @override
  int get nightStartHour => _config['night_start_hour'] ?? 22;
  
  @override
  set nightStartHour(int value) {
    _config['night_start_hour'] = value;
  }
  
  @override
  int get nightStartMinute => _config['night_start_minute'] ?? 0;
  
  @override
  set nightStartMinute(int value) {
    _config['night_start_minute'] = value;
  }

  @override
  int? get fridaySaturdayNightStartHour => _config['friday_saturday_night_start_hour'];

  @override
  set fridaySaturdayNightStartHour(int? value) {
    if (value == null) {
      _config.remove('friday_saturday_night_start_hour');
    } else {
      _config['friday_saturday_night_start_hour'] = value;
    }
  }

  @override
  int? get fridaySaturdayNightStartMinute => _config['friday_saturday_night_start_minute'];

  @override
  set fridaySaturdayNightStartMinute(int? value) {
    if (value == null) {
      _config.remove('friday_saturday_night_start_minute');
    } else {
      _config['friday_saturday_night_start_minute'] = value;
    }
  }
  
  @override
  bool get useNativeScreenOff => _config['use_native_screen_off'] ?? false;
  
  @override
  set useNativeScreenOff(bool value) {
    _config['use_native_screen_off'] = value;
  }

  @override
  int get nightTapWakeMinutes {
    final value = _config['night_tap_wake_minutes'];
    return value is int ? value : 60;
  }

  @override
  set nightTapWakeMinutes(int value) {
    _config['night_tap_wake_minutes'] = value;
  }

  @override
  int get settingsLevel {
    final value = _config['settings_level'];
    return value is int ? value.clamp(1, 3) : 3;
  }

  @override
  set settingsLevel(int value) {
    _config['settings_level'] = value.clamp(1, 3);
  }
  
  // Custom photo directory (for "local folder" mode)
  @override
  String? get customPhotoPath => _config['custom_photo_path'];
  
  @override
  set customPhotoPath(String? value) {
    if (value == null) {
      _config.remove('custom_photo_path');
    } else {
      _config['custom_photo_path'] = value;
    }
  }
  
  // Photo info overlay settings
  @override
  bool get showPhotoInfo => _config['show_photo_info'] ?? false;
  
  @override
  set showPhotoInfo(bool value) {
    _config['show_photo_info'] = value;
  }
  
  @override
  String get photoInfoPosition => _config['photo_info_position'] ?? 'topLeft';
  
  @override
  set photoInfoPosition(String value) {
    _config['photo_info_position'] = value;
  }
  
  @override
  String get photoInfoSize => _config['photo_info_size'] ?? 'small';
  
  @override
  set photoInfoSize(String value) {
    _config['photo_info_size'] = value;
  }
  
  @override
  bool get useScriptFontForMetadata => _config['use_script_font_for_metadata'] ?? false;
  
  @override
  set useScriptFontForMetadata(bool value) {
    _config['use_script_font_for_metadata'] = value;
  }
  @override
  bool get showCalendarEvents => _config['show_calendar_events'] ?? false;

  @override
  set showCalendarEvents(bool value) {
    _config['show_calendar_events'] = value;
  }

  @override
  String get calendarPosition => _config['calendar_position'] ?? 'topRight';

  @override
  set calendarPosition(String value) {
    _config['calendar_position'] = value;
  }

  @override
  String get calendarSize => _config['calendar_size'] ?? 'medium';

  @override
  set calendarSize(String value) {
    _config['calendar_size'] = value;
  }
  @override
  bool get geocodingEnabled => _config['geocoding_enabled'] ?? true;
  
  @override
  set geocodingEnabled(bool value) {
    _config['geocoding_enabled'] = value;
  }
  
  // Screen orientation settings
  @override
  String get screenOrientation => _config['screen_orientation'] ?? 'auto';
  
  @override
  set screenOrientation(String value) {
    _config['screen_orientation'] = value;
  }

  // Language settings, empty following the device
  @override
  String get language {
    final value = _config['language'] as String? ?? '';
    return AppLocalizations.supportedLocales
            .any((locale) => locale.languageCode == value)
        ? value
        : '';
  }

  @override
  set language(String value) {
    _config['language'] = value;
  }

  @override
  String get clockFormat {
    final value = _config['clock_format'] as String? ?? '';
    return value == '12' || value == '24' ? value : 'auto';
  }

  @override
  set clockFormat(String value) {
    _config['clock_format'] = value;
  }

  @override
  bool get clockUseEnhancedContrast => _config['clock_use_enhanced_contrast'] ?? false;

  @override
  set clockUseEnhancedContrast(bool value) {
    _config['clock_use_enhanced_contrast'] = value;
  }

  @override
  String get clockColor {
    final value = _config['clock_color'] as String? ?? '';
    return value.isNotEmpty ? value : 'white';
  }

  @override
  set clockColor(String value) {
    _config['clock_color'] = value;
  }

  @override
  String get photoFit {
    final value = _config['photo_fit'] as String? ?? '';
    return value == 'cover' || value == 'fill' || value == 'fitWidth' || value == 'fitHeight' ? value : 'contain';
  }

  @override
  set photoFit(String value) {
    _config['photo_fit'] = value;
  }

  @override
  String get photoInfoColor {
    final value = _config['photo_info_color'] as String? ?? '';
    return value.isNotEmpty ? value : 'white';
  }

  @override
  set photoInfoColor(String value) {
    _config['photo_info_color'] = value;
  }

  @override
  String get calendarColor {
    final value = _config['calendar_color'] as String? ?? '';
    return value.isNotEmpty ? value : 'white';
  }

  @override
  set calendarColor(String value) {
    _config['calendar_color'] = value;
  }

  @override
  bool get photoInfoUseEnhancedContrast => _config['photo_info_use_enhanced_contrast'] ?? false;

  @override
  set photoInfoUseEnhancedContrast(bool value) {
    _config['photo_info_use_enhanced_contrast'] = value;
  }

  @override
  bool get calendarUseEnhancedContrast => _config['calendar_use_enhanced_contrast'] ?? false;

  @override
  set calendarUseEnhancedContrast(bool value) {
    _config['calendar_use_enhanced_contrast'] = value;
  }

  int _overlayMillimeters(String key, [int fallback = 0]) {
    final value = _config[key];
    return value is int && value >= 0 ? value : fallback;
  }

  @override
  String get overlaySafeAreaMode =>
      _config['overlay_safe_area_mode'] == 'window' ? 'window' : 'edges';
  @override
  set overlaySafeAreaMode(String value) {
    _config['overlay_safe_area_mode'] = value == 'window' ? 'window' : 'edges';
  }

  @override
  int get overlayInsetLeftMm => _overlayMillimeters('overlay_inset_left_mm');
  @override
  set overlayInsetLeftMm(int value) {
    _config['overlay_inset_left_mm'] = value < 0 ? 0 : value;
  }

  @override
  int get overlayInsetTopMm => _overlayMillimeters('overlay_inset_top_mm');
  @override
  set overlayInsetTopMm(int value) {
    _config['overlay_inset_top_mm'] = value < 0 ? 0 : value;
  }

  @override
  int get overlayInsetRightMm => _overlayMillimeters('overlay_inset_right_mm');
  @override
  set overlayInsetRightMm(int value) {
    _config['overlay_inset_right_mm'] = value < 0 ? 0 : value;
  }

  @override
  int get overlayInsetBottomMm => _overlayMillimeters('overlay_inset_bottom_mm');
  @override
  set overlayInsetBottomMm(int value) {
    _config['overlay_inset_bottom_mm'] = value < 0 ? 0 : value;
  }

  @override
  int get overlayWindowWidthMm =>
      _overlayMillimeters('overlay_window_width_mm', defaultOverlayWindowWidthMm);
  @override
  set overlayWindowWidthMm(int value) {
    _config['overlay_window_width_mm'] = value < 0 ? 0 : value;
  }

  @override
  int get overlayWindowHeightMm =>
      _overlayMillimeters('overlay_window_height_mm', defaultOverlayWindowHeightMm);
  @override
  set overlayWindowHeightMm(int value) {
    _config['overlay_window_height_mm'] = value < 0 ? 0 : value;
  }

  @override
  bool get overlaySafeAreaAppliesToPhoto =>
      _config['overlay_safe_area_applies_to_photo'] ?? false;
  @override
  set overlaySafeAreaAppliesToPhoto(bool value) {
    _config['overlay_safe_area_applies_to_photo'] = value;
  }

  @override
  bool get overlaySafeAreaDebug => _config['overlay_safe_area_debug_border'] ?? false;
  @override
  set overlaySafeAreaDebug(bool value) {
    _config['overlay_safe_area_debug_border'] = value;
  }
}

