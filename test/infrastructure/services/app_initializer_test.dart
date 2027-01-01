import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/domain/interfaces/config_provider.dart';
import 'package:libre_photo_frame/infrastructure/services/android_runtime_settings_sync.dart';
import 'package:libre_photo_frame/infrastructure/services/app_initializer.dart';
import 'package:libre_photo_frame/infrastructure/services/json_config_service.dart';

class FakeConfigProvider extends ChangeNotifier implements ConfigProvider {
  FakeConfigProvider({
    this.autostartOnBoot = false,
    this.keepAliveEnabled = false,
  });

  bool loadCalled = false;

  @override
  Future<void> load() async {
    loadCalled = true;
  }

  @override
  Future<void> save() async {}

  @override
  String get activeSourceType => '';

  @override
  set activeSourceType(String value) {}

  @override
  Map<String, dynamic> getSourceConfig(String type) => {};

  @override
  void setSourceConfig(String type, Map<String, dynamic> config) {}

  @override
  int get slideDurationSeconds => 600;

  @override
  set slideDurationSeconds(int value) {}

  @override
  int get transitionDurationMs => 2000;

  @override
  set transitionDurationMs(int value) {}

  @override
  bool get blurBorders => true;

  @override
  set blurBorders(bool value) {}

  @override
  bool get pairPhotosEnabled => true;

  @override
  set pairPhotosEnabled(bool value) {}

  @override
  String get photoOrder => 'random';

  @override
  set photoOrder(String value) {}

  @override
  bool get watchPhotoFolder => true;

  @override
  set watchPhotoFolder(bool value) {}

  @override
  int get pollIntervalSeconds => defaultPollIntervalSeconds;

  @override
  set pollIntervalSeconds(int value) {}

  @override
  int get syncIntervalMinutes => 0;

  @override
  set syncIntervalMinutes(int value) {}

  @override
  bool get deleteOrphanedFiles => false;

  @override
  set deleteOrphanedFiles(bool value) {}

  @override
  DateTime? get lastSuccessfulSync => null;

  @override
  set lastSuccessfulSync(DateTime? value) {}

  @override
  bool autostartOnBoot;

  @override
  bool keepAliveEnabled;

  @override
  bool get autoUpdateEnabled => false;
  @override
  set autoUpdateEnabled(bool value) {}
  @override
  bool get autoUpdateSilent => false;
  @override
  set autoUpdateSilent(bool value) {}
  @override
  String get updateChannel => 'stable';
  @override
  set updateChannel(String value) {}
  @override
  String? get autoUpdateSkippedVersion => null;
  @override
  set autoUpdateSkippedVersion(String? value) {}
  @override
  DateTime? get autoUpdateLastCheck => null;

  @override
  String get overlaySafeAreaMode => 'edges';
  @override
  set overlaySafeAreaMode(String value) {}
  @override
  int get overlayInsetLeftMm => 0;
  @override
  set overlayInsetLeftMm(int value) {}
  @override
  int get overlayInsetTopMm => 0;
  @override
  set overlayInsetTopMm(int value) {}
  @override
  int get overlayInsetRightMm => 0;
  @override
  set overlayInsetRightMm(int value) {}
  @override
  int get overlayInsetBottomMm => 0;
  @override
  set overlayInsetBottomMm(int value) {}
  @override
  int get overlayWindowWidthMm => 130;
  @override
  set overlayWindowWidthMm(int value) {}
  @override
  int get overlayWindowHeightMm => 180;
  @override
  set overlayWindowHeightMm(int value) {}
  @override
  bool get overlaySafeAreaAppliesToPhoto => false;
  @override
  set overlaySafeAreaAppliesToPhoto(bool value) {}
  @override
  bool get overlaySafeAreaDebug => false;
  @override
  set overlaySafeAreaDebug(bool value) {}
  @override
  set autoUpdateLastCheck(DateTime? value) {}

  @override
  bool get showClock => false;

  @override
  set showClock(bool value) {}

  @override
  String get clockSize => 'large';

  @override
  set clockSize(String value) {}

  @override
  String get clockPosition => 'bottomRight';

  @override
  set clockPosition(String value) {}

  @override
  bool get scheduleEnabled => false;

  @override
  set scheduleEnabled(bool value) {}

  @override
  int get dayStartHour => 8;

  @override
  set dayStartHour(int value) {}

  @override
  int get dayStartMinute => 0;

  @override
  set dayStartMinute(int value) {}

  @override
  int get nightStartHour => 22;

  @override
  set nightStartHour(int value) {}

  @override
  int get nightStartMinute => 0;

  @override
  set nightStartMinute(int value) {}

  @override
  int? get fridaySaturdayNightStartHour => null;

  @override
  set fridaySaturdayNightStartHour(int? value) {}

  @override
  int? get fridaySaturdayNightStartMinute => null;

  @override
  set fridaySaturdayNightStartMinute(int? value) {}

  @override
  bool get useNativeScreenOff => false;

  @override
  set useNativeScreenOff(bool value) {}

  @override
  int get nightTapWakeMinutes => 60;

  @override
  set nightTapWakeMinutes(int value) {}

  @override
  int get settingsLevel => 3;

  @override
  set settingsLevel(int value) {}

  @override
  String? get customPhotoPath => null;

  @override
  set customPhotoPath(String? value) {}

  @override
  bool get showPhotoInfo => false;

  @override
  set showPhotoInfo(bool value) {}

  @override
  String get photoInfoPosition => 'bottomRight';

  @override
  set photoInfoPosition(String value) {}

  @override
  String get photoInfoSize => 'large';

  @override
  set photoInfoSize(String value) {}

  @override
  bool get useScriptFontForMetadata => false;

  @override
  set useScriptFontForMetadata(bool value) {}

  @override
  bool get geocodingEnabled => false;

  @override
  set geocodingEnabled(bool value) {}

  @override
  bool get showCalendarEvents => false;

  @override
  set showCalendarEvents(bool value) {}

  @override
  String get calendarPosition => 'topRight';

  @override
  set calendarPosition(String value) {}

  @override
  String get calendarSize => 'medium';

  @override
  set calendarSize(String value) {}

  @override
  String get screenOrientation => 'auto';

  @override
  set screenOrientation(String value) {}

  @override
  String get language => '';

  @override
  set language(String value) {}

  @override
  String get clockFormat => 'auto';

  @override
  set clockFormat(String value) {}

  @override
  bool get clockUseEnhancedContrast => false;

  @override
  set clockUseEnhancedContrast(bool value) {}

  @override
  String get photoFit => 'contain';

  @override
  set photoFit(String value) {}

  @override
  String get clockColor => 'white';

  @override
  set clockColor(String value) {}

  @override
  String get photoInfoColor => 'white';

  @override
  set photoInfoColor(String value) {}

  @override
  String get calendarColor => 'white';

  @override
  set calendarColor(String value) {}

  @override
  bool get photoInfoUseEnhancedContrast => false;

  @override
  set photoInfoUseEnhancedContrast(bool value) {}

  @override
  bool get calendarUseEnhancedContrast => false;

  @override
  set calendarUseEnhancedContrast(bool value) {}
}

class RecordingAndroidRuntimeSettingsWriter
    implements AndroidRuntimeSettingsWriter {
  bool? autostartEnabled;
  bool? keepAliveEnabled;
  final List<String> callOrder = [];

  @override
  Future<void> setAutostartEnabled(bool enabled) async {
    autostartEnabled = enabled;
    callOrder.add('autostart');
  }

  @override
  Future<void> setKeepAliveEnabled(bool enabled) async {
    keepAliveEnabled = enabled;
    callOrder.add('keepAlive');
  }
}

void main() {
  test('initializer loads config before syncing Android runtime settings',
      () async {
    final configProvider =
        FakeConfigProvider(autostartOnBoot: true, keepAliveEnabled: true);
    final writer = RecordingAndroidRuntimeSettingsWriter();
    var dateFormattingInitialized = false;

    final initializer = AppInitializer(
      configProvider: configProvider,
      runtimeSettingsSync: AndroidRuntimeSettingsSync(writer: writer),
      initializeDateFormatting: () async {
        dateFormattingInitialized = true;
      },
    );

    final result = await initializer.initialize();

    expect(configProvider.loadCalled, isTrue);
    expect(writer.autostartEnabled, isTrue);
    expect(writer.keepAliveEnabled, isTrue);
    expect(writer.callOrder, ['autostart', 'keepAlive']);
    expect(dateFormattingInitialized, isTrue);
    expect(result.configLoadResult.state, ConfigLoadState.clean);
  });
}