import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../l10n/app_localizations.dart';
import '../../domain/interfaces/config_provider.dart';
import '../../domain/interfaces/calendar_event_source.dart';
import '../../domain/interfaces/display_controller.dart';
import '../../domain/interfaces/metadata_provider.dart';
import '../../infrastructure/services/photo_service.dart';
import '../../infrastructure/services/native_display_controller.dart';
import '../../infrastructure/services/native_screen_control_service.dart';
import '../../infrastructure/services/geocoding_service.dart';
import '../../infrastructure/services/keep_alive_service.dart';
import '../../domain/models/photo_entry.dart';
import '../../domain/models/calendar_event.dart';
import '../../domain/services/photo_pair_layout.dart';
import '../../infrastructure/services/photo_dimensions_service.dart';
import '../../infrastructure/services/display_rotation_service.dart';
import '../../infrastructure/services/display_schedule_service.dart';
import '../../infrastructure/repositories/hybrid_photo_repository.dart';
import '../widgets/photo_slide.dart';
import '../widgets/clock_overlay.dart';
import '../widgets/calendar_overlay.dart';
import '../widgets/photo_info_overlay.dart';
import '../widgets/photo_info_layers.dart';
import '../../infrastructure/services/json_config_service.dart';
import '../../infrastructure/services/photo_metadata_database.dart';
import '../../infrastructure/services/image_prefetcher.dart';
import '../controllers/photo_enrichment_controller.dart';
import '../controllers/slide_timer_controller.dart';
import '../utils/color_utils.dart';
import '../utils/overlay_safe_area.dart';
import 'settings_screen.dart';

final _log = Logger('SlideshowScreen');

/// Upper bound on how many photos get their dimensions read for pairing.
const int _maxPairCandidates = 24;

/// Convert screen orientation setting to DeviceOrientation list
List<DeviceOrientation> _getDeviceOrientations(String orientation) {
  switch (orientation) {
    case 'portraitUp':
      return [DeviceOrientation.portraitUp];
    case 'portraitDown':
      return [DeviceOrientation.portraitDown];
    case 'landscapeLeft':
      return [DeviceOrientation.landscapeLeft];
    case 'landscapeRight':
      return [DeviceOrientation.landscapeRight];
    case 'auto':
    default:
      return DeviceOrientation.values; // All orientations
  }
}

class SlideshowScreen extends StatefulWidget {
  const SlideshowScreen({
    super.key,
    this.initialConfigLoadResult = const ConfigLoadResult.clean(),
    this.database,
  });

  final ConfigLoadResult initialConfigLoadResult;

  /// Shared metadata cache, used by the geocoding and dimensions services.
  /// Null when no database is available (tests, no writable directory).
  final PhotoMetadataDatabase? database;

  @override
  State<SlideshowScreen> createState() => _SlideshowScreenState();
}

class _SlideshowScreenState extends State<SlideshowScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  PhotoEntry? _currentPhoto;
  /// Second photo currently shown next to [_currentPhoto], if any. Kept so the
  /// next slide can pick a different partner instead of reusing this one.
  PhotoEntry? _currentPartner;
  late final SlideTimerController _slideTimer;
  bool _isLoading = true;
  StreamSubscription? _photosSubscription;
  
  // App lifecycle state
  bool _isPaused = false;

  // User-triggered slideshow pause from the quick navigation menu
  final ValueNotifier<bool> _userPausedNotifier = ValueNotifier<bool>(false);
  bool get _userPaused => _userPausedNotifier.value;
  
  // Custom Stack for Transitions
  final List<_SlideItem> _slides = [];
  
  // Transaction ID to cancel outdated transitions
  int _transitionId = 0;

  // Resolves photo pixel dimensions for pairing
  late final PhotoDimensionsService _photoDimensions;

  // Screen size for optimized image loading
  Size? _screenSize;
  int _displayRotation = 0;

  // Display schedule
  StreamSubscription? _scheduleSubscription;
  Timer? _scheduleTimer;
  bool _scheduleWasEnabled = false; // Track previous state for detecting changes

  // Display off state for black overlay
  bool _isDisplayOff = false;

  // Temporary wake-up after a tap during the night, and its expiry timer
  DateTime? _wakeUntil;
  Timer? _wakeTimer;
  
  late final PhotoEnrichmentController _enrichmentController;
  late final ImagePrefetcher _imagePrefetcher;

  // Events of today and tomorrow from the device calendar.
  List<CalendarEvent> _calendarEvents = const [];
  Timer? _calendarTimer;

  @override
  void initState() {
    super.initState();
    _photoDimensions = PhotoDimensionsService(database: widget.database);
    final geocodingService = GeocodingService(database: widget.database);
    final metadataProvider = context.read<MetadataProvider>();
    _imagePrefetcher = ImagePrefetcher(
      photoService: context.read<PhotoService>(),
      context: context,
      screenSizeGetter: () => _screenSize,
    );
    _enrichmentController = PhotoEnrichmentController(
      geocodingService: geocodingService,
      metadataProvider: metadataProvider,
    );
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);
    NativeScreenControlService.addScreenOnListener(_handleNativeScreenWake);

    // Apply configured screen orientation
    final config = context.read<ConfigProvider>();
    _slideTimer = SlideTimerController(
      initialDuration: Duration(seconds: config.slideDurationSeconds),
      onTick: _nextSlide,
    );
    SystemChrome.setPreferredOrientations(_getDeviceOrientations(config.screenOrientation));
    
    // Keep screen on (Safe implementation for Linux/Dev)
    _enableWakelock();
    
    // Initialize Service
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initService();
      _configureImageCache();
    _initKeepAliveService();
      _initCalendarEvents();
      _requestMediaLocationIfNeeded();
      _showStartupConfigNoticeIfNeeded();
      unawaited(_refreshDisplayRotation());
      // Schedule init is now handled reactively in build() via _updateDisplaySchedule()
    });
  }

  /// Asks once for `ACCESS_MEDIA_LOCATION`: without it Android redacts the GPS
  /// values of the device photos and the frame can never show a place.
  void _requestMediaLocationIfNeeded() {
    if (context.read<ConfigProvider>().activeSourceType != 'device_photos') {
      return;
    }
    unawaited(ensureMediaLocationAccess());
  }

  void _showStartupConfigNoticeIfNeeded() {
    if (!mounted || !widget.initialConfigLoadResult.requiresUserNotice) {
      return;
    }

    final message = _buildStartupConfigNoticeMessage();
    if (message == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 10),
      ),
    );
  }

  String? _buildStartupConfigNoticeMessage() {
    final isGerman = Localizations.localeOf(context).languageCode == 'de';

    switch (widget.initialConfigLoadResult.state) {
      case ConfigLoadState.clean:
        return null;
      case ConfigLoadState.recoveredFromBackup:
        return isGerman
            ? 'Konfiguration war defekt. Das Backup wurde gelesen. Die Anwendung startet mit der letzten gespeicherten Version.'
            : 'The config was corrupted. The backup was loaded. The app started with the last saved version.';
      case ConfigLoadState.resetToDefaults:
        return isGerman
            ? 'Konfiguration war defekt. Kein lesbares Backup gefunden. Die Anwendung startet unkonfiguriert.'
            : 'The config was corrupted. No readable backup was found. The app started unconfigured.';
    }
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _pauseSlideshow();
        break;
      case AppLifecycleState.resumed:
        // Always re-check schedule when app comes to foreground
        // This is critical for wake-ups where activity might already be running
        final config = context.read<ConfigProvider>();
        if (config.scheduleEnabled) {
          _applyScheduleState();
        }
        
        // Re-read the photo folder: file system events are not delivered
        // while the app was suspended, so new incoming pictures would only
        // show up on the next periodic refresh otherwise.
        unawaited(context.read<PhotoService>().refreshPhotos());

        // A sync may have added or moved calendar events while suspended.
        unawaited(_refreshCalendarEvents());
        unawaited(_refreshDisplayRotation());

        // Resume slideshow if it was paused
        _resumeSlideshow();
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // App is being terminated or hidden, do nothing special
        break;
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    unawaited(_refreshDisplayRotation());
  }

  Future<void> _refreshDisplayRotation() async {
    final rotation = await DisplayRotationService.currentRotation();
    if (!mounted || rotation == _displayRotation) return;
    setState(() => _displayRotation = rotation);
  }
  
  /// Pause slideshow when app goes to background
  void _pauseSlideshow() {
    // Don't pause if already paused or if display is off (night mode)
    if (_isPaused || _isDisplayOff) return;
    _isPaused = true;
    
    debugPrint('⏸️ App paused - stopping timers and wakelock');
    _slideTimer.pause();
    _scheduleTimer?.cancel();
    WakelockPlus.disable();
  }
  
  /// Resume slideshow when app comes back to foreground
  void _resumeSlideshow() {
    if (!_isPaused) return;
    _isPaused = false;
    
    debugPrint('▶️ App resumed - restarting timers and wakelock');
    _enableWakelock();
    
    // Restart slideshow timer if we have photos and the user did not pause it
    if (_currentPhoto != null && !_userPaused) {
      _slideTimer.resume();
    }
     
    // IMPORTANT: Always re-apply schedule state when resuming
    // This ensures correct state after wake-ups (even if timer hasn't fired yet)
    final config = context.read<ConfigProvider>();
    if (config.scheduleEnabled) {
      _applyScheduleState();
      _scheduleTimer?.cancel();
      _scheduleTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        _applyScheduleState();
      });
    }
  }

  /// Update display schedule based on config settings.
  /// Called from build() to react to config changes.
  void _updateDisplaySchedule(ConfigProvider config) {
    final scheduleEnabled = config.scheduleEnabled;
    
    // Detect state change
    if (scheduleEnabled != _scheduleWasEnabled) {
      debugPrint('📺 Schedule enabled changed: $_scheduleWasEnabled -> $scheduleEnabled');
      _scheduleWasEnabled = scheduleEnabled;
      
      if (scheduleEnabled) {
        // Schedule was just enabled - start timer
        debugPrint('📺 Display schedule enabled: Day ${config.dayStartHour}:${config.dayStartMinute.toString().padLeft(2, '0')}, Night ${config.nightStartHour}:${config.nightStartMinute.toString().padLeft(2, '0')}');
        
        // Cancel any existing timer
        _scheduleTimer?.cancel();
        
        // Check initial state and apply
        _applyScheduleState();
        
        // Check every minute for schedule changes
        _scheduleTimer = Timer.periodic(const Duration(minutes: 1), (_) {
          _applyScheduleState();
        });
      } else {
        // Schedule was just disabled - stop timer and restore display
        debugPrint('📺 Display schedule disabled');
        _scheduleTimer?.cancel();
        _scheduleTimer = null;
        
        // Restore display to normal if it was off
        if (_isDisplayOff) {
          _restoreDisplay();
        }
        _wakeTimer?.cancel();
        _wakeUntil = null;
      }
    }
  }
  
  /// Restore display to normal mode
  Future<void> _restoreDisplay() async {
    final displayController = context.read<DisplayController>();
    final nativeController = displayController is NativeDisplayController 
        ? displayController 
        : null;
    
    debugPrint('📺 Restoring display to normal');
    if (nativeController != null) {
      await nativeController.wakeNow();
    } else {
      await displayController.setMode(DisplayMode.normal);
    }
    if (mounted) setState(() => _isDisplayOff = false);
  }

  /// Turns the display back on for the configured time after a tap during the
  /// night, and keeps the schedule from putting it back to sleep until then.
  Future<void> _wakeOnTap() async {
    final minutes = context.read<ConfigProvider>().nightTapWakeMinutes;
    if (minutes <= 0) return;

    _wakeUntil = DateTime.now().add(Duration(minutes: minutes));
    _wakeTimer?.cancel();
    _wakeTimer = Timer(Duration(minutes: minutes), () {
      _wakeUntil = null;
      _applyScheduleState();
    });
    await _restoreDisplay();
  }

  void _handleNativeScreenWake() {
    if (!mounted || _isPaused) return;
    unawaited(_handleNativeScreenWakeAsync());
  }

  Future<void> _handleNativeScreenWakeAsync() async {
    final config = context.read<ConfigProvider>();
    final now = DateTime.now();
    final decision = DisplaySchedule.shouldWakeForScreenOn(
      scheduleEnabled: config.scheduleEnabled,
      nightTapWakeMinutes: config.nightTapWakeMinutes,
      isNight: _isNightAt(now, config),
      isDisplayOff: _isDisplayOff,
      useNativeScreenOff: config.useNativeScreenOff && NativeScreenControlService.isSupported,
      wakeUntil: _wakeUntil,
      now: now,
    );
    if (!decision) return;

    debugPrint('📺 Native screen wake during night mode - starting temporary wake');
    await _wakeOnTap();
  }

  bool _isNightAt(DateTime now, ConfigProvider config) {
    final dayStart = DateTime(now.year, now.month, now.day, config.dayStartHour, config.dayStartMinute);
    final nightStart = _effectiveNightStartFor(now, config);

    if (nightStart.isAfter(dayStart)) {
      return now.isBefore(dayStart) || !now.isBefore(nightStart);
    }
    return !now.isBefore(nightStart) && now.isBefore(dayStart);
  }
  
  /// Apply current schedule state (day/night) based on time
  Future<void> _applyScheduleState() async {
    final config = context.read<ConfigProvider>();
    if (!config.scheduleEnabled) return;
    
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day, config.dayStartHour, config.dayStartMinute);
    final nightStart = _effectiveNightStartFor(now, config);
    
    // Determine if we're in day or night mode
    bool isNight;
    DateTime nextTransition;
    
    if (nightStart.isAfter(dayStart)) {
      // Normal case: day is before night (e.g., 8:00 - 22:00)
      isNight = now.isBefore(dayStart) || !now.isBefore(nightStart);
      if (isNight) {
        // We're in night mode, next transition is day start
        nextTransition = now.isBefore(dayStart) ? dayStart : dayStart.add(const Duration(days: 1));
      } else {
        // We're in day mode, next transition is night start
        nextTransition = nightStart;
      }
    } else {
      // Inverted case: night starts before day (e.g., 22:00 - 8:00 next day)
      isNight = !now.isBefore(nightStart) && now.isBefore(dayStart);
      if (isNight) {
        nextTransition = dayStart;
      } else {
        nextTransition = nightStart;
      }
    }
    
    if (_wakeUntil != null) {
      if (isNight && now.isBefore(_wakeUntil!)) return;
      _wakeUntil = null;
      _wakeTimer?.cancel();
    }
    
    final displayController = context.read<DisplayController>();
    final nativeController = displayController is NativeDisplayController 
        ? displayController 
        : null;
    
    if (isNight && !_isDisplayOff) {
      // Switch to night mode (screen off)
      debugPrint('📺 Switching to NIGHT mode (screen off), wake at $nextTransition');
      
      if (config.useNativeScreenOff && nativeController != null) {
        await nativeController.sleepUntil(nextTransition);
      } else {
        await displayController.setMode(DisplayMode.off);
      }
      if (mounted) setState(() => _isDisplayOff = true);
      
    } else if (!isNight && _isDisplayOff) {
      // Switch to day mode (screen on)
      debugPrint('📺 Switching to DAY mode (screen on)');
      
      if (nativeController != null) {
        await nativeController.wakeNow();
      } else {
        await displayController.setMode(DisplayMode.normal);
      }
      if (mounted) setState(() => _isDisplayOff = false);
    } else if (!isNight && !_isDisplayOff && NativeScreenControlService.isSupported) {
      // Day mode and we think display is on - verify actual screen state.
      // This handles the case where the app was restarted after a crash
      // and _isDisplayOff is false (default) but the screen is actually off.
      final screenOn = await NativeScreenControlService.isScreenOn();
      if (!screenOn) {
        debugPrint('📺 Screen is physically off but should be on (e.g. after crash) - waking up');
        if (nativeController != null) {
          await nativeController.wakeNow();
        } else {
          await displayController.setMode(DisplayMode.normal);
        }
      }
    }
  }

  DateTime _effectiveNightStartFor(DateTime date, ConfigProvider config) {
    final hasFridaySaturdayOverride = config.fridaySaturdayNightStartHour != null &&
        config.fridaySaturdayNightStartMinute != null;
    final useFridaySaturdayOverride = hasFridaySaturdayOverride &&
        (date.weekday == DateTime.friday || date.weekday == DateTime.saturday);

    final hour = useFridaySaturdayOverride
        ? config.fridaySaturdayNightStartHour!
        : config.nightStartHour;
    final minute = useFridaySaturdayOverride
        ? config.fridaySaturdayNightStartMinute!
        : config.nightStartMinute;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (e) {
      debugPrint("Wakelock not supported or failed on this platform (ignoring): $e");
    }
  }

  Future<void> _initService() async {
    final service = context.read<PhotoService>();
    
    // Listen for updates (photo list changed due to sync or directory change)
    _photosSubscription = service.onPhotosChanged.listen((_) {
      if (mounted) {
        final photoService = context.read<PhotoService>();

        // New photos may need pairing, so extend the dimensions cache.
        unawaited(_warmDimensions());
        
        // Only react if the current photo is no longer in the list
        // This handles: directory change, photo deleted
        // This ignores: new photos added via sync (current photo still valid)
        if (_currentPhoto != null && photoService.containsPhoto(_currentPhoto!)) {
          // Current photo still exists - do nothing, keep displaying it
          return;
        }
        
        // Current photo is gone (or we have none) - try to get a new one
        final next = photoService.nextPhoto();
        if (next != null) {
          _transitionTo(next);
          _startTimer();
        } else if (_currentPhoto != null) {
          // No photos available anymore - show empty state
          setState(() {
            _currentPhoto = null;
            _currentPartner = null;
            _isLoading = false;
          });
        }
      }
    });

    await service.initialize();

    // Prime the dimensions cache so the first slide does not have to wait for
    // header reads. Deliberately not awaited: the first photo can show right
    // away and simply stays unpaired until the cache is warm.
    unawaited(_warmDimensions());

    // Initial check
    final firstPhoto = service.nextPhoto();
    if (mounted) {
      if (firstPhoto != null) {
        _transitionTo(firstPhoto);
        _startTimer();
        unawaited(_imagePrefetcher.prefetchNext());
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startTimer() {
    if (_userPaused) return;
    final config = context.read<ConfigProvider>();
    _slideTimer.reschedule(Duration(seconds: config.slideDurationSeconds));
    _slideTimer.start();
  }

  void _nextSlide() {
    final service = context.read<PhotoService>();
    final photo = service.nextPhoto();
    
    if (photo != null && photo.file.path != _currentPhoto?.file.path) {
      _transitionTo(photo);
    }
  }

  void _manualNavigation(bool forward) {
    _slideTimer.stop(); // Stop auto-advance
     
    final service = context.read<PhotoService>();
    final photo = forward ? service.nextPhoto() : service.previousPhoto();
     
    if (photo != null) {
      // Slide direction: next = slide from right, previous = slide from left
      _transitionTo(photo, slideDirection: forward ? SlideDirection.right : SlideDirection.left);
    }
     
    // Restart timer after interaction
    _startTimer();
  }
 
  void _openSettings() {
    _slideTimer.stop(); // Stop auto-advance while in settings
    
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    ).then((_) {
      // Restore immersive mode after returning from settings
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      
      // Re-apply configured screen orientation
      final config = context.read<ConfigProvider>();
      SystemChrome.setPreferredOrientations(_getDeviceOrientations(config.screenOrientation));
      unawaited(_refreshDisplayRotation());
      
      // Pick up photos that arrived in the folder while settings were open
      unawaited(context.read<PhotoService>().refreshPhotos());
      
      // Restart timer when returning from settings
      _startTimer();
    });
  }

  void _toggleUserPause() {
    final paused = !_userPaused;
    _userPausedNotifier.value = paused;
    if (paused) {
      _slideTimer.pause();
    } else if (!_isPaused) {
      _startTimer();
    }
  }

  Future<void> _updatePhotoOrder(String order) async {
    final config = context.read<ConfigProvider>();
    if (config.photoOrder == order) return;
    config.photoOrder = order;
    await config.save();
  }

  Future<void> _toggleDualMode() async {
    final config = context.read<ConfigProvider>();
    config.pairPhotosEnabled = !config.pairPhotosEnabled;
    await config.save();
  }

  Future<void> _openQuickNavigation() async {
    _slideTimer.stop();

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogContext) => _QuickNavigationMenu(
        paused: _userPausedNotifier,
        onPauseToggle: _toggleUserPause,
        onPrevious: () => _manualNavigation(false),
        onNext: () => _manualNavigation(true),
        onSelectPhotoOrder: _updatePhotoOrder,
        onToggleDualMode: _toggleDualMode,
        onOpenSettings: () {
          Navigator.of(dialogContext).pop();
          Future<void>.delayed(Duration.zero, () {
            if (mounted) _openSettings();
          });
        },
      ),
    );

    if (!mounted) return;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    final config = context.read<ConfigProvider>();
    SystemChrome.setPreferredOrientations(_getDeviceOrientations(config.screenOrientation));
    _startTimer();
  }

  /// Resolves pixel dimensions for a bounded pool of photos in the background.
///
/// Only header reads are involved, so this is cheap, but it is kept off the
/// transition path so the first slide never waits on it.
Future<void> _warmDimensions() async {
  final screen = _screenSize;
  if (screen == null) return;
  if (!context.read<ConfigProvider>().pairPhotosEnabled) return;
  if (!PhotoPairLayout.isPaired(
    PhotoPairLayout.forScreen(screen.width, screen.height),
  )) {
    return;
  }
  if (!mounted) return;
  final candidates = context.read<PhotoService>().availablePhotos;
  if (candidates.length < 2) return;
  await Future.wait(
    candidates.take(_maxPairCandidates).map(_photoDimensions.shapeOf),
  );
}

/// Looks for a photo to share the frame with [photo].
///
/// On a landscape frame two portrait photos sit side by side; on a portrait
/// frame two landscape photos are stacked. When nothing suitable is found the
/// frame shows [photo] alone, which is also what happens while the dimensions
/// of the candidates are still unknown.
Future<PhotoEntry?> _findPartner(PhotoEntry photo, int myTransitionId) async {
    final screen = _screenSize;
    if (screen == null) return null;

    final pairing = PhotoPairLayout.forScreen(screen.width, screen.height);
    if (!PhotoPairLayout.isPaired(pairing)) return null;
    if (!context.read<ConfigProvider>().pairPhotosEnabled) return null;

    final candidates = context.read<PhotoService>().availablePhotos;
    if (candidates.length < 2) return null;

    // Resolve dimensions of the photos we might pair with. Bounded so a huge
    // collection cannot stall the transition, and starting after the photo on
    // screen so the partner follows it instead of always being the first
    // matching photo of the collection.
    final pool = PhotoPairLayout.windowAfter(
      photo,
      candidates,
      _maxPairCandidates,
    );
    await Future.wait(
      pool.map((candidate) => _photoDimensions.shapeOf(candidate)),
    );

    if (!mounted || myTransitionId != _transitionId) return null;

    return PhotoPairLayout.partnerFor(
      primary: photo,
      candidates: pool,
      pairing: pairing,
      excludePaths: {
        photo.file.path,
        if (_currentPhoto != null) _currentPhoto!.file.path,
        // The partner on screen must not be picked again, otherwise the second
        // photo of a pair would stay frozen while the first one advances.
        if (_currentPartner != null) _currentPartner!.file.path,
      },
    );
  }

  Future<void> _transitionTo(PhotoEntry photo, {SlideDirection? slideDirection}) async {
    // Increment transaction ID - this invalidates any pending transitions
    final myTransitionId = ++_transitionId;
    
    // Ensure we have screen size (might not be available on first call)
    if (_screenSize == null) {
      // Fallback: use a reasonable default until MediaQuery is available
      _screenSize = const Size(1920, 1080);
    }

    // Find a partner before preloading so both images are ready together.
    final partner = await _findPartner(photo, myTransitionId);
    if (!mounted || myTransitionId != _transitionId) {
      return; // A newer transition was started, abort this one
    }
    
    // Preload the image before starting the transition
    // Use ResizeImage for faster decoding on slower devices.
    // The box size must match what PhotoSlide later asks for, otherwise the
    // ResizeImage cache key differs and the photo gets decoded twice.
    final layout = PhotoPairLayout.forScreen(_screenSize!.width, _screenSize!.height);
    final cell = PhotoSlide.cellSize(
      _screenSize!,
      partner == null ? PhotoPairing.single : layout,
    );
    try {
      await _preloadImage(
        PhotoSlide.createOptimizedProvider(photo.file, cell),
      );
      if (partner != null) {
        await _preloadImage(
          PhotoSlide.createOptimizedProvider(partner.file, cell),
        );
      }
    } catch (e) {
      debugPrint('Failed to preload image: $e');
      // Continue anyway - the image might still load
    }

    // Check if this transition is still valid (not superseded by a newer one)
    if (!mounted || myTransitionId != _transitionId) {
      return; // A newer transition was started, abort this one
    }

    // Force all existing slides to 100% opacity immediately
    // This ensures that if a slide is mid-animation, it becomes fully visible
    // so the new slide can cleanly fade in over it.
    for (var slide in _slides) {
      if (slide.controller.isAnimating) {
        slide.controller.stop();
      }
      slide.controller.value = 1.0;
    }

    // Create controller for new slide
    // Slide animation is faster (300ms) than fade (configurable)
    final config = context.read<ConfigProvider>();
    final duration = slideDirection != null
        ? const Duration(milliseconds: 300)
        : Duration(milliseconds: config.transitionDurationMs);
    
    final controller = AnimationController(
      vsync: this,
      duration: duration,
    );

    final newItem = _SlideItem(
      photo: photo,
      partner: partner,
      controller: controller,
      slideDirection: slideDirection,
    );

    // Load the metadata the info overlay shows, for both photos of the frame
    _logDisplayedPhotos(photo, partner);

    setState(() {
      _isLoading = false;
      _currentPhoto = photo;
      _currentPartner = partner;
      _slides.add(newItem);
    });

    // Let the photo order know what the frame is showing now.
    context.read<PhotoService>().noteDisplayed(photo, partner);

    // Start animation
    controller.forward().then((_) {
      // When finished, remove all slides below this one to save memory
      if (mounted && _slides.contains(newItem)) {
        setState(() {
          while (_slides.first != newItem) {
            _slides.first.controller.dispose();
            _slides.removeAt(0);
          }
        });
      }
      // Prefetch next photo(s) for smoother transitions on lower-end devices
      if (mounted) {
        unawaited(_imagePrefetcher.prefetchNext());
      }
    });
  }

  /// Re-pairs the photo on screen after the frame changed shape, e.g. after a
  /// rotation or when coming back from the settings.
  ///
  /// A partner picked for the previous frame shape is dropped right away: a
  /// landscape frame shows one landscape photo or two portrait photos, a
  /// portrait frame one portrait photo or two landscape photos. A photo left
  /// alone is then paired again, so the frame does not stay half empty until
  /// the next slide.
  void _refitCurrentPartner() {
    final photo = _currentPhoto;
    final size = _screenSize;
    if (photo == null || size == null) return;

    final pairing = PhotoPairLayout.forScreen(size.width, size.height);
    final partner = _currentPartner;
    if (partner != null &&
        PhotoPairLayout.accepts(pairing, photo) &&
        PhotoPairLayout.accepts(pairing, partner)) {
      return;
    }

    _currentPartner = null;
    for (final slide in _slides) {
      if (slide.photo.file.path == photo.file.path) {
        slide.partner = null;
      }
    }

    // A photo that does not fit the frame itself is shown alone.
    if (!PhotoPairLayout.accepts(pairing, photo)) return;

    final id = _transitionId;
    unawaited(() async {
      final found = await _findPartner(photo, id);
      if (found == null || !mounted || id != _transitionId) return;
      if (_currentPhoto?.file.path != photo.file.path) return;
      // The frame changed again while looking for a partner: the refit started
      // by that change decides what fits now.
      if (_screenSize != size) return;

      // Decode with the box size PhotoSlide asks for, so the photo of the new
      // pair is ready when it appears instead of popping in.
      try {
        await _preloadImage(
          PhotoSlide.createOptimizedProvider(
            found.file,
            PhotoSlide.cellSize(size, pairing),
          ),
        );
      } catch (e) {
        debugPrint('Failed to preload image: $e');
      }
      if (!mounted || id != _transitionId) return;
      if (_currentPhoto?.file.path != photo.file.path) return;

      setState(() {
        _currentPartner = found;
        for (final slide in _slides) {
          if (slide.photo.file.path == photo.file.path) {
            slide.partner = found;
          }
        }
      });

      // The new pair needs its own dates and places in the info overlay.
      _logDisplayedPhotos(photo, found);

      // The frame shows a pair now, so the photo order gets both photos at the
      // same rank.
      context.read<PhotoService>().noteDisplayed(photo, found);
    }());
  }

  /// The info overlays to paint over the photos on screen, each one aligned
  /// inside the box of the photo it belongs to: the whole frame in a single
  /// layout, one per half in a split one.
  Widget _photoInfoOverlays(ConfigProvider config) {
    return PhotoInfoLayers(
      photo: _currentPhoto!,
      partner: _currentPartner,
      overlayBuilder: (entry) => PhotoInfoOverlay(
        key: ValueKey(
          'photo_info_${entry.file.path}_${config.photoInfoPosition}_${config.photoInfoSize}_${config.useScriptFontForMetadata}',
        ),
        photo: entry,
        position: config.photoInfoPosition,
        size: config.photoInfoSize,
        locationName: config.geocodingEnabled
            ? _enrichmentController.locationNames[entry.file.path]
            : null,
        useScriptFont: config.useScriptFontForMetadata,
        enhancedContrast: config.photoInfoUseEnhancedContrast,
        textColor: parseHexColor(config.photoInfoColor),
      ),
    );
  }

  /// Overlays constrained to the configured safe area (physical px insets).
  List<Widget> _buildOverlayLayer(ConfigProvider config, EdgeInsets padding) {
    final hasInsets = padding != EdgeInsets.zero;
    final showDebug = config.overlaySafeAreaDebug;

    final overlayChildren = <Widget>[];
    if (config.showClock) {
      overlayChildren.add(ClockOverlay(
        key: ValueKey(
          'clock_${config.clockSize}_${config.clockPosition}_${config.clockFormat}',
        ),
        size: config.clockSize,
        position: config.clockPosition,
        format: config.clockFormat,
        enhancedContrast: config.clockUseEnhancedContrast,
        textColor: parseHexColor(config.clockColor),
      ));
    }
    if (config.showPhotoInfo && _currentPhoto != null) {
      overlayChildren.add(_photoInfoOverlays(config));
    }
    if (config.showCalendarEvents && _calendarEvents.isNotEmpty) {
      overlayChildren.add(CalendarOverlay(
        key: const ValueKey('calendar_overlay'),
        events: _calendarEvents,
        position: config.calendarPosition,
        size: config.calendarSize,
        enhancedContrast: config.calendarUseEnhancedContrast,
        textColor: parseHexColor(config.calendarColor),
      ));
    }
    if (overlayChildren.isEmpty && !showDebug) return const [];

    if (!hasInsets && !showDebug) return overlayChildren;

    return [
      Padding(
        padding: padding,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ...overlayChildren,
            if (showDebug)
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.fromBorderSide(
                        BorderSide(color: Colors.redAccent, width: 1),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  /// Loads the metadata the info overlay shows (EXIF and place name) for the
  /// photos that take the frame, forgetting the ones that leave it.
  Future<void> _logDisplayedPhotos(PhotoEntry photo, PhotoEntry? partner) async {
    final config = context.read<ConfigProvider>();
    await _enrichmentController.enrichDisplayedPhotos(
      photo,
      partner,
      config,
      mounted: mounted,
      onPhotoUpdated: () {
        if (mounted) {
          setState(() {});
        }
      },
      isOnScreenOverride: _isOnScreen,
    );
  }

  /// Whether [photo] is one of the photos the frame currently shows.
  bool _isOnScreen(PhotoEntry photo) =>
      _currentPhoto?.file.path == photo.file.path ||
      _currentPartner?.file.path == photo.file.path;

  /// Preloads an image and waits for it to be fully decoded
  Future<void> _preloadImage(ImageProvider provider) {
    final completer = Completer<void>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        completer.complete();
        stream.removeListener(listener);
      },
      onError: (error, stackTrace) {
        completer.completeError(error, stackTrace);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  @override
  void dispose() {
    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    NativeScreenControlService.removeScreenOnListener(_handleNativeScreenWake);
    
    // Remove config listener
    try {
      context.read<ConfigProvider>().removeListener(_onConfigChanged);
    } catch (e) {
      // Ignore if context is already disposed
    }
    
    // Stop Keep Alive service if it was running
    KeepAliveService.stopService();
    
    _photosSubscription?.cancel();
    _scheduleSubscription?.cancel();
    _scheduleTimer?.cancel();
    _wakeTimer?.cancel();
    _calendarTimer?.cancel();
    _photoDimensions.dispose();
    _enrichmentController.dispose();
    _slideTimer.dispose();
    _userPausedNotifier.dispose();
    for (var slide in _slides) {
      slide.controller.dispose();
    }
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Cache screen size for optimized image loading
    // IMPORTANT: Use physical pixels (multiply by devicePixelRatio)
    final mediaQuerySize = MediaQuery.of(context).size;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final physicalSize = Size(
      mediaQuerySize.width * devicePixelRatio,
      mediaQuerySize.height * devicePixelRatio,
    );
    if (_screenSize != physicalSize) {
      if (kDebugMode) {
        debugPrint('Screen size changed: ${_screenSize?.width.toInt()}x${_screenSize?.height.toInt()} -> ${physicalSize.width.toInt()}x${physicalSize.height.toInt()} (logical: ${mediaQuerySize.width.toInt()}x${mediaQuerySize.height.toInt()}, dpr: $devicePixelRatio)');
      }
      _screenSize = physicalSize;
      // The pair on screen was picked for the previous frame shape: it may no
      // longer fit, or a photo left alone may be pairable again.
      _refitCurrentPartner();
    }
    final config = context.watch<ConfigProvider>();
    
    // React to schedule config changes
    _updateDisplaySchedule(config);
    
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_slides.isEmpty) {
      return Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openSettings,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.photo_library_outlined, size: 64, color: Colors.white54),
                SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context)!.noPhotosFound,
                  style: TextStyle(color: Colors.white, fontSize: 20),
                ),
                SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.tapCenterToOpenSettings,
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final safeAreaPadding = OverlaySafeAreaInsets(
      left: config.overlayInsetLeft,
      top: config.overlayInsetTop,
      right: config.overlayInsetRight,
      bottom: config.overlayInsetBottom,
    ).resolve(_displayRotation, devicePixelRatio);
    final applySafeAreaToPhoto = config.overlaySafeAreaAppliesToPhoto && safeAreaPadding != EdgeInsets.zero;
    Widget photoLayer(Widget child) =>
        applySafeAreaToPhoto ? Padding(padding: safeAreaPadding, child: child) : child;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Content Layer (Custom Stack)
          ..._slides.map((slide) {
            final child = PhotoSlide(
              key: ValueKey(
                slide.partner == null
                    ? slide.photo.file.path
                    : '${slide.photo.file.path}|${slide.partner!.file.path}',
              ),
              photo: slide.photo,
              partner: slide.partner,
              pairing: _screenSize == null
                  ? PhotoPairing.single
                  : PhotoPairLayout.forScreen(
                      _screenSize!.width,
                      _screenSize!.height,
                    ),
              screenSize: _screenSize!,
              blurBorders: config.blurBorders,
              photoFit: config.photoFit,
            );
            
            // Use slide animation for manual navigation, fade for auto-advance
            if (slide.slideDirection != null) {
              // Slide from right (next) or left (previous)
              final beginOffset = slide.slideDirection == SlideDirection.right
                  ? const Offset(1.0, 0.0)  // Start from right
                  : const Offset(-1.0, 0.0); // Start from left
              
              return photoLayer(SlideTransition(
                position: Tween<Offset>(
                  begin: beginOffset,
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: slide.controller,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              ));
            } else {
              // Fade transition for auto-advance
              return photoLayer(FadeTransition(
                opacity: slide.controller,
                child: child,
              ));
            }
          }).toList(),

          // 2-4. Overlays constrained to the configured safe area (passe-partout).
          ..._buildOverlayLayer(config, safeAreaPadding),

          // 5. Touch Layer (Invisible, on top)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (details) {
                if (_isDisplayOff) {
                  _wakeOnTap();
                  return;
                }
                final width = MediaQuery.of(context).size.width;
                final dx = details.globalPosition.dx;
                debugPrint("Tap detected at x=$dx (Screen width: $width)");
                
                if (dx > width * 0.75) {
                  debugPrint("Action: Tap Next");
                  _manualNavigation(true); // Right 25% -> Next
                } else if (dx < width * 0.25) {
                  debugPrint("Action: Tap Previous");
                  _manualNavigation(false); // Left 25% -> Previous
                } else {
                  debugPrint("Action: Open Quick Navigation");
                  _openQuickNavigation();
                }
              },
              onHorizontalDragEnd: (details) {
                if (_isDisplayOff) {
                  _wakeOnTap();
                  return;
                }
                final velocity = details.primaryVelocity!;
                debugPrint("Drag ended with velocity: $velocity");
                
                if (velocity < 0) {
                  debugPrint("Action: Swipe Left -> Next");
                  _manualNavigation(true); // Swipe Left -> Next
                } else if (velocity > 0) {
                  debugPrint("Action: Swipe Right -> Previous");
                  _manualNavigation(false); // Swipe Right -> Previous
                }
              },
            ),
          ),
          
          // 5. Black overlay when display is "off" (for LCD displays)
          // Uses IgnorePointer so touch events pass through to the layer below
          if (_isDisplayOff)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }

  /// Loads the calendar events of today and tomorrow, then keeps them fresh.
  void _initCalendarEvents() {
    unawaited(_refreshCalendarEvents());
    _calendarTimer?.cancel();
    // A quarter hour keeps the two days current after a sync, without querying
    // the calendar provider on every slide change.
    _calendarTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => unawaited(_refreshCalendarEvents()),
    );
  }

  /// Re-reads the events of today and tomorrow, or clears them when the
  /// overlay is disabled or the calendar is not readable.
  Future<void> _refreshCalendarEvents() async {
    final config = context.read<ConfigProvider>();
    if (!config.showCalendarEvents) {
      if (mounted && _calendarEvents.isNotEmpty) {
        setState(() => _calendarEvents = const []);
      }
      return;
    }

    final source = context.read<CalendarEventSource>();
    try {
      if (!await source.hasPermission()) {
        if (mounted && _calendarEvents.isNotEmpty) {
          setState(() => _calendarEvents = const []);
        }
        return;
      }
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 2));
      final events = await source.eventsBetween(start, end);
      if (!mounted) return;
      setState(() => _calendarEvents = events);
    } catch (e) {
      _log.warning('Failed to load calendar events: $e');
    }
  }

  /// Initialize Keep Alive service based on config
  void _configureImageCache() {
    try {
      final cache = PaintingBinding.instance.imageCache;
      // Conservative defaults for old tablets; allow growth if more RAM
      cache.maximumSize = 50;
      cache.maximumSizeBytes = 256 * 1024 * 1024; // 256 MB
    } catch (_) {}
  }

    Future<void> _initKeepAliveService() async {
    final config = context.read<ConfigProvider>();
    if (config.keepAliveEnabled) {
      await KeepAliveService.startService();
    }
    
    // Listen to config changes to start/stop service
    config.addListener(_onConfigChanged);
  }

  /// Handle config changes for the Keep Alive service and the calendar overlay
  void _onConfigChanged() {
    final config = context.read<ConfigProvider>();
    final shouldRun = config.keepAliveEnabled;
    
    // Start or stop service based on config
    if (shouldRun) {
      KeepAliveService.startService();
    } else {
      KeepAliveService.stopService();
    }

    // Enabling the calendar overlay (or changing which calendar is readable)
    // must load the events right away.
    unawaited(_refreshCalendarEvents());
  }
  // Prefetching is now handled by ImagePrefetcher

}


class _SlideItem {
  final PhotoEntry photo;
  /// Second photo shown alongside [photo], or null when the frame shows one.
  PhotoEntry? partner;
  final AnimationController controller;
  final SlideDirection? slideDirection; // null = fade, left/right = slide

  _SlideItem({
    required this.photo,
    this.partner,
    required this.controller,
    this.slideDirection,
  });
}

/// Direction for slide animation
enum SlideDirection { left, right }

class _QuickNavigationMenu extends StatelessWidget {
  const _QuickNavigationMenu({
    required this.paused,
    required this.onPauseToggle,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectPhotoOrder,
    required this.onToggleDualMode,
    required this.onOpenSettings,
  });

  final ValueListenable<bool> paused;
  final VoidCallback onPauseToggle;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Future<void> Function(String order) onSelectPhotoOrder;
  final Future<void> Function() onToggleDualMode;
  final VoidCallback onOpenSettings;

  static const List<(IconData, String)> _photoOrders = [
    (Icons.casino, 'random'),
    (Icons.photo_camera, 'exif'),
    (Icons.add, 'creation'),
    (Icons.update, 'modification'),
  ];

  String _photoOrderLabel(AppLocalizations l10n, String order) {
    switch (order) {
      case 'exif':
        return l10n.photoOrderExif;
      case 'creation':
        return l10n.photoOrderCreation;
      case 'modification':
        return l10n.photoOrderModification;
      case 'random':
      default:
        return l10n.photoOrderRandom;
    }
  }

  Future<void> _showPhotoOrderPicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (pickerContext) => SimpleDialog(
        title: Text(l10n.photoOrder),
        children: [
          for (final entry in _photoOrders)
            SimpleDialogOption(
              onPressed: () {
                Navigator.of(pickerContext).pop();
                unawaited(onSelectPhotoOrder(entry.$2));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Icon(entry.$1, size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _photoOrderLabel(l10n, entry.$2),
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final config = context.watch<ConfigProvider>();
    final isDual = config.pairPhotosEnabled;
    const buttonColor = Color.fromRGBO(255, 255, 255, 0.12);

    return Dialog(
      backgroundColor: const Color.fromRGBO(20, 20, 20, 0.94),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: paused,
                    builder: (context, isPaused, _) => _QuickNavButton(
                      icon: isPaused ? Icons.play_arrow : Icons.pause,
                      label: isPaused ? l10n.quickNavResume : l10n.quickNavPause,
                      backgroundColor: buttonColor,
                      onPressed: onPauseToggle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickNavButton(
                    icon: Icons.skip_previous,
                    label: l10n.quickNavPrevious,
                    backgroundColor: buttonColor,
                    onPressed: onPrevious,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickNavButton(
                    icon: Icons.skip_next,
                    label: l10n.quickNavNext,
                    backgroundColor: buttonColor,
                    onPressed: onNext,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _QuickNavButton(
                    icon: Icons.shuffle,
                    label: l10n.quickNavPhotoOrder,
                    subtitle: _photoOrderLabel(l10n, config.photoOrder),
                    backgroundColor: buttonColor,
                    onPressed: () => _showPhotoOrderPicker(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickNavButton(
                    icon: Icons.settings,
                    label: l10n.settings,
                    backgroundColor: buttonColor,
                    onPressed: onOpenSettings,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickNavButton(
                    icon: isDual ? Icons.view_column : Icons.photo,
                    label: isDual ? l10n.quickNavDualMode : l10n.quickNavSingleMode,
                    backgroundColor: buttonColor,
                    onPressed: onToggleDualMode,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickNavButton extends StatelessWidget {
  const _QuickNavButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.onPressed,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Color backgroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 104),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color.fromRGBO(255, 255, 255, 0.72)),
            ),
          ],
        ],
      ),
    );
  }
}
