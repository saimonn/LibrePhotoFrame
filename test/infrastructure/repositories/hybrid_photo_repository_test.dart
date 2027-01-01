import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/domain/interfaces/config_provider.dart';
import 'package:libre_photo_frame/domain/interfaces/metadata_provider.dart';
import 'package:libre_photo_frame/domain/interfaces/storage_provider.dart';
import 'package:libre_photo_frame/infrastructure/repositories/hybrid_photo_repository.dart';

class FakeConfigProvider extends ChangeNotifier implements ConfigProvider {
  FakeConfigProvider({
    String sourceType = '',
    bool watchPhotoFolder = true,
    int pollIntervalSeconds = defaultPollIntervalSeconds,
  })  : _sourceType = sourceType,
        _watchPhotoFolder = watchPhotoFolder,
        _pollIntervalSeconds = pollIntervalSeconds;

  String _sourceType;
  bool _watchPhotoFolder;
  int _pollIntervalSeconds;

  @override
  Future<void> load() async {}

  @override
  Future<void> save() async {}

  @override
  String get activeSourceType => _sourceType;

  @override
  set activeSourceType(String value) => _sourceType = value;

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
  bool get watchPhotoFolder => _watchPhotoFolder;

  @override
  set watchPhotoFolder(bool value) => _watchPhotoFolder = value;

  @override
  int get pollIntervalSeconds => _pollIntervalSeconds;

  @override
  set pollIntervalSeconds(int value) => _pollIntervalSeconds = value;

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
  bool get autostartOnBoot => false;

  @override
  set autostartOnBoot(bool value) {}

  @override
  bool get keepAliveEnabled => false;

  @override
  set keepAliveEnabled(bool value) {}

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
  set autoUpdateLastCheck(DateTime? value) {}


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

class FakeStorageProvider implements StorageProvider {
  FakeStorageProvider(this._directory);

  Directory _directory;
  final _directoryChangedController = StreamController<void>.broadcast();

  @override
  Future<Directory> getPhotoDirectory() async => _directory;

  @override
  bool get isReadOnly => false;

  @override
  Stream<void> get onDirectoryChanged => _directoryChangedController.stream;

  void changeDirectory(Directory newDirectory) {
    _directory = newDirectory;
    _directoryChangedController.add(null);
  }

  void dispose() {
    _directoryChangedController.close();
  }
}

class FakeMetadataProvider implements MetadataProvider {
  @override
  Future<ExifMetadata> getExifMetadata(File file) async => const ExifMetadata();
}

/// Counts the periodic re-reads of the MediaStore album.
///
/// The scan itself needs the platform channels of photo_manager, so the poll is
/// observed where it starts: [HybridPhotoRepository.refresh].
class PollingRepository extends HybridPhotoRepository {
  PollingRepository({
    required super.storageProvider,
    required super.metadataProvider,
    required super.configProvider,
    super.mediaStorePollInterval,
  });

  int polls = 0;

  @override
  Future<void> refresh() async {
    polls++;
  }
}

void main() {
  group('HybridPhotoRepository filesystem mode', () {
    late Directory tempDir;
    late FakeStorageProvider storageProvider;
    late HybridPhotoRepository repository;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hybrid_photo_repo_test_');
      storageProvider = FakeStorageProvider(tempDir);
      repository = HybridPhotoRepository(
        storageProvider: storageProvider,
        metadataProvider: FakeMetadataProvider(),
        configProvider: FakeConfigProvider(),
      );
    });

    tearDown(() async {
      repository.dispose();
      storageProvider.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('initialize scans nested filesystem photos recursively', () async {
      final nestedFile = File('${tempDir.path}/nested/album/test.jpg');
      await nestedFile.parent.create(recursive: true);
      await nestedFile.writeAsString('nested image');

      await repository.initialize();

      expect(repository.photos.length, 1);
      expect(repository.photos.first.file.path, nestedFile.path);
    });

    test('recursive watcher picks up nested filesystem changes', () async {
      await repository.initialize();
      expect(repository.photos, isEmpty);

      final nestedFile = File('${tempDir.path}/nested/new.png');
      await nestedFile.parent.create(recursive: true);
      await nestedFile.writeAsString('new image');

      // A new file is published once it stopped growing, so give the scanner
      // a moment longer than the debounce interval.
      await Future.delayed(const Duration(seconds: 3));

      expect(repository.photos.length, 1);
      expect(repository.photos.first.file.path, nestedFile.path);
    });
  });

  group('HybridPhotoRepository MediaStore mode', () {
    late FakeStorageProvider storageProvider;

    PollingRepository buildRepository(
      FakeConfigProvider configProvider, {
      Duration? mediaStorePollInterval = const Duration(milliseconds: 5),
    }) {
      storageProvider = FakeStorageProvider(Directory.systemTemp);
      return PollingRepository(
        storageProvider: storageProvider,
        metadataProvider: FakeMetadataProvider(),
        configProvider: configProvider,
        mediaStorePollInterval: mediaStorePollInterval,
      );
    }

    tearDown(() => storageProvider.dispose());

    test('re-reads the album on every poll while the frame runs', () async {
      final repository = buildRepository(
        FakeConfigProvider(sourceType: 'device_photos'),
      );

      await repository.initialize();
      await Future.delayed(const Duration(milliseconds: 200));

      expect(repository.polls, greaterThanOrEqualTo(2));
      repository.dispose();
    });

    test('does not poll when folder watching is turned off', () async {
      final repository = buildRepository(
        FakeConfigProvider(sourceType: 'device_photos', watchPhotoFolder: false),
      );

      await repository.initialize();
      await Future.delayed(const Duration(milliseconds: 200));

      expect(repository.polls, 0);
      repository.dispose();
    });

    test('polls with the configured interval when none is pinned', () async {
      final repository = buildRepository(
        FakeConfigProvider(
          sourceType: 'device_photos',
          // The shortest interval the settings offer.
          pollIntervalSeconds: 1,
        ),
        mediaStorePollInterval: null,
      );

      await repository.initialize();
      await Future.delayed(const Duration(milliseconds: 1500));

      expect(repository.polls, greaterThanOrEqualTo(1));
      repository.dispose();
    });

    test('stops polling once disposed', () async {
      final repository = buildRepository(
        FakeConfigProvider(sourceType: 'device_photos'),
      );

      await repository.initialize();
      await Future.delayed(const Duration(milliseconds: 50));
      final pollsWhenRunning = repository.polls;

      repository.dispose();
      await Future.delayed(const Duration(milliseconds: 100));

      expect(repository.polls, pollsWhenRunning);
    });
  });
}