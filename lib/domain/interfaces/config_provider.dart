import 'package:flutter/foundation.dart';

/// Default interval between two re-reads of the photo source, in seconds.
const int defaultPollIntervalSeconds = 60;

/// Poll intervals offered in the settings, in seconds.
const List<int> pollIntervalChoices = [1, 5, 10, 30, 60, 300, 600, 1800, 3600];

/// Durations offered for staying awake after a tap at night, in minutes.
/// 0 disables the wake-up.
const List<int> nightTapWakeChoices = [0, 15, 30, 60, 120, 240, 480];

abstract class ConfigProvider extends ChangeNotifier {
  Future<void> load();
  Future<void> save();
  
  // Source settings
  String get activeSourceType;
  set activeSourceType(String value);
  Map<String, dynamic> getSourceConfig(String type);
  void setSourceConfig(String type, Map<String, dynamic> config);
  
  // Slideshow settings
  int get slideDurationSeconds; // How long each slide is shown
  set slideDurationSeconds(int value);
  
  int get transitionDurationMs; // Fade transition duration
  set transitionDurationMs(int value);

  bool get blurBorders; // Blur borders outside image
  set blurBorders(bool value);
  
  bool get pairPhotosEnabled; // Show two photos on the frame when they match its orientation
  set pairPhotosEnabled(bool value);

  String get photoOrder; // Id of the playlist strategy picking the next photo
  set photoOrder(String value);

  // Sync settings
  int get syncIntervalMinutes; // 0 = disabled, otherwise interval in minutes
  set syncIntervalMinutes(int value);
  
  bool get watchPhotoFolder; // Watch the photo folder for changes
  set watchPhotoFolder(bool value);

  int get pollIntervalSeconds; // How often the photo source is re-read
  set pollIntervalSeconds(int value);
  
  bool get deleteOrphanedFiles; // Delete local files not on server
  set deleteOrphanedFiles(bool value);
  
  DateTime? get lastSuccessfulSync; // Timestamp of last successful sync
  set lastSuccessfulSync(DateTime? value);
  
  // Android specific settings
  bool get autostartOnBoot; // Start app when device boots (Android only)
  set autostartOnBoot(bool value);
  
  bool get keepAliveEnabled; // Keep app running with foreground service (Android only)
  set keepAliveEnabled(bool value);

  // Auto-update settings (GitHub releases; opt-in, not for Play Store)
  bool get autoUpdateEnabled; // Periodically check GitHub for new releases
  set autoUpdateEnabled(bool value);

  bool get autoUpdateSilent; // Install silently without prompt (requires Device Owner)
  set autoUpdateSilent(bool value);

  // Update channel: 'stable' (default) or opt-in 'beta' (prereleases)
  String get updateChannel;
  set updateChannel(String value);

  String? get autoUpdateSkippedVersion; // Version the user chose to skip
  set autoUpdateSkippedVersion(String? value);

  DateTime? get autoUpdateLastCheck; // Timestamp of last update check
  set autoUpdateLastCheck(DateTime? value);

  // Clock display settings
  bool get showClock; // Show clock overlay
  set showClock(bool value);
  
  String get clockSize; // 'small', 'medium', 'large'
  set clockSize(String value);
  
  String get clockPosition; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  set clockPosition(String value);
  
  // Display schedule settings (day/night mode)
  bool get scheduleEnabled; // Enable day/night schedule
  set scheduleEnabled(bool value);
  
  int get dayStartHour; // Hour when day mode starts (0-23), default 8
  set dayStartHour(int value);
  
  int get dayStartMinute; // Minute when day mode starts (0-59), default 0
  set dayStartMinute(int value);
  
  int get nightStartHour; // Hour when night mode starts (0-23), default 22
  set nightStartHour(int value);
  
  int get nightStartMinute; // Minute when night mode starts (0-59), default 0
  set nightStartMinute(int value);

  int? get fridaySaturdayNightStartHour; // Null = use regular night start time
  set fridaySaturdayNightStartHour(int? value);

  int? get fridaySaturdayNightStartMinute; // Null = use regular night start time
  set fridaySaturdayNightStartMinute(int? value);
  
  bool get useNativeScreenOff; // Use Device Admin lockNow() for true screen off (Android)
  set useNativeScreenOff(bool value);

  int get nightTapWakeMinutes; // Minutes the screen stays on after a tap at night, 0 = disabled
  set nightTapWakeMinutes(int value);

  int get settingsLevel; // 1 = essential, 2 = standard, 3 = all settings
  set settingsLevel(int value);
  
  // Custom photo directory (for "local folder" mode)
  String? get customPhotoPath; // null = use internal app folder, otherwise external path
  set customPhotoPath(String? value);
  
  // Photo info overlay settings
  bool get showPhotoInfo; // Show photo info overlay (date, location)
  set showPhotoInfo(bool value);
  
  String get photoInfoPosition; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  set photoInfoPosition(String value);
  
  String get photoInfoSize; // 'small', 'medium', 'large'
  set photoInfoSize(String value);
  
  bool get useScriptFontForMetadata; // Use handwritten script font (Rouge Script) for metadata
  set useScriptFontForMetadata(bool value);
  
  bool get photoInfoUseEnhancedContrast; // Add stronger outline/shadow for better readability
  set photoInfoUseEnhancedContrast(bool value);

  // Calendar events overlay settings
  bool get showCalendarEvents; // Show today's and tomorrow's calendar events
  set showCalendarEvents(bool value);

  String get calendarPosition; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  set calendarPosition(String value);

  String get calendarSize; // 'small', 'medium', 'large'
  set calendarSize(String value);
  
  bool get calendarUseEnhancedContrast; // Add stronger outline/shadow for better readability
  set calendarUseEnhancedContrast(bool value);

  // Geocoding settings
  bool get geocodingEnabled; // Enable reverse geocoding for GPS coordinates
  set geocodingEnabled(bool value);
  
  // Screen orientation settings
  // Values: 'auto', 'portraitUp', 'portraitDown', 'landscapeLeft', 'landscapeRight'
  String get screenOrientation;
  set screenOrientation(String value);

  // Language of the app, empty following the one of the device
  // Values: '', 'en', 'de', 'fr', 'es'
  String get language;
  set language(String value);

  // Hour cycle of the clock overlay
  // Values: 'auto', '12', '24'
  String get clockFormat; // 'auto', '12', '24'
  set clockFormat(String value);
  
  bool get clockUseEnhancedContrast; // Add stronger outline/shadow for better readability
  set clockUseEnhancedContrast(bool value);

  String get clockColor; // Clock text color (hex or name)
  set clockColor(String value);

  // Photo display fit
  // Values: 'contain', 'cover', 'fill', 'fitWidth', 'fitHeight'
  String get photoFit;
  set photoFit(String value);

  String get photoInfoColor; // Photo info text color
  set photoInfoColor(String value);

  String get calendarColor; // Calendar text color
  set calendarColor(String value);

  // Overlay safe area (passe-partout) in millimeters
  // Values are relative to the tablet's native display edges, independent of rotation.
  String get overlaySafeAreaMode; // 'edges' or 'window'
  set overlaySafeAreaMode(String value);
  int get overlayInsetLeftMm;
  set overlayInsetLeftMm(int value);
  int get overlayInsetTopMm;
  set overlayInsetTopMm(int value);
  int get overlayInsetRightMm;
  set overlayInsetRightMm(int value);
  int get overlayInsetBottomMm;
  set overlayInsetBottomMm(int value);
  int get overlayWindowWidthMm;
  set overlayWindowWidthMm(int value);
  int get overlayWindowHeightMm;
  set overlayWindowHeightMm(int value);
  bool get overlaySafeAreaAppliesToPhoto;
  set overlaySafeAreaAppliesToPhoto(bool value);
  bool get overlaySafeAreaDebug;
  set overlaySafeAreaDebug(bool value);
}
