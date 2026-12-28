import 'dart:async';

import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:dio/dio.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:isar_community/isar.dart';
import 'package:logger/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sentry_dio/sentry_dio.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import 'app/app_lifecycle_observer.dart';
import 'app/backup/continuity_restore_notice_banner.dart';
import 'app/backup/database_backup_exclusion.dart';
import 'app/app_locale.dart';
import 'app/notification/notification_tap_handler.dart';
import 'app/background/background_callback.dart';
import 'app/background/background_task_registrar.dart';
import 'app/orientation/orientation_lock.dart';
import 'app/haptics/haptics_providers.dart';
import 'features/force_update/force_update.dart';
import 'features/monitoring/services/error_reporter.dart';
import 'features/monitoring/services/sentry_diagnostics.dart';
import 'features/monitoring/services/unexpected_error_monitor.dart';
import 'features/monitoring/services/url_redaction.dart';
import 'features/monitoring/services/firebase_analytics_service.dart';
import 'features/monitoring/services/throttled_analytics_service.dart';
import 'features/carplay/services/carplay_providers.dart';
import 'features/onboarding/presentation/widgets/sync_intro_launcher.dart';
import 'features/sync/data/device_model_name.dart';
import 'features/player/services/audio_handler_provider.dart';
import 'features/review_prompt/presentation/review_prompt_gate.dart';
import 'features/settings/presentation/controllers/last_tab_controller.dart';
import 'features/settings/presentation/controllers/locale_controller.dart';
import 'features/settings/presentation/controllers/theme_controller.dart';
import 'features/settings/presentation/widgets/opml_file_receiver.dart';
import 'l10n/app_localizations.dart';
import 'routing/app_router.dart';

/// Optional analytics observer attached to the router for screen_view tracking.
///
/// Overridden in `_startApp` when Firebase is available; null otherwise.
final firebaseAnalyticsObserverProvider = Provider<FirebaseAnalyticsObserver?>(
  (ref) => null,
);

Future<void> appMain({required Flavor flavor}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final flavorConfig = switch (flavor) {
    Flavor.dev => FlavorConfig.dev,
    Flavor.stg => FlavorConfig.stg,
    Flavor.prod => FlavorConfig.prod,
  };
  FlavorConfig.initialize(flavorConfig);
  final presetConfigBaseUrl = flavorConfig.presetConfigBaseUrl;

  final prefs = await SharedPreferences.getInstance();
  // Read before the container exists: Sentry and Analytics need it first.
  final installId = await InstallIdRepositoryImpl(
    DeviceScopedIdStore(
      DeviceOnlyStore.platform(),
      SharedPreferencesDataSource(prefs),
    ),
  ).getOrCreate();

  FirebaseAnalytics? firebaseAnalytics;
  if (flavorConfig.enableAnalytics) {
    try {
      await Firebase.initializeApp();
      firebaseAnalytics = FirebaseAnalytics.instance;
      await firebaseAnalytics.setConsent(
        adStorageConsentGranted: false,
        adUserDataConsentGranted: false,
        adPersonalizationSignalsConsentGranted: false,
        analyticsStorageConsentGranted: true,
      );
      await firebaseAnalytics.setUserId(id: installId);
      final optIn = prefs.getBool('analytics.opt_in') ?? true;
      await firebaseAnalytics.setAnalyticsCollectionEnabled(optIn);
      if (kDebugMode) {
        debugPrint('[FIREBASE] init OK installId=$installId optIn=$optIn');
      }
    } on Object catch (e, stack) {
      if (kDebugMode) {
        debugPrint('[FIREBASE] init failed: $e\n$stack');
      }
      firebaseAnalytics = null;
    }
  } else if (kDebugMode) {
    debugPrint(
      '[FIREBASE] SKIPPED — enableAnalytics=false for flavor ${flavor.name}',
    );
  }

  const sentryDsn = String.fromEnvironment('SENTRY_DSN');

  const sentryEnvironment = String.fromEnvironment('SENTRY_ENVIRONMENT');

  if (flavorConfig.enableCrashReporting && sentryDsn.isNotEmpty) {
    await SentryFlutter.init(
      (options) {
        options.dsn = sentryDsn;
        options.environment = sentryEnvironment.isNotEmpty
            ? sentryEnvironment
            : flavor.name;
        options.tracesSampleRate = 0;
        options.debug = sentryDebugEnabled;
        options.beforeSend = (event, _) => scrubEventUrls(event);
      },
      appRunner: () async {
        Sentry.configureScope((scope) {
          scope.setUser(SentryUser(id: installId));
          scope.setTag('install_id', installId);
        });
        // Diagnostic: verify foreground Sentry pipeline on boot.
        // Remove once investigation is resolved.
        if (sentryDiagnosticsEnabled) {
          unawaited(
            Sentry.captureMessage(
                  'app-boot: Sentry initialized',
                  level: SentryLevel.info,
                )
                .then((sentryId) {
                  if (kDebugMode) {
                    debugPrint(
                      '[SENTRY-DIAG] boot captureMessage sentryId=$sentryId',
                    );
                  }
                })
                .catchError((Object error, StackTrace stackTrace) {
                  if (kDebugMode) {
                    debugPrint(
                      '[SENTRY-DIAG] boot captureMessage failed: $error',
                    );
                  }
                }),
          );
        }
        await _startApp(
          presetConfigBaseUrl,
          prefs: prefs,
          firebaseAnalytics: firebaseAnalytics,
        );
      },
    );
  } else {
    if (kDebugMode) {
      debugPrint(
        '[SENTRY-DIAG] Sentry SKIPPED — '
        'enableCrashReporting=${flavorConfig.enableCrashReporting}, '
        'dsnEmpty=${sentryDsn.isEmpty}',
      );
    }
    await _startApp(
      presetConfigBaseUrl,
      prefs: prefs,
      firebaseAnalytics: firebaseAnalytics,
    );
  }
}

Future<void> _startApp(
  String presetConfigBaseUrl, {
  required SharedPreferences prefs,
  required FirebaseAnalytics? firebaseAnalytics,
}) async {
  final container = await bootstrapAppContainer(
    presetConfigBaseUrl: presetConfigBaseUrl,
    prefs: prefs,
    firebaseAnalytics: firebaseAnalytics,
  );

  // Run cache eviction non-blocking after startup
  _runCacheEviction(container, container.read(isarProvider));

  // Initialize background refresh (guarded for unsupported platforms)
  try {
    await Workmanager().initialize(backgroundCallback);
    final settingsRepo = container.read(appSettingsRepositoryProvider);
    if (settingsRepo.getAutoSync()) {
      await BackgroundTaskRegistrar.register(
        intervalMinutes: settingsRepo.getSyncIntervalMinutes(),
        wifiOnly: settingsRepo.getWifiOnlySync(),
        inputData: BackgroundTaskRegistrar.buildInputData(settingsRepo),
      );
    }
  } catch (e, stack) {
    // Workmanager not available or platform error — non-critical
    final logger = container.read(namedLoggerProvider('BackgroundRefresh'));
    logger.w(
      'Failed to initialize background refresh',
      error: e,
      stackTrace: stack,
    );
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AppLifecycleObserver(child: MyApp()),
    ),
  );
}

/// Opens the database and builds the root [ProviderContainer], running the
/// boot steps the first frame depends on (audio handler, last-played restore,
/// preset summaries).
///
/// Shared with the store-screenshot integration test so it boots the same
/// container as production instead of a hand-maintained copy. The test passes
/// a throwaway [databaseDirectory] and its own [overrides]; production leaves
/// both at their defaults.
Future<ProviderContainer> bootstrapAppContainer({
  required String presetConfigBaseUrl,
  required SharedPreferences prefs,
  required FirebaseAnalytics? firebaseAnalytics,
  String? databaseDirectory,
  List<Override> overrides = const [],
}) async {
  final dirPath =
      databaseDirectory ?? (await getApplicationDocumentsDirectory()).path;
  // Standalone logger: ProviderContainer cannot be built before Isar is
  // open (Isar is a container override), so the logger provider is not
  // yet available. A plain Logger is sufficient for surfacing open
  // failures.
  final isarOpenLogger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 8,
      lineLength: 80,
      colors: true,
      printEmojis: false,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
    level: Level.debug,
  );
  Sentry.addBreadcrumb(
    Breadcrumb(
      message: 'Opening Isar database',
      category: 'database',
      data: {'directory': dirPath},
    ),
  );
  final Isar isar;
  try {
    isar = await openAppDatabase(
      directory: dirPath,
      // Read before the container exists, since Isar is one of its
      // overrides. Null when device-only storage fails, so a session-only
      // id is never recorded and a later launch tries again.
      deviceId: await DeviceScopedIdStore(
        DeviceOnlyStore.platform(),
        SharedPreferencesDataSource(prefs),
      ).getDurable(DeviceScopedIdStore.deviceIdKey),
      logger: isarOpenLogger,
    );
    Sentry.addBreadcrumb(
      Breadcrumb(message: 'Isar opened', category: 'database'),
    );
  } on IsarError catch (e, stack) {
    // Schema-mismatch errors are recovered inside openIsarWithRecovery
    // by deleting the database; reaching this catch means the recovery
    // path was skipped (non-schema error) or the retried open also
    // failed. Capture explicitly so the failure mode is visible in
    // Sentry even though it would otherwise propagate to the zone
    // error handler — a breadcrumb alone would not carry the message.
    await Sentry.captureException(
      e,
      stackTrace: stack,
      withScope: (scope) {
        scope.setTag('subsystem', 'isar_open');
        scope.setContexts('isar', {'message': e.message});
      },
    );
    rethrow;
  }
  // iOS only: Android keeps the database out of backups through its backup
  // rules, which need no runtime call.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await DatabaseBackupExclusion(
      logger: isarOpenLogger,
    ).excludeDatabase(dirPath);
  }
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5),
    ),
  );

  if (FlavorConfig.current.enableHttpTracing) {
    dio.addSentry();
  }

  final cacheDir = await getApplicationCacheDirectory();
  final packageInfo = await PackageInfo.fromPlatform();

  // Diagnostic: bridge foreground feed-sync structured events into Sentry
  // so we can distinguish which sync path ran (foreground vs background)
  // and inspect stoppedEarly / cleanup behavior. Remove once investigation
  // is resolved.
  void feedSyncDiagnostic(String event, Map<String, Object?> data) {
    Sentry.addBreadcrumb(
      Breadcrumb(message: event, category: 'feed.sync', data: data),
    );
    if (sentryDiagnosticsEnabled && event == 'feed-sync:parse-complete') {
      unawaited(
        Sentry.captureMessage(
          event,
          level: SentryLevel.info,
          withScope: (scope) => scope.setContexts('feed_sync', data),
        ),
      );
    }
  }

  const forceUpdateConfigUrl = String.fromEnvironment(forceUpdateConfigUrlEnv);

  final errorMonitor = _installErrorMonitor();

  final container = ProviderContainer(
    observers: [?errorMonitor?.providerObserver],
    overrides: [
      isarProvider.overrideWithValue(isar),
      syncedSettingsIsarProvider.overrideWithValue(isar),
      dioProvider.overrideWithValue(dio),
      cacheDirProvider.overrideWithValue(cacheDir.path),
      sharedPreferencesProvider.overrideWithValue(prefs),
      packageInfoProvider.overrideWithValue(packageInfo),
      deviceModelNameProvider.overrideWithValue(lookUpDeviceModelName),
      analyticsServiceProvider.overrideWithValue(
        firebaseAnalytics == null
            ? FakeAnalyticsService()
            : ThrottledAnalyticsService(
                FirebaseAnalyticsService(firebaseAnalytics),
              ),
      ),
      firebaseAnalyticsObserverProvider.overrideWithValue(
        firebaseAnalytics == null
            ? null
            : FirebaseAnalyticsObserver(analytics: firebaseAnalytics),
      ),
      presetConfigBaseUrlProvider.overrideWithValue(presetConfigBaseUrl),
      feedSyncDiagnosticSinkProvider.overrideWithValue(feedSyncDiagnostic),
      forceUpdateConfigUrlProvider.overrideWithValue(forceUpdateConfigUrl),
      backgroundTaskCancellerProvider.overrideWithValue(
        BackgroundTaskRegistrar.cancelAll,
      ),
      // Wire repository warnings through logger + reporter without
      // capturing a late container reference: the override builder reads
      // both seams from its own `ref`, so the sink closure is bound to
      // the container under construction.
      forceUpdateWarningSinkProvider.overrideWith(
        (ref) => buildForceUpdateWarningSink(
          logger: ref.watch(namedLoggerProvider('ForceUpdate')),
          reporter: ref.watch(forceUpdateReporterProvider),
        ),
      ),
      ...overrides,
    ],
  );

  // Before the audio handler starts: from then on a head unit can load an
  // episode, and a source only goes through the cache if it was on by then.
  await container.read(streamCacheServiceProvider).configure();

  // Initialize audio service for platform media controls. Listened as well
  // as awaited: Android Auto can launch the app in the background, where no
  // screen watches the speed, and paused subscriptions would leave the
  // now-playing controls showing stale values.
  container.listen(audioHandlerProvider, (_, _) {});
  await container.read(audioHandlerProvider.future);

  // After the audio handler, which the restore stops playback through, and
  // before anything below reads user data: a device just migrated by the
  // OS has the continuity snapshot but an empty database.
  if (await container.read(restoreDetectorProvider).restoreIfEmpty()) {
    container.read(continuityRestoreNoticeProvider).raise();
  }

  // Synced settings move into Isar; the copy cannot be a migration step,
  // which has no access to SharedPreferences. After the restore: a copied
  // key gets a fresh clock, so copied first, preferences the OS carried
  // over (older than the snapshot when a manual restore changed settings
  // without writing them back) would beat the restored values. Keys the
  // restore filled are skipped; reads fall back to preferences until then.
  await SyncedSettingsStore(
    SharedPreferencesDataSource(prefs),
    isar: isar,
  ).copyFromPreferences(prefs.getKeys());

  // The database stays out of OS backups, so until a snapshot exists a
  // backup would carry no user data. Not awaited: an export would hold the
  // first frame.
  unawaited(container.read(autoSnapshotSchedulerProvider).onLaunch());

  // Keep the player on the now-playing podcast's audio settings. Listened
  // rather than read: an unlistened provider pauses its subscriptions.
  container.listen(effectiveAudioSettingsApplierProvider, (_, _) {});

  // Keep the sleep timer following chapter boundaries while no sleep-timer
  // widget is on screen (backgrounded app, covered route).
  container.listen(sleepTimerControllerProvider, (_, _) {});

  // Answer the CarPlay scene. iOS only: the channel has no Android side.
  // Listened rather than read, as above: a head unit can launch the app in
  // the background, where no screen watches the speed or the list data, and
  // paused subscriptions would leave CarPlay showing stale values.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    container.listen(carPlayBridgeProvider, (_, _) {});
  }

  // Restore last played episode for mini player
  await _restoreLastPlayed(container);

  // Fetch preset summaries from remote
  final spLogger = container.read(namedLoggerProvider('Preset'));
  spLogger.d(
    'Fetching preset config from: '
    '$presetConfigBaseUrl',
  );
  final configRepo = container.read(presetConfigRepositoryProvider);
  final rootMeta = await configRepo.fetchRootMeta();
  spLogger.d(
    'Preset config dataVersion=${rootMeta.dataVersion}, '
    'schemaVersion=${rootMeta.schemaVersion}, '
    'presets=${rootMeta.presets.length}',
  );
  await configRepo.reconcileCache(rootMeta.presets);
  configRepo.setPresetSummaries(rootMeta.presets);
  container
      .read(presetSummariesProvider.notifier)
      .setSummaries(rootMeta.presets);
  container
      .read(presetSchemaVersionProvider.notifier)
      .setSchemaVersion(rootMeta.schemaVersion);

  return container;
}

/// Starts forwarding unexpected logged errors and provider failures to
/// Sentry; null when Sentry is not running (debug without a DSN, flavors
/// without crash reporting).
///
/// Installed only after the Isar open, which captures its own failure
/// explicitly. Background isolates are separate and keep their explicit
/// captures, so they do not install this.
UnexpectedErrorMonitor? _installErrorMonitor() {
  if (!Sentry.isEnabled) return null;
  final monitor = UnexpectedErrorMonitor(reporter: const SentryErrorReporter());
  Logger.addLogListener(monitor.onLogEvent);
  return monitor;
}

/// Runs podcast cache eviction in the background.
///
/// Removes stale cached (non-subscribed) podcasts that haven't
/// been accessed recently. Non-blocking -- errors are logged
/// but don't affect app startup.
void _runCacheEviction(ProviderContainer container, Isar isar) {
  final logger = container.read(namedLoggerProvider('CacheEviction'));
  final subscriptionRepo = container.read(subscriptionRepositoryProvider);

  final evictionService = PodcastCacheEvictionService(
    subscriptionRepository: subscriptionRepo,
    isar: isar,
    logger: logger,
  );

  // Fire-and-forget -- non-blocking startup
  // ignore: unawaited_futures
  evictionService.evict().then(
    (_) {},
    onError: (Object error, StackTrace stack) {
      logger.e('Cache eviction failed', error: error, stackTrace: stack);
    },
  );
}

/// Restores the last played episode into [NowPlayingController].
///
/// Queries [PlaybackHistoryRepository] for the most recent incomplete episode
/// and populates the mini player metadata so it appears on app launch.
Future<void> _restoreLastPlayed(ProviderContainer container) async {
  try {
    final historyRepo = container.read(playbackHistoryRepositoryProvider);
    final lastPlayed = await historyRepo.getLastPlayed();
    if (lastPlayed == null) return;

    final episodeRepo = container.read(episodeRepositoryProvider);
    final episode = await episodeRepo.getById(lastPlayed.episodeId);
    if (episode == null) return;

    final subscriptionRepo = container.read(subscriptionRepositoryProvider);
    final subscription = await subscriptionRepo.getById(episode.podcastId);

    container
        .read(nowPlayingControllerProvider.notifier)
        .setNowPlaying(
          NowPlayingInfo(
            episodeUrl: episode.audioUrl,
            episodeTitle: episode.title,
            podcastTitle: subscription?.title ?? '',
            artworkUrl: episode.imageUrl ?? subscription?.artworkUrl,
            // The length the player measured wins over the feed's, so the
            // restored player does not jump once the audio loads (#842).
            totalDuration: EpisodeWithProgress(
              episode: episode,
              history: lastPlayed,
            ).duration,
            savedPosition: Duration(milliseconds: lastPlayed.positionMs),
            episode: episode,
            itunesId: subscription?.itunesId,
            episodeGuid: episode.guid,
            feedUrl: subscription?.feedUrl,
          ),
        );
  } catch (_) {
    // Non-critical: silently ignore restore failures
  }
}

/// Root application widget.
///
/// Creates the [MaterialApp.router] with the application router
/// and theme configuration. Watches [ThemeModeController],
/// [TextScaleController], and [LocaleController] to apply live settings
/// changes.
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final GoRouter _router;
  final _orientationLock = OrientationLock();

  @override
  void initState() {
    super.initState();
    final faObserver = ref.read(firebaseAnalyticsObserverProvider);
    _router = createAppRouter(
      prefs: ref.read(sharedPreferencesProvider),
      container: ProviderScope.containerOf(context, listen: false),
      lastTabIndex: ref.read(lastTabControllerProvider),
      observers: [?faObserver],
    );
    unawaited(_initNotificationTapHandler());
    _orientationLock.applyWhenResumed();
  }

  Future<void> _initNotificationTapHandler() async {
    try {
      final handler = NotificationTapHandler(router: _router);
      final plugin = FlutterLocalNotificationsPlugin();
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings(
          '@drawable/$androidNotificationSmallIcon',
        ),
        // defaultPresent* tells the UNUserNotificationCenterDelegate to show
        // the banner/list/sound when a notification arrives while the app is
        // in the foreground. Without these, iOS treats the notification as
        // suppressed and it never lands in Notification Center at all.
        //
        // requestXxxPermission must stay false: this init only registers the
        // tap handler, and the plugin's defaults would otherwise raise the iOS
        // permission dialog over onboarding. Permission is requested lazily
        // when the user enables new-episode notifications in feed sync
        // settings, which is the only feature that posts notifications.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentBanner: true,
          defaultPresentList: true,
          defaultPresentSound: true,
        ),
      );
      await plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse:
            handler.onDidReceiveNotificationResponse,
      );

      // Handle cold start: check if app was launched by notification.
      final launchDetails = await plugin.getNotificationAppLaunchDetails();
      final didLaunch = launchDetails?.didNotificationLaunchApp ?? false;
      if (!didLaunch) return;

      final coldStartPayload = launchDetails?.notificationResponse?.payload;
      final route = NotificationTapHandler.parseNotificationRoute(
        coldStartPayload,
      );

      if (route == null) {
        unawaited(
          Sentry.captureMessage(
            'notif-init: cold-start launched by notification but '
            'route parse returned null',
            level: SentryLevel.warning,
            withScope: (scope) {
              scope.setContexts('notification_cold_start', {
                'payloadPresent': coldStartPayload != null,
                'payloadLength': coldStartPayload?.length ?? 0,
              });
            },
          ),
        );
        return;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _router.push(route);
        } on Object catch (e, stack) {
          unawaited(
            Sentry.captureException(
              e,
              stackTrace: stack,
              withScope: (scope) {
                scope.setContexts('notification_cold_start', {'route': route});
              },
            ),
          );
        }
      });
    } on Object catch (e, stack) {
      unawaited(Sentry.captureException(e, stackTrace: stack));
    }
  }

  @override
  void dispose() {
    _orientationLock.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeControllerProvider);
    final textScale = ref.watch(textScaleControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final hapticPlayer = ref.watch(hapticPlayerProvider);

    // Above MaterialApp so routes, dialogs, and sheets all share one player.
    return HapticsScope(
      player: hapticPlayer,
      child: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp.router(
          title: 'audiflow',
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeResolutionCallback: resolveSupportedLocale,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          // ThemedSystemUiOverlay is outermost so every route, including
          // the gates below, has a status bar style to fall back on; icons
          // then recover after a transient region (the full player's
          // Cupertino sheet) goes away.
          // The gate is placed inside MaterialApp.builder so it has
          // access to MaterialLocalizations + AppLocalizations and sits
          // above the router subtree — HardUpdate / Maintenance render
          // before any route mounts.
          builder: (context, child) => ThemedSystemUiOverlay(
            child: IntlLocaleSync(
              child: ForceUpdateGate(
                child: ReviewPromptGate(
                  child: ContinuityRestoreNoticeBanner(
                    child: SyncIntroLauncher(
                      router: _router,
                      child: OpmlFileReceiver(child: child!),
                    ),
                  ),
                ),
              ),
            ),
          ),
          routerConfig: _router,
        ),
      ),
    );
  }
}
