// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settings => 'Settings';

  @override
  String get settingsLevel => 'Settings shown';

  @override
  String get settingsLevelBasic => 'Essential';

  @override
  String get settingsLevelStandard => 'Standard';

  @override
  String get settingsLevelAll => 'All';

  @override
  String get settingsLevelBasicHint => 'Only the essential settings';

  @override
  String get settingsLevelStandardHint => 'Common settings';

  @override
  String get settingsLevelAllHint =>
      'All settings, including the advanced ones';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get sectionSlideshow => 'Slideshow';

  @override
  String get slideDuration => 'Slide Duration';

  @override
  String get transitionDuration => 'Transition Duration';

  @override
  String get blurBorders => 'Blur Borders';

  @override
  String get blurBordersSubtitle => 'Extend image to screen size';

  @override
  String get pairPhotos => 'Split Screen';

  @override
  String get pairPhotosSubtitle =>
      'Show two photos at once when they match the screen shape';

  @override
  String get photoOrder => 'Sort photos by…';

  @override
  String get photoOrderRandom => 'Random order';

  @override
  String get photoOrderExif => 'By capture time (EXIF)';

  @override
  String get photoOrderCreation => 'By file creation time';

  @override
  String get photoOrderModification => 'By file modification time';

  @override
  String get unitMinutes => 'min';

  @override
  String get unitSeconds => 'sec';

  @override
  String get unitHours => 'h';

  @override
  String get sectionClock => 'Clock';

  @override
  String get showClock => 'Show Clock';

  @override
  String get showClockSubtitle => 'Display time on slideshow';

  @override
  String get size => 'Size';

  @override
  String get position => 'Position';

  @override
  String get clockFormat => 'Clock Format';

  @override
  String get clockFormatAuto => 'Automatic';

  @override
  String get clockFormat12 => '12-hour';

  @override
  String get clockFormat24 => '24-hour';

  @override
  String get sectionPhotoInfo => 'Photo Information';

  @override
  String get showPhotoInfo => 'Show Photo Info';

  @override
  String get showPhotoInfoSubtitle => 'Display date and location on slideshow';

  @override
  String get useScriptFont => 'Use Script Font';

  @override
  String get useScriptFontSubtitle =>
      'Display metadata in elegant handwritten style';

  @override
  String get resolveLocationNames => 'Resolve Location Names';

  @override
  String get resolveLocationNamesSubtitle =>
      'Use OpenStreetMap to show place names instead of coordinates';

  @override
  String get nominatimHint =>
      'Uses Nominatim (OpenStreetMap). No API key required.';

  @override
  String get sectionCalendar => 'Calendar';

  @override
  String get showCalendarEvents => 'Show Calendar Events';

  @override
  String get showCalendarEventsSubtitle =>
      'Display today\'s and tomorrow\'s events from the device calendar';

  @override
  String get calendarPermissionDenied =>
      'Calendar permission denied. Grant it to show events.';

  @override
  String get calendarOpenSettings => 'Open app settings';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarTomorrow => 'Tomorrow';

  @override
  String get sectionPhotoSource => 'Photo Source';

  @override
  String get watchPhotoFolder => 'Watch Folder';

  @override
  String get watchPhotoFolderSubtitle =>
      'Detect new and deleted photos in the photo folder automatically';

  @override
  String get pollInterval => 'Poll Interval';

  @override
  String get pollIntervalSubtitle =>
      'How often the photo source is re-read to pick up changes that no event reported';

  @override
  String get appFolder => 'App Folder';

  @override
  String get appFolderSubtitle => 'Photos stored in app folder';

  @override
  String get appFolderWarning =>
      'Copy photos to this folder. They will be deleted when uninstalling the app.';

  @override
  String get devicePhotos => 'Device Photos';

  @override
  String get devicePhotosSubtitle => 'Show photos from your device';

  @override
  String get localFolder => 'Local Folder';

  @override
  String get localFolderSubtitle => 'Use photos from a local folder';

  @override
  String get nextcloud => 'Nextcloud';

  @override
  String get nextcloudSubtitle => 'Sync from Nextcloud public share link';

  @override
  String get loading => 'Loading...';

  @override
  String get loadingAlbums => 'Loading albums...';

  @override
  String get tapToLoadAlbums => 'Tap to load device photo albums';

  @override
  String get load => 'Load';

  @override
  String get photoAlbum => 'Photo Album';

  @override
  String get allPhotos => 'All Photos';

  @override
  String get refreshAlbums => 'Refresh albums';

  @override
  String get change => 'Change';

  @override
  String get reset => 'Reset';

  @override
  String get photoPermissionDenied => 'Photo permission denied';

  @override
  String errorLoadingAlbums(String error) {
    return 'Error loading albums: $error';
  }

  @override
  String failedToPickFolder(String error) {
    return 'Failed to pick folder: $error';
  }

  @override
  String get selectPhotoFolder => 'Select Photo Folder';

  @override
  String get nextcloudPublicShareUrl => 'Nextcloud Public Share URL';

  @override
  String get nextcloudUrlHint => 'https://cloud.example.com/s/abc123';

  @override
  String get webdavAuthPublicShare => 'Public share';

  @override
  String get webdavAuthLogin => 'WebDAV login';

  @override
  String get webdavUrlLabel => 'WebDAV URL';

  @override
  String get webdavUrlHint =>
      'https://cloud.example.com/remote.php/dav/files/user/';

  @override
  String get webdavUsername => 'Username';

  @override
  String get webdavPassword => 'Password';

  @override
  String get webdavAllowInvalidCertificate => 'Accept invalid certificate';

  @override
  String get webdavAllowInvalidCertificateWarning =>
      'Insecure: only for self-signed certificates on trusted networks.';

  @override
  String get testConnection => 'Test Connection';

  @override
  String get testing => 'Testing...';

  @override
  String get connectionSuccessful => 'Connection successful!';

  @override
  String get syncAllNextcloudFolders => 'All folders';

  @override
  String get syncAllNextcloudFoldersSubtitle =>
      'Sync images from the share root and every subfolder';

  @override
  String get syncSelectedNextcloudFolders => 'Selected folders';

  @override
  String get syncSelectedNextcloudFoldersSubtitle =>
      'Choose the folders whose direct images should be used';

  @override
  String get loadNextcloudFolders => 'Load folders';

  @override
  String get loadingNextcloudFolders => 'Loading folders...';

  @override
  String get nextcloudFolderSelectionHint =>
      'Select the share root and any subfolders you want to include.';

  @override
  String get nextcloudShareRoot => 'Share root';

  @override
  String get nextcloudShareRootSubtitle =>
      'Images directly in the shared root folder';

  @override
  String nextcloudFolderPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String nextcloudFoldersLoadError(String error) {
    return 'Error loading folders: $error';
  }

  @override
  String get autoSyncInterval => 'Auto-Sync Interval';

  @override
  String get disabled => 'Disabled';

  @override
  String get deleteOrphanedFiles => 'Delete orphaned files';

  @override
  String get deleteOrphanedFilesSubtitle =>
      'Remove local files that are no longer on server';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get syncing => 'Syncing...';

  @override
  String get syncCompletedSuccessfully => 'Sync completed successfully!';

  @override
  String get syncCancelled => 'Sync cancelled.';

  @override
  String syncError(String error) {
    return 'Error: $error';
  }

  @override
  String get nextcloudErrorInvalidShareLink =>
      'The Nextcloud share link is no longer valid.';

  @override
  String get nextcloudErrorShareInaccessible =>
      'The Nextcloud share is no longer accessible.';

  @override
  String get nextcloudErrorConnectionTimeout =>
      'Connection to Nextcloud timed out.';

  @override
  String get nextcloudErrorConnectionFailed =>
      'Could not connect to Nextcloud. Check internet connection and share link.';

  @override
  String get nextcloudErrorDownloadStalled =>
      'Download timed out after 15 minutes without receiving data.';

  @override
  String get nextcloudErrorInvalidUrlEmpty => 'URL is empty.';

  @override
  String get nextcloudErrorInvalidUrlScheme =>
      'Invalid URL scheme. Use http or https.';

  @override
  String get nextcloudErrorInvalidUrlNoHost => 'Invalid URL. Host is missing.';

  @override
  String nextcloudErrorInvalidUrlFormat(String error) {
    return 'Invalid URL format: $error';
  }

  @override
  String nextcloudErrorUnknown(String error) {
    return 'Nextcloud sync failed: $error';
  }

  @override
  String get neverSynced => 'Never synced';

  @override
  String get lastSyncJustNow => 'Last sync: Just now';

  @override
  String lastSyncMinutesAgo(int minutes) {
    return 'Last sync: $minutes min ago';
  }

  @override
  String lastSyncHoursAgo(int hours) {
    return 'Last sync: $hours hours ago';
  }

  @override
  String lastSyncDate(String date) {
    return 'Last sync: $date';
  }

  @override
  String get sectionDisplaySchedule => 'Display Schedule';

  @override
  String get dayNightSchedule => 'Day/Night Schedule';

  @override
  String get dayNightScheduleSubtitle => 'Turn off display at night';

  @override
  String get dayStartsAt => 'Day starts at';

  @override
  String get nightStartsAt => 'Night starts at';

  @override
  String get nightTapWake => 'Wake on tap at night';

  @override
  String get nightTapWakeSubtitle =>
      'During the night, a tap turns the screen on for the selected time';

  @override
  String get differentNightTimeOnFridaysAndSaturdays =>
      'Different night time on Fridays and Saturdays';

  @override
  String get differentNightTimeFridaysAndSaturdays =>
      'Night starts on Fridays and Saturdays at';

  @override
  String get nativeScreenOff => 'Native Screen Off';

  @override
  String get nativeScreenOffEnabledSubtitle =>
      'Use Device Admin to completely turn off screen';

  @override
  String get nativeScreenOffDisabledSubtitle =>
      'Requires Device Admin permission';

  @override
  String get deviceAdminExplanation =>
      'Device Admin permission is required to fully turn off the screen. Without it, the display will only be dimmed.';

  @override
  String get grantDeviceAdmin => 'Grant Device Admin';

  @override
  String get deviceAdminEnabled =>
      'Device Admin enabled - screen will turn off completely';

  @override
  String get screenLockWarning =>
      'Important: Screen lock (PIN/Pattern/Password) must be disabled for automatic wake-up to work. Go to Settings → Security → Screen lock → None.';

  @override
  String get deviceAdminActive => 'Device Admin Active';

  @override
  String get deviceAdminUninstallWarning =>
      'To uninstall this app, you must first disable Device Admin permission in Android settings.';

  @override
  String get openDeviceAdminSettings => 'Open Device Admin Settings';

  @override
  String get sectionAndroid => 'Android';

  @override
  String get startOnBoot => 'Start on Boot';

  @override
  String get startOnBootSubtitle => 'Automatically start app when device boots';

  @override
  String get keepAppRunning => 'Keep App Running';

  @override
  String get keepAppRunningSubtitle =>
      'Prevent app from being stopped on low memory';

  @override
  String get notificationPermissionRequired =>
      'Notification permission is required for Keep App Running';

  @override
  String get autoUpdateTitle => 'Automatic updates';

  @override
  String get autoUpdateSubtitle =>
      'Check GitHub for new versions and install them';

  @override
  String get autoUpdateFdroidNote =>
      'Only for installs from GitHub. If you installed via F-Droid, leave this off and update through F-Droid.';

  @override
  String get autoUpdateSilentTitle => 'Install without confirmation';

  @override
  String get autoUpdateSilentSubtitle =>
      'Device Owner detected: updates can be installed silently in the background.';

  @override
  String get autoUpdatePromptNote =>
      'When an update is available, you\'ll be asked before it is installed.';

  @override
  String get autoUpdateCheckNow => 'Check now';

  @override
  String get autoUpdateUpToDate => 'You\'re up to date.';

  @override
  String get updateChannel => 'Update channel';

  @override
  String get updateChannelStable => 'Stable';

  @override
  String get updateChannelBeta => 'Beta';

  @override
  String get updateChannelHint =>
      'Stable follows official releases. Beta also installs pre-releases, for testing on your own devices.';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableMessage(String version) {
    return 'Version $version is available. Download and install it now?';
  }

  @override
  String get updateDownloading => 'Downloading…';

  @override
  String get updateSkip => 'Skip';

  @override
  String get updateDownloadInstall => 'Download & install';

  @override
  String get keepAliveDialogTitle => 'Keep App Running';

  @override
  String get keepAliveWhatDoes => 'What does this do?';

  @override
  String get keepAliveWhatDoesExplanation =>
      'This feature keeps the photo frame app running continuously, even when the device is low on memory.';

  @override
  String get keepAliveWhyNeed => 'Why would I need this?';

  @override
  String get keepAliveWhyNeedExplanation =>
      'On older devices with limited RAM, Android may stop the app to free up memory. This prevents that by running the app as a foreground service.';

  @override
  String get keepAliveWhatHappens => 'What will happen?';

  @override
  String get keepAliveWhatHappensExplanation =>
      '• A small notification will appear in the status bar\n• The app will be less likely to be stopped by Android\n• On Android 13+, you\'ll need to grant notification permission';

  @override
  String get keepAliveDisableAnytime =>
      'You can disable this at any time from the settings.';

  @override
  String get cancel => 'Cancel';

  @override
  String get enable => 'Enable';

  @override
  String get about => 'About';

  @override
  String aboutSubtitle(String version) {
    return 'LibrePhotoFrame v$version';
  }

  @override
  String get noPhotosFound => 'No photos found';

  @override
  String get tapCenterToOpenSettings =>
      'Tap center of screen to open quick controls';

  @override
  String get quickNavPause => 'Pause';

  @override
  String get quickNavResume => 'Resume';

  @override
  String get quickNavPrevious => 'Previous';

  @override
  String get quickNavNext => 'Next';

  @override
  String get quickNavPhotoOrder => 'Photo order';

  @override
  String get quickNavDualMode => 'Dual picture';

  @override
  String get quickNavSingleMode => 'Single picture';

  @override
  String get screenOrientation => 'Screen Orientation';

  @override
  String get screenOrientationAuto => 'Automatic (Sensor)';

  @override
  String get screenOrientationPortraitUp => 'Portrait';

  @override
  String get screenOrientationPortraitDown => 'Portrait (upside down)';

  @override
  String get screenOrientationLandscapeLeft => 'Landscape (left)';

  @override
  String get screenOrientationLandscapeRight => 'Landscape (right)';

  @override
  String get enhancedTextContrast => 'Enhanced Text Contrast';

  @override
  String get enhancedTextContrastSubtitle =>
      'Add stronger outline for better readability on light backgrounds';

  @override
  String get photoFit => 'Photo Fit';

  @override
  String get photoFitSubtitle => 'How images are scaled on screen';

  @override
  String get photoFitContain => 'Contain (show full image)';

  @override
  String get photoFitCover => 'Cover (fill screen, crop)';

  @override
  String get photoFitFill => 'Fill (stretch)';

  @override
  String get photoFitFitWidth => 'Fit Width';

  @override
  String get photoFitFitHeight => 'Fit Height';

  @override
  String get textColor => 'Text Color';

  @override
  String get textColorClock => 'Clock Text Color';

  @override
  String get textColorPhotoInfo => 'Photo Info Text Color';

  @override
  String get textColorCalendar => 'Calendar Text Color';

  @override
  String get sectionOverlaySafeArea => 'Display safe area';

  @override
  String get overlaySafeAreaMode => 'Safe area mode';

  @override
  String get overlaySafeAreaModeEdges => 'Edge margins';

  @override
  String get overlaySafeAreaModeWindow => 'Centered window';

  @override
  String get overlayInsetLeft => 'Left inset (mm)';

  @override
  String get overlayInsetTop => 'Top inset (mm)';

  @override
  String get overlayInsetRight => 'Right inset (mm)';

  @override
  String get overlayInsetBottom => 'Bottom inset (mm)';

  @override
  String get overlayInsetHint =>
      'Millimeters from the tablet\'s native display edges. Keeps content inside a passe-partout (0 = none)';

  @override
  String get overlayWindowWidthMm => 'Window width (mm)';

  @override
  String get overlayWindowHeightMm => 'Window height (mm)';

  @override
  String get overlayWindowHint =>
      'Centered window size in millimeters, measured along the tablet\'s native display edges (0 = full screen)';

  @override
  String get overlaySafeAreaDebug => 'Show safe area border';

  @override
  String get overlaySafeAreaDebugSubtitle =>
      'Draw a thin border to verify overlay alignment';

  @override
  String get overlaySafeAreaAppliesToPhoto => 'Also apply to photo';

  @override
  String get overlaySafeAreaAppliesToPhotoSubtitle =>
      'Shrink the photo to the safe area, not just the overlays';
}
