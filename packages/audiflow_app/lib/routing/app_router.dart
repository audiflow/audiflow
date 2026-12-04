import 'dart:async';

import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../features/consent/presentation/screens/consent_screen.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../features/onboarding/presentation/screens/getting_started_hub_screen.dart';
import '../features/onboarding/presentation/screens/migration_guide_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_carousel_screen.dart';
import '../features/onboarding/presentation/screens/sync_intro_screen.dart';
import '../features/podcast_detail/presentation/screens/episode_detail_screen.dart';
import '../features/station/presentation/screens/station_detail_screen.dart';
import '../features/station/presentation/screens/station_edit_screen.dart';
import '../features/station/presentation/screens/station_list_screen.dart';
import '../features/podcast_detail/presentation/screens/podcast_detail_screen.dart';
import '../features/podcast_detail/presentation/screens/smart_playlist_episodes_screen.dart';
import '../features/podcast_detail/presentation/screens/smart_playlist_group_episodes_screen.dart';
import '../features/queue/presentation/screens/queue_screen.dart';
import '../features/search/presentation/screens/search_screen.dart';
import '../features/settings/presentation/screens/about_screen.dart';
import '../features/settings/presentation/screens/privacy_settings_screen.dart';
import '../features/settings/presentation/screens/appearance_settings_screen.dart';
import '../features/download/presentation/screens/download_management_screen.dart';
import '../features/player/presentation/screens/transcript_screen.dart';
import '../features/share/presentation/screens/deep_link_screen.dart';
import '../features/settings/presentation/screens/downloads_settings_screen.dart';
import '../features/settings/presentation/screens/feed_sync_settings_screen.dart';
import '../features/settings/presentation/screens/playback_settings_screen.dart';
import '../features/parental_control/presentation/screens/parental_control_settings_screen.dart';
import '../features/parental_control/presentation/screens/pin_change_screen.dart';
import '../features/parental_control/presentation/screens/pin_setup_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/settings/presentation/screens/backup_restore_confirm_screen.dart';
import '../features/settings/presentation/screens/storage_settings_screen.dart';
import '../features/sync/presentation/screens/sync_add_device_screen.dart';
import '../features/sync/presentation/screens/sync_join_screen.dart';
import '../features/sync/presentation/screens/sync_settings_screen.dart';
import '../features/settings/presentation/screens/design_gallery_screen.dart';
import '../features/settings/presentation/screens/haptics_catalog_screen.dart';
import '../features/settings/presentation/screens/developer_settings_screen.dart';
import 'material_route.dart';
import 'scaffold_with_nav_bar.dart';

/// SharedPreferences key for the onboarding-completion flag.
///
/// Mirrored in [OnboardingCompletionController]; defined here so the
/// router redirect can check it synchronously without depending on
/// the controller layer.
const _kOnboardingCompletedKey = 'onboarding.carousel_completed_v1';

/// Application route paths.
///
/// These constants define all route paths used in the application.
class AppRoutes {
  static const String search = '/search';
  static const String library = '/library';
  static const String queue = '/queue';
  static const String settings = '/settings';
  static const String podcastDetail = '/search/podcast';

  /// Relative path of the podcast detail route in each tab branch; also
  /// its page name, so screens below it can pop back to it.
  static const String podcastDetailChild = 'podcast/:id';
  static const String smartPlaylistEpisodes = 'smart-playlist/:playlistId';
  static const String episodeDetail = 'episode/:episodeGuid';
  static const String smartPlaylistGroupEpisodesPath = 'group/:groupId';
  static const String smartPlaylistDirectGroup =
      'smart-playlist/:playlistId/group/:groupId';
  static const String stationNew = '/library/station/new';
  static const String stationList = '/library/stations';

  /// A station's editor, opening podcast selection right away.
  static String stationPickPodcasts(int stationId) =>
      '/library/station/$stationId/edit?pick=podcasts';
  static const String settingsAppearance = '/settings/appearance';
  static const String settingsPlayback = '/settings/playback';
  static const String settingsDownloads = '/settings/downloads';
  static const String settingsFeedSync = '/settings/feed-sync';
  static const String settingsDeviceSync = '/settings/device-sync';
  static const String settingsDeviceSyncAdd = '/settings/device-sync/add';
  static const String settingsDeviceSyncJoin = '/settings/device-sync/join';
  static const String settingsStorage = '/settings/storage';
  static const String settingsStorageRestore = '/settings/storage/restore';
  static const String settingsAbout = '/settings/about';
  static const String settingsDeveloper = '/settings/developer';
  static const String settingsDesignGallery =
      '/settings/developer/design-gallery';
  static const String settingsHapticsCatalog =
      '/settings/developer/haptics-catalog';
  static const String settingsDownloadManagement =
      '/settings/downloads/management';
  static const String settingsGettingStarted = '/settings/getting-started';
  static const String migrationGuide = '/settings/getting-started/migration';
  static const String settingsPrivacy = '/settings/privacy';
  static const String settingsParentalControl = '/settings/parental-control';
  static const String parentalControlPinSetup =
      '/settings/parental-control/pin-setup';
  static const String parentalControlPinChange =
      '/settings/parental-control/pin-change';
  static const String consent = '/consent';
  static const String onboarding = '/onboarding';
  static const String syncIntro = '/sync-intro';
  static const String transcript = '/transcript';
  static const String deepLinkPodcast = '/p/:itunesId';
  static const String deepLinkEpisode = '/p/:itunesId/e/:encodedGuid';
  static const String notificationEpisode =
      '/notification/episode/:podcastId/:episodeId';
}

/// Root navigator key for the application.
///
/// Used by components outside the router tree (e.g.
/// [OpmlFileReceiver]) that need to push full-screen routes.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Navigator keys for each tab branch.
///
/// Each tab has its own navigator to maintain
/// independent navigation stacks.
final _searchNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'search');
final _libraryNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'library');
final _queueNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'queue');
final _settingsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'settings');

/// Paths blocked while Restricted Mode is on and the gate is locked.
///
/// Ordered from most-specific to least-specific so prefix checks work
/// correctly when the list is iterated.
const _kRestrictedPaths = <String>[
  AppRoutes.settingsDeveloper,
  AppRoutes.search,
];

/// Bridge that converts Riverpod parental-control state changes into
/// [ChangeNotifier] notifications so [GoRouter.refreshListenable] can
/// trigger redirect re-evaluation whenever the lock/restriction state changes.
class _ParentalControlRefreshNotifier extends ChangeNotifier {
  _ParentalControlRefreshNotifier(ProviderContainer container) {
    // Listen to gate state, the restricted-mode flag, and the raw settings
    // stream. The redirect callback reads the raw stream directly to avoid
    // failing closed during cold-launch load, so we must refresh when the
    // stream transitions from loading -> data even if isRestrictedModeOn
    // (which is overridden in tests) does not change.
    _sub1 = container.listen<Object?>(
      parentalControlGateProvider,
      (_, _) => notifyListeners(),
    );
    _sub2 = container.listen<bool>(
      isRestrictedModeOnProvider,
      (_, _) => notifyListeners(),
    );
    _sub3 = container.listen<AsyncValue<ParentalControlSettings>>(
      parentalControlSettingsStreamProvider,
      (_, _) => notifyListeners(),
    );
  }

  late final ProviderSubscription<Object?> _sub1;
  late final ProviderSubscription<bool> _sub2;
  late final ProviderSubscription<AsyncValue<ParentalControlSettings>> _sub3;

  @override
  void dispose() {
    _sub1.close();
    _sub2.close();
    _sub3.close();
    super.dispose();
  }
}

/// Creates the application router configuration.
///
/// This function returns a configured [GoRouter] instance
/// with all application routes defined. The router uses
/// [StatefulShellRoute.indexedStack] to provide tab-based
/// navigation with preserved state per tab.
///
/// Route structure:
/// - `/search` (default tab)
///   - `/search/podcast/:id`
/// - `/library`
/// - `/settings`
GoRouter createAppRouter({
  required SharedPreferences prefs,
  required ProviderContainer container,
  int lastTabIndex = 0,
  List<NavigatorObserver> observers = const [],
}) {
  final initialLocation = switch (lastTabIndex) {
    1 => AppRoutes.library,
    2 => AppRoutes.queue,
    _ => AppRoutes.search,
  };

  final refreshNotifier = _ParentalControlRefreshNotifier(container);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    observers: observers,
    refreshListenable: refreshNotifier,
    // File URIs from the share sheet (e.g. file:///...opml)
    // are handled by OpmlFileReceiverController via app_links,
    // not by the router. Redirect to home on unknown routes.
    onException: (_, _, router) => router.go(AppRoutes.search),
    redirect: (context, state) {
      final consented =
          prefs.getBool(SettingsKeys.privacyConsentAccepted) ?? false;
      final completed = prefs.getBool(_kOnboardingCompletedKey) ?? false;
      final atConsent = state.matchedLocation == AppRoutes.consent;
      final atOnboarding = state.matchedLocation == AppRoutes.onboarding;

      // Consent gate runs first: pre-consent users are blocked from
      // every other route, including onboarding.
      if (!consented && !atConsent) {
        return AppRoutes.consent;
      }
      if (consented && atConsent) {
        return completed ? AppRoutes.search : AppRoutes.onboarding;
      }
      if (consented && !completed && !atOnboarding) {
        return AppRoutes.onboarding;
      }
      if (consented && completed && atOnboarding) {
        return AppRoutes.search;
      }

      // Parental control gate: redirect restricted+locked paths to Library.
      // Consent/onboarding routes are already handled above and never
      // reach this check.
      //
      // Read the raw settings stream directly (not isRestrictedModeOnProvider)
      // so that the router fails *open* during the initial Isar stream load.
      // isRestrictedModeOnProvider intentionally fails-closed for gate
      // enforcement, but using it here would redirect every cold launch to
      // /library before the stream resolves.
      final settingsAsync = container.read(
        parentalControlSettingsStreamProvider,
      );
      final restricted = settingsAsync.maybeWhen(
        data: (v) => v.restrictedModeEnabled,
        orElse: () => false,
      );
      if (restricted) {
        final unlocked = container.read(isUnlockedProvider);
        if (!unlocked) {
          final location = state.matchedLocation;
          final isRestricted = _kRestrictedPaths.any(
            (p) => location == p || location.startsWith('$p/'),
          );
          if (isRestricted) return AppRoutes.library;
        }
      }

      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _searchNavigatorKey,
            routes: [
              materialRoute(
                path: AppRoutes.search,
                builder: (context, state) => const SearchScreen(),
                routes: [
                  materialRoute(
                    path: AppRoutes.podcastDetailChild,
                    builder: (context, state) =>
                        _buildPodcastDetailScreen(state),
                    routes: [
                      materialRoute(
                        path: AppRoutes.smartPlaylistEpisodes,
                        builder: (context, state) =>
                            _buildSmartPlaylistEpisodesScreen(state),
                        routes: [
                          materialRoute(
                            path: AppRoutes.smartPlaylistGroupEpisodesPath,
                            builder: (context, state) =>
                                _buildGroupEpisodesScreen(state),
                          ),
                        ],
                      ),
                      materialRoute(
                        path: AppRoutes.smartPlaylistDirectGroup,
                        builder: (context, state) =>
                            _buildGroupEpisodesScreen(state),
                      ),
                      materialRoute(
                        path: AppRoutes.episodeDetail,
                        builder: (context, state) =>
                            _buildEpisodeDetailScreen(state),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _libraryNavigatorKey,
            routes: [
              materialRoute(
                path: AppRoutes.library,
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  materialRoute(
                    path: AppRoutes.podcastDetailChild,
                    builder: (context, state) =>
                        _buildPodcastDetailScreen(state),
                    routes: [
                      materialRoute(
                        path: AppRoutes.smartPlaylistEpisodes,
                        builder: (context, state) =>
                            _buildSmartPlaylistEpisodesScreen(state),
                        routes: [
                          materialRoute(
                            path: AppRoutes.smartPlaylistGroupEpisodesPath,
                            builder: (context, state) =>
                                _buildGroupEpisodesScreen(state),
                          ),
                        ],
                      ),
                      materialRoute(
                        path: AppRoutes.smartPlaylistDirectGroup,
                        builder: (context, state) =>
                            _buildGroupEpisodesScreen(state),
                      ),
                      materialRoute(
                        path: AppRoutes.episodeDetail,
                        builder: (context, state) =>
                            _buildEpisodeDetailScreen(state),
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'stations',
                    builder: (context, state) => const StationListScreen(),
                  ),
                  materialRoute(
                    path: 'station/new',
                    builder: (context, state) => const StationEditScreen(),
                  ),
                  materialRoute(
                    path: 'station/:stationId',
                    builder: (context, state) =>
                        _buildStationDetailScreen(state),
                    routes: [
                      materialRoute(
                        path: 'edit',
                        builder: (context, state) =>
                            _buildStationEditScreen(state),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _queueNavigatorKey,
            routes: [
              materialRoute(
                path: AppRoutes.queue,
                builder: (context, state) => const QueueScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _settingsNavigatorKey,
            routes: [
              materialRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  materialRoute(
                    path: 'appearance',
                    builder: (context, state) =>
                        const AppearanceSettingsScreen(),
                  ),
                  materialRoute(
                    path: 'playback',
                    builder: (context, state) => const PlaybackSettingsScreen(),
                  ),
                  materialRoute(
                    path: 'downloads',
                    builder: (context, state) =>
                        const DownloadsSettingsScreen(),
                    routes: [
                      materialRoute(
                        path: 'management',
                        builder: (context, state) =>
                            const DownloadManagementScreen(),
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'feed-sync',
                    builder: (context, state) => const FeedSyncSettingsScreen(),
                  ),
                  materialRoute(
                    path: 'device-sync',
                    builder: (context, state) => const SyncSettingsScreen(),
                    routes: [
                      materialRoute(
                        path: 'add',
                        builder: (context, state) =>
                            const SyncAddDeviceScreen(),
                      ),
                      materialRoute(
                        path: 'join',
                        builder: (context, state) => const SyncJoinScreen(),
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'storage',
                    builder: (context, state) => const StorageSettingsScreen(),
                    routes: [
                      materialRoute(
                        path: 'restore',
                        // The file is validated in memory and passed along;
                        // a link without it has nothing to confirm.
                        builder: (context, state) => switch (state.extra) {
                          final SnapshotFile file => BackupRestoreConfirmScreen(
                            file: file,
                          ),
                          _ => const StorageSettingsScreen(),
                        },
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'about',
                    builder: (context, state) => const AboutScreen(),
                  ),
                  materialRoute(
                    path: 'privacy',
                    builder: (context, state) => const PrivacySettingsScreen(),
                  ),
                  materialRoute(
                    path: 'developer',
                    builder: (context, state) =>
                        const DeveloperSettingsScreen(),
                    routes: [
                      materialRoute(
                        path: 'design-gallery',
                        builder: (context, state) =>
                            const DesignGalleryScreen(),
                      ),
                      materialRoute(
                        path: 'haptics-catalog',
                        builder: (context, state) =>
                            const HapticsCatalogScreen(),
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'getting-started',
                    builder: (context, state) =>
                        const GettingStartedHubScreen(),
                    routes: [
                      materialRoute(
                        path: 'migration',
                        builder: (context, state) =>
                            const MigrationGuideScreen(),
                      ),
                    ],
                  ),
                  materialRoute(
                    path: 'parental-control',
                    builder: (context, state) =>
                        const ParentalControlSettingsScreen(),
                    routes: [
                      materialRoute(
                        path: 'pin-setup',
                        builder: (context, state) => const PinSetupScreen(),
                      ),
                      materialRoute(
                        path: 'pin-change',
                        builder: (context, state) => const PinChangeScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.consent,
        builder: (context, state) => const ConsentScreen(),
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingCarouselScreen(),
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.syncIntro,
        builder: (context, state) => const SyncIntroScreen(),
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.transcript,
        builder: (context, state) => _buildTranscriptScreen(state),
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.deepLinkPodcast,
        builder: (context, state) {
          return DeepLinkScreen(uri: state.uri);
        },
        routes: [
          materialRoute(
            path: 'e/:encodedGuid',
            builder: (context, state) {
              return DeepLinkScreen(uri: state.uri);
            },
          ),
        ],
      ),
      materialRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.notificationEpisode,
        builder: (context, state) => _NotificationEpisodeScreen(
          podcastId: int.tryParse(state.pathParameters['podcastId'] ?? '') ?? 0,
          episodeId: int.tryParse(state.pathParameters['episodeId'] ?? '') ?? 0,
        ),
      ),
    ],
  );
}

/// Builds the podcast detail screen from route state.
///
/// When [extra] contains a [Podcast], uses it directly. Otherwise falls back
/// to an iTunes ID lookup from the `:id` path parameter (supports
/// notification taps and deep links where extra is unavailable).
Widget _buildPodcastDetailScreen(GoRouterState state) {
  final extra = state.extra;
  final podcast = extra is Podcast
      ? extra
      : extra is Map<String, dynamic>
      ? extra['podcast'] as Podcast?
      : null;
  final extraMap = extra is Map<String, dynamic> ? extra : null;
  final source =
      extraMap?['subscribeSource'] as SubscribeSource? ??
      _resolveSubscribeSource(state);
  if (podcast != null) {
    return PodcastDetailScreen(podcast: podcast, subscribeSource: source);
  }

  // Fallback: resolve from iTunes ID in path parameter.
  final itunesId = state.pathParameters['id'] ?? '';
  if (itunesId.isEmpty) {
    return const _PodcastNotFoundScreen();
  }
  return _PodcastDetailFromSubscription(
    itunesId: itunesId,
    subscribeSource: source,
  );
}

/// Infers the [SubscribeSource] for a podcast-detail navigation based on
/// the matched location prefix. Used so the subscribe-button on the
/// detail screen can tag analytics emits with the correct entry surface
/// without each caller threading the source explicitly. Deeplinked
/// navigations should pass `subscribeSource` via the route `extra` map
/// because the deeplink target redirects through the search tab and
/// loses its original path prefix.
SubscribeSource _resolveSubscribeSource(GoRouterState state) {
  final location = state.matchedLocation;
  if (location.startsWith('/search/')) return SubscribeSource.search;
  return SubscribeSource.discovery;
}

/// Builds the smart playlist episodes screen from
/// route state.
///
/// Returns [_SmartPlaylistNotFoundScreen] if playlist
/// data is not available.
Widget _buildSmartPlaylistEpisodesScreen(GoRouterState state) {
  final extra = state.extra as Map<String, dynamic>?;
  if (extra == null) {
    return const _SmartPlaylistNotFoundScreen();
  }

  final playlist = extra['smartPlaylist'] as SmartPlaylist?;
  if (playlist == null) {
    return const _SmartPlaylistNotFoundScreen();
  }

  final podcastTitle = extra['podcastTitle'] as String? ?? '';
  final podcastArtworkUrl = extra['podcastArtworkUrl'] as String?;
  final feedImageUrl = extra['feedImageUrl'] as String?;
  final lastRefreshedAt = extra['lastRefreshedAt'] as DateTime?;

  final podcast = extra['podcast'] as Podcast?;
  if (podcast == null) {
    return const _SmartPlaylistNotFoundScreen();
  }

  return SmartPlaylistEpisodesScreen(
    podcast: podcast,
    smartPlaylist: playlist,
    podcastTitle: podcastTitle,
    podcastArtworkUrl: podcastArtworkUrl,
    feedImageUrl: feedImageUrl,
    lastRefreshedAt: lastRefreshedAt,
  );
}

/// Builds the episode detail screen from route state.
///
/// Returns [_EpisodeNotFoundScreen] if episode data
/// is not available.
Widget _buildEpisodeDetailScreen(GoRouterState state) {
  final extra = state.extra as Map<String, dynamic>?;
  if (extra == null) {
    return const _EpisodeNotFoundScreen();
  }

  final episode = extra['episode'] as PodcastItem?;
  if (episode == null) {
    return const _EpisodeNotFoundScreen();
  }

  final podcastTitle = extra['podcastTitle'] as String? ?? '';
  final artworkUrl = extra['artworkUrl'] as String?;
  final progress = extra['progress'] as EpisodeWithProgress?;
  final itunesId = extra['itunesId'] as String?;
  final startAt = extra['startAt'] as Duration?;

  return EpisodeDetailScreen(
    episode: episode,
    podcastTitle: podcastTitle,
    artworkUrl: artworkUrl,
    progress: progress,
    itunesId: itunesId,
    startAt: startAt,
  );
}

/// Builds the group episodes screen from route state.
Widget _buildGroupEpisodesScreen(GoRouterState state) {
  final extra = state.extra as Map<String, dynamic>?;
  if (extra == null) {
    return const _SmartPlaylistNotFoundScreen();
  }

  final group = extra['group'] as SmartPlaylistGroup?;
  final parentPlaylist = extra['smartPlaylist'] as SmartPlaylist?;
  if (group == null || parentPlaylist == null) {
    return const _SmartPlaylistNotFoundScreen();
  }

  return SmartPlaylistGroupEpisodesScreen(
    group: group,
    parentPlaylist: parentPlaylist,
    podcastTitle: extra['podcastTitle'] as String? ?? '',
    podcastArtworkUrl: extra['podcastArtworkUrl'] as String?,
    feedImageUrl: extra['feedImageUrl'] as String?,
    lastRefreshedAt: extra['lastRefreshedAt'] as DateTime?,
    filteredEpisodeIds: extra['filteredEpisodeIds'] as List<int>?,
    itunesId: extra['itunesId'] as String?,
    feedUrl: extra['feedUrl'] as String?,
  );
}

/// Builds the transcript screen from route state.
Widget _buildTranscriptScreen(GoRouterState state) {
  final extra = state.extra as Map<String, dynamic>?;
  if (extra == null) {
    return const _PodcastNotFoundScreen();
  }

  final transcriptId = extra['transcriptId'] as int?;
  final episodeId = extra['episodeId'] as int?;
  final episodeTitle = extra['episodeTitle'] as String? ?? '';

  if (transcriptId == null || episodeId == null) {
    return const _PodcastNotFoundScreen();
  }

  return TranscriptScreen(
    transcriptId: transcriptId,
    episodeId: episodeId,
    episodeTitle: episodeTitle,
  );
}

/// Builds the station detail screen from route state.
Widget _buildStationDetailScreen(GoRouterState state) {
  final stationId = int.tryParse(state.pathParameters['stationId'] ?? '');
  if (stationId == null) {
    return const _StationNotFoundScreen();
  }
  return StationDetailScreen(stationId: stationId);
}

/// Builds the station edit screen from route state.
Widget _buildStationEditScreen(GoRouterState state) {
  final stationId = int.tryParse(state.pathParameters['stationId'] ?? '');
  if (stationId == null) {
    return const _StationNotFoundScreen();
  }
  return StationEditScreen(
    stationId: stationId,
    openPodcastPicker: state.uri.queryParameters['pick'] == 'podcasts',
  );
}

/// Fallback screen shown when station data is not available.
class _StationNotFoundScreen extends StatelessWidget {
  const _StationNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.stationNotFoundTitle)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              l10n.stationNotFoundMessage,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(l10n.commonGoBack),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fallback screen shown when podcast data is not available.
class _PodcastNotFoundScreen extends StatelessWidget {
  const _PodcastNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Podcast Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              'Podcast data not available',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(AppLocalizations.of(context).commonGoBack),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fallback screen shown when smart playlist data
/// is not available.
class _SmartPlaylistNotFoundScreen extends StatelessWidget {
  const _SmartPlaylistNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Playlist Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.folder_off_outlined, size: 64),
            const SizedBox(height: 16),
            Text(
              'Playlist data not available',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(AppLocalizations.of(context).commonGoBack),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fallback screen shown when episode data is not
/// available.
class _EpisodeNotFoundScreen extends StatelessWidget {
  const _EpisodeNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Episode Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              'Episode data not available',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(AppLocalizations.of(context).commonGoBack),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resolves a podcast detail screen from an iTunes ID via DB lookup.
///
/// Used when navigating without [extra] data (notification taps, deep links).
class _PodcastDetailFromSubscription extends ConsumerWidget {
  const _PodcastDetailFromSubscription({
    required this.itunesId,
    this.subscribeSource = SubscribeSource.discovery,
  });

  final String itunesId;
  final SubscribeSource subscribeSource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSub = ref.watch(subscriptionByItunesIdProvider(itunesId));

    return asyncSub.when(
      data: (subscription) {
        if (subscription == null) return const _PodcastNotFoundScreen();
        return PodcastDetailScreen(
          podcast: subscription.toPodcast(),
          subscribeSource: subscribeSource,
        );
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const _PodcastNotFoundScreen(),
    );
  }
}

/// Resolves notification tap to the episode detail screen.
///
/// Looks up [Episode] and [Subscription] from Isar by ID, converts
/// to [PodcastItem], and renders [EpisodeDetailScreen]. Falls back
/// to library if either lookup fails.
class _NotificationEpisodeScreen extends ConsumerStatefulWidget {
  const _NotificationEpisodeScreen({
    required this.podcastId,
    required this.episodeId,
  });

  final int podcastId;
  final int episodeId;

  @override
  ConsumerState<_NotificationEpisodeScreen> createState() =>
      _NotificationEpisodeScreenState();
}

class _NotificationEpisodeScreenState
    extends ConsumerState<_NotificationEpisodeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
  }

  Future<void> _resolve() async {
    final episodeRepo = ref.read(episodeRepositoryProvider);
    final subscriptionRepo = ref.read(subscriptionRepositoryProvider);

    final episode = await episodeRepo.getById(widget.episodeId);
    if (episode == null || episode.podcastId != widget.podcastId || !mounted) {
      unawaited(
        Sentry.captureMessage(
          'notif-resolve: episode lookup failed — falling back to library',
          level: SentryLevel.warning,
          withScope: (scope) {
            scope.setContexts('notification_resolve', {
              'expectedPodcastId': widget.podcastId,
              'expectedEpisodeId': widget.episodeId,
              'episodeFound': episode != null,
              'actualPodcastId': episode?.podcastId,
              'mounted': mounted,
            });
          },
        ),
      );
      if (mounted) context.go(AppRoutes.library);
      return;
    }

    final subscription = await subscriptionRepo.getById(widget.podcastId);
    if (subscription == null || !mounted) {
      unawaited(
        Sentry.captureMessage(
          'notif-resolve: subscription lookup failed — '
          'falling back to library',
          level: SentryLevel.warning,
          withScope: (scope) {
            scope.setContexts('notification_resolve', {
              'expectedPodcastId': widget.podcastId,
              'subscriptionFound': subscription != null,
              'mounted': mounted,
            });
          },
        ),
      );
      if (mounted) context.go(AppRoutes.library);
      return;
    }

    if (!mounted) return;

    // Capture all navigation data before router.go() disposes this widget.
    final router = GoRouter.of(context);
    final episodePath =
        '${AppRoutes.library}/podcast/${subscription.itunesId}/${AppRoutes.episodeDetail}'
            .replaceAll(':episodeGuid', Uri.encodeComponent(episode.guid));
    final episodeExtra = <String, dynamic>{
      'episode': episode.toPodcastItem(feedUrl: subscription.feedUrl),
      'podcastTitle': subscription.title,
      'artworkUrl': subscription.artworkUrl,
      'itunesId': subscription.itunesId,
    };

    // Single atomic navigation via go(). GoRouter builds the full route
    // stack (library -> podcast detail -> episode detail) in one pass.
    // The intermediate podcast detail screen resolves via the :id path
    // parameter when extra is null (see _buildPodcastDetailScreen).
    try {
      router.go(episodePath, extra: episodeExtra);
    } on Object catch (e, stack) {
      unawaited(
        Sentry.captureException(
          e,
          stackTrace: stack,
          withScope: (scope) {
            scope.setContexts('notification_resolve', {
              'episodePath': episodePath,
            });
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
