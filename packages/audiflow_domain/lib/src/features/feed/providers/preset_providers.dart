import 'package:logger/logger.dart';
import 'package:meta/meta.dart' show visibleForTesting;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../common/providers/database_provider.dart';
import '../../../common/providers/http_client_provider.dart';
import '../../../common/providers/logger_provider.dart';
import '../../../common/providers/platform_providers.dart';
import '../../../features/subscription/repositories/subscription_repository_impl.dart';
import '../../player/models/episode_length.dart';
import '../../player/models/episode_with_progress.dart';
import '../../player/models/playback_history.dart';
import '../../player/repositories/playback_history_repository_impl.dart';
import '../datasources/local/preset_cache_datasource.dart';
import '../datasources/local/smart_playlist_local_datasource.dart';
import '../datasources/remote/preset_remote_datasource.dart';
import '../models/episode.dart';
import '../models/episode_sort_rule.dart';
import '../models/preset_config.dart';
import '../models/preset_summary.dart';
import '../models/smart_playlist.dart';
import '../models/smart_playlist_groups.dart';
import '../models/smart_playlist_sort.dart';
import '../models/smart_playlists.dart';
import '../repositories/episode_repository.dart';
import '../repositories/episode_repository_impl.dart';
import '../repositories/preset_config_repository.dart';
import '../repositories/preset_config_repository_impl.dart';
import '../resolvers/season_number_resolver.dart';
import '../resolvers/title_classifier_resolver.dart';
import '../resolvers/title_discovery_resolver.dart';
import '../resolvers/year_resolver.dart';
import '../services/episode_fingerprint.dart';
import '../services/episode_re_extraction_service.dart';
import '../services/smart_playlist_resolver_service.dart';

part 'preset_providers.g.dart';

/// Combined heuristic version derived from all auto-detect
/// resolvers. Changing any resolver's [heuristicVersion]
/// automatically invalidates cached groupings.
/// See docs/architecture/smart-playlist-cache.md.
int get autoDetectHeuristicVersion => _autoDetectHeuristicVersion;

final int _autoDetectHeuristicVersion = () {
  final resolvers = [
    SeasonNumberResolver(),
    TitleClassifierResolver(),
    TitleDiscoveryResolver(),
    YearResolver(),
  ];
  var sum = 0;
  for (final r in resolvers) {
    sum += r.heuristicVersion;
  }
  return sum;
}();

/// Provides the pattern summaries loaded from remote
/// root meta.json.
///
/// Initially empty; populated on startup after fetching
/// root meta.
@Riverpod(keepAlive: true)
class PresetSummaries extends _$PresetSummaries {
  @override
  List<PresetSummary> build() => [];

  /// Replaces the current summaries.
  void setSummaries(List<PresetSummary> summaries) {
    state = summaries;
  }
}

/// Holds the schema version from the most recent root meta.
///
/// Set alongside [PresetSummaries] on startup and
/// pull-to-refresh. Used to construct GitHub branch URLs
/// (e.g. `dev/v5`).
@Riverpod(keepAlive: true)
class PresetSchemaVersion extends _$PresetSchemaVersion {
  @override
  int build() => 0;

  /// Updates the schema version.
  void setSchemaVersion(int version) {
    state = version;
  }
}

/// Provides the preset config repository.
///
/// Uses Dio for HTTP and path_provider for cache directory.
@Riverpod(keepAlive: true)
PresetConfigRepository presetConfigRepository(Ref ref) {
  final dio = ref.watch(dioProvider);
  final baseUrl = ref.watch(presetConfigBaseUrlProvider);
  final cacheDir = ref.watch(cacheDirProvider);

  final remote = PresetRemoteDatasource(
    baseUrl: baseUrl,
    httpGet: (Uri url) async {
      final response = await dio.getUri<String>(url);
      return response.data!;
    },
  );
  final cache = PresetCacheDatasource(cacheDir: cacheDir);

  final repo = PresetConfigRepositoryImpl(
    remote: remote,
    cache: cache,
    logger: ref.watch(namedLoggerProvider('PresetConfigRepository')),
  );

  // Seed with current summaries so findMatchingPreset works.
  final summaries = ref.watch(presetSummariesProvider);
  repo.setPresetSummaries(summaries);

  return repo;
}

/// Provides the smart playlist local datasource for database
/// operations.
@Riverpod(keepAlive: true)
SmartPlaylistLocalDatasource smartPlaylistLocalDatasource(Ref ref) {
  final isar = ref.watch(isarProvider);
  return SmartPlaylistLocalDatasource(isar);
}

/// Provides the smart playlist resolver service with built-in
/// resolvers.
///
/// Patterns are loaded lazily via repository. The resolver
/// operates in auto-detect mode (empty patterns list).
@Riverpod(keepAlive: true)
SmartPlaylistResolverService smartPlaylistResolverService(Ref ref) {
  final logger = ref.watch(namedLoggerProvider('SmartPlaylistResolverService'));
  return SmartPlaylistResolverService(
    resolvers: [
      SeasonNumberResolver(logger: logger),
      TitleClassifierResolver(),
      TitleDiscoveryResolver(),
      YearResolver(),
    ],
    presets: [],
    logger: logger,
  );
}

/// Finds and loads the smart playlist config for a feed URL.
///
/// Returns null if no pattern matches. Lazily fetches the
/// full config from remote/cache when a match is found.
@riverpod
Future<PresetConfig?> presetByFeedUrl(Ref ref, String feedUrl) async {
  final repo = ref.watch(presetConfigRepositoryProvider);
  final summary = repo.findMatchingPreset(null, feedUrl);
  if (summary == null) return null;
  return repo.getConfig(summary);
}

/// Resolves smart playlists for a podcast by its ID.
///
/// First checks the database for cached smart playlists. Only
/// resolves from episodes if no cached playlists exist. Returns
/// null if no resolver can group episodes.
@riverpod
Future<SmartPlaylistGrouping?> podcastSmartPlaylists(
  Ref ref,
  int podcastId,
) async {
  final subscriptionRepo = ref.watch(subscriptionRepositoryProvider);
  final deps = _SmartPlaylistDeps.watch(ref);
  final _SmartPlaylistDeps(
    :logger,
    :episodeRepo,
    :playlistDatasource,
    :configRepo,
  ) = deps;

  final subscription = await subscriptionRepo.getById(podcastId);
  if (subscription == null) {
    logger.d('No subscription found for podcastId=$podcastId');
    return null;
  }

  // Log matched pattern for this podcast
  final matchedSummary = configRepo.findMatchingPreset(
    null,
    subscription.feedUrl,
  );
  if (matchedSummary != null) {
    logger.d(
      'Matched preset: '
      '"${matchedSummary.displayName}" '
      'dataVersion=${matchedSummary.dataVersion}',
    );
  }

  // Check for cached smart playlists first
  final cachedPlaylists = await playlistDatasource.getByPodcastId(podcastId);
  if (cachedPlaylists.isNotEmpty) {
    // Auto-detect caches carry a heuristicVersion. When null
    // (pre-existing) or behind the current version, the cache
    // is stale and must be re-resolved.
    final isAutoDetect = matchedSummary == null;
    final cacheStale =
        isAutoDetect &&
        cachedPlaylists.first.heuristicVersion != autoDetectHeuristicVersion;

    if (cacheStale) {
      if (!deps.isMounted) return null;
      await playlistDatasource.deleteByPodcastId(podcastId);
      logger.d(
        'Purged stale auto-detect cache for podcastId=$podcastId '
        '(cached=${cachedPlaylists.first.heuristicVersion}, '
        'current=$autoDetectHeuristicVersion)',
      );
    } else {
      logger.d(
        'Using ${cachedPlaylists.length} cached smart '
        'playlists for podcastId=$podcastId',
      );
      return _buildGroupingFromCache(
        deps,
        podcastId,
        cachedPlaylists,
        subscription.feedUrl,
      );
    }
  }

  // No usable cache - resolve from episodes
  return _resolveAndPersistSmartPlaylists(
    deps,
    podcastId,
    subscription.feedUrl,
  );
}

/// Providers the [podcastSmartPlaylists] build depends on.
///
/// Watched once, before the build's first await: the provider can be
/// disposed (screen left) or rebuilt during any later await, and a
/// stale Ref throws [UnmountedRefException] on every use.
final class _SmartPlaylistDeps {
  _SmartPlaylistDeps.watch(this._ref)
    : logger = _ref.watch(namedLoggerProvider('PodcastSmartPlaylists')),
      reResolveLogger = _ref.watch(
        namedLoggerProvider('ReResolveSmartPlaylists'),
      ),
      episodeRepo = _ref.watch(episodeRepositoryProvider),
      playlistDatasource = _ref.watch(smartPlaylistLocalDatasourceProvider),
      configRepo = _ref.watch(presetConfigRepositoryProvider);

  final Ref _ref;

  /// False once the build is abandoned. Checked before each cache
  /// write so an abandoned build cannot interleave its deletes and
  /// upserts with the build that replaced it.
  bool get isMounted => _ref.mounted;

  final Logger logger;
  final Logger reResolveLogger;
  final EpisodeRepository episodeRepo;
  final SmartPlaylistLocalDatasource playlistDatasource;
  final PresetConfigRepository configRepo;
}

/// Builds SmartPlaylistGrouping from cached SmartPlaylistEntity
/// records and their persisted groups.
///
/// Reconstructs the full grouping from database entities.
/// Re-resolves when the config version has changed (upstream
/// config update) or the podcast's episodes no longer match the
/// cached episode fingerprint (feed sync added, removed, or edited
/// episodes).
Future<SmartPlaylistGrouping?> _buildGroupingFromCache(
  _SmartPlaylistDeps deps,
  int podcastId,
  List<SmartPlaylistEntity> cachedPlaylists,
  String feedUrl,
) async {
  final _SmartPlaylistDeps(
    :logger,
    :episodeRepo,
    :playlistDatasource,
    :configRepo,
  ) = deps;

  // Check if config version has changed
  final summary = configRepo.findMatchingPreset(null, feedUrl);
  if (summary != null) {
    final cachedVersion = cachedPlaylists.first.configVersion;
    if (cachedVersion == null || cachedVersion != summary.dataVersion) {
      return _migrateToNewConfigVersion(deps, podcastId, feedUrl, summary);
    }
  }

  final episodes = await episodeRepo.getByPodcastId(podcastId);
  if (episodes.isEmpty) return null;

  // Persisted groups only list the episodes known at resolve time.
  // Without this check, episodes added by a later feed sync would
  // fall into ungrouped until the next config bump.
  final cachedFingerprint = cachedPlaylists.first.episodeFingerprint;
  final episodesChanged =
      cachedFingerprint != computeEpisodeFingerprint(episodes);
  if (episodesChanged) {
    final preset = summary == null
        ? null
        : await _tryLoadPreset(
            configRepo,
            summary,
            podcastId,
            logger,
            onFailure: 'keeping cached grouping until it loads',
          );
    // Without the preset, the stale preset grouping beats replacing it
    // with an auto-detect fallback; the next read retries. The loaded
    // config is handed over with its summary so neither a second load
    // nor a summary refresh can diverge after the rows are gone.
    if (summary == null || preset != null) {
      logger.d(
        'Episodes changed since smart playlists were cached for '
        'podcastId=$podcastId; re-resolving',
      );
      if (!deps.isMounted) return null;
      await playlistDatasource.deleteByPodcastId(podcastId);
      await playlistDatasource.deleteGroupsByPodcastId(podcastId);
      return _resolveAndPersistSmartPlaylists(
        deps,
        podcastId,
        feedUrl,
        preloaded: preset == null ? null : (summary: summary!, config: preset),
      );
    }
  }

  final resolverType = cachedPlaylists.first.resolverType;
  final ungroupedIds = <int>[];
  final allGroupedEpisodeIds = <int>{};

  // Reconstruct playlists from cached entities + persisted groups
  final playlists = <SmartPlaylist>[];
  for (final entity in cachedPlaylists) {
    // Use stored playlistId; fall back for legacy records.
    // Derive prefix from resolverType so year-resolved playlists
    // get 'year_N' instead of 'season_N'.
    final playlistId = entity.playlistId.isNotEmpty
        ? entity.playlistId
        : '${resolverType == 'year' ? 'year' : 'season'}_${entity.playlistNumber}';

    // Load persisted groups for this playlist
    final groupEntities = await playlistDatasource.getGroupsByPlaylist(
      podcastId,
      playlistId,
    );

    List<SmartPlaylistGroup>? groups;
    List<int> episodeIds;

    if (groupEntities.isNotEmpty) {
      // Reconstruct groups from persisted entities
      groups = groupEntities.map((g) {
        final gEpisodeIds = g.episodeIds.isEmpty
            ? <int>[]
            : g.episodeIds.split(',').map(int.parse).toList();
        allGroupedEpisodeIds.addAll(gEpisodeIds);
        return SmartPlaylistGroup(
          id: g.groupId,
          displayName: g.displayName,
          sortKey: g.sortKey,
          episodeIds: gEpisodeIds,
          thumbnailUrl: g.thumbnailUrl,
          yearOverride: g.yearOverride != null
              ? YearBinding.fromString(g.yearOverride)
              : null,
          showDateRange: g.showDateRange,
          showYearHeaders: g.showYearHeaders,
          prependSeasonNumber: g.prependSeasonNumber,
          episodeSort: g.episodeSortField != null
              ? EpisodeSortRule(
                  field: EpisodeSortField.values.byName(g.episodeSortField!),
                  order: SortOrder.values.byName(
                    g.episodeSortOrder ?? 'ascending',
                  ),
                )
              : null,
          earliestDate: g.earliestDate,
          latestDate: g.latestDate,
          totalDurationMs: g.totalDurationMs,
        );
      }).toList();
      episodeIds = groups.expand((g) => g.episodeIds).toList();
    } else if (resolverType == 'year') {
      // Year-resolved: match by publishedAt year
      episodeIds = episodes
          .where((e) => e.publishedAt?.year == entity.playlistNumber)
          .map((e) => e.id)
          .toList();
      allGroupedEpisodeIds.addAll(episodeIds);
    } else {
      // Fallback: season-number-based grouping
      episodeIds = episodes
          .where((e) => e.seasonNumber == entity.playlistNumber)
          .map((e) => e.id)
          .toList();
      allGroupedEpisodeIds.addAll(episodeIds);
    }

    // Infer structure from persisted groups: if groups exist in
    // the database the playlist was originally resolved as
    // non-separate (combined), regardless of what the entity field
    // says. This handles stale records created before the field was
    // added.
    // Accept both 'separate' (v5) and legacy 'split' (v4/v3)
    // so cached data written before the rename still works.
    final isSeparate = groups == null || groups.isEmpty
        ? entity.playlistStructure == 'separate' ||
              entity.playlistStructure == 'split'
        : false;

    playlists.add(
      SmartPlaylist(
        id: playlistId,
        displayName: entity.displayName,
        sortKey: entity.sortKey,
        episodeIds: episodeIds,
        thumbnailUrl: entity.thumbnailUrl,
        isSeparate: isSeparate,
        yearBinding: YearBinding.fromString(entity.yearHeaderMode),
        showDateRange: entity.showDateRange,
        showYearHeaders: entity.showYearHeaders,
        userSortable: entity.userSortable,
        prependSeasonNumber: entity.prependSeasonNumber,
        groupSort: entity.groupSortField != null
            ? SmartPlaylistSortRule(
                field: SmartPlaylistSortField.values.byName(
                  entity.groupSortField!,
                ),
                order: SortOrder.values.byName(
                  entity.groupSortOrder ?? 'ascending',
                ),
              )
            : null,
        episodeSort: entity.episodeSortField != null
            ? EpisodeSortRule(
                field: EpisodeSortField.values.byName(entity.episodeSortField!),
                order: SortOrder.values.byName(
                  entity.episodeSortOrder ?? 'ascending',
                ),
              )
            : null,
        groups: groups,
      ),
    );
  }

  // Ungrouped = episodes not in any playlist
  for (final episode in episodes) {
    if (!allGroupedEpisodeIds.contains(episode.id)) {
      ungroupedIds.add(episode.id);
    }
  }

  return SmartPlaylistGrouping(
    playlists: playlists,
    ungroupedEpisodeIds: ungroupedIds,
    resolverType: resolverType,
  );
}

/// Loads the matched preset config, or returns null when it cannot
/// load right now; [onFailure] describes the fallback for the log.
Future<PresetConfig?> _tryLoadPreset(
  PresetConfigRepository configRepo,
  PresetSummary summary,
  int podcastId,
  Logger logger, {
  required String onFailure,
}) async {
  try {
    return await configRepo.getConfig(summary);
  } on Object catch (error, stackTrace) {
    logger.w(
      'Failed to load config v${summary.dataVersion} for '
      'podcastId=$podcastId; $onFailure',
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

/// Handles an upstream config update (dataVersion bump).
///
/// Numbering is extracted only at ingest, so episodes stored under
/// the old config keep stale season/episode numbers. Re-extract all
/// episodes under the new config first, then drop the stale cache
/// and re-resolve so the persisted grouping advances to the new
/// configVersion.
Future<SmartPlaylistGrouping?> _migrateToNewConfigVersion(
  _SmartPlaylistDeps deps,
  int podcastId,
  String feedUrl,
  PresetSummary summary,
) async {
  final _SmartPlaylistDeps(
    :logger,
    :episodeRepo,
    :playlistDatasource,
    :configRepo,
  ) = deps;
  PresetConfig config;
  try {
    config = await configRepo.getConfig(summary);
  } on Object catch (error, stackTrace) {
    logger.w(
      'Failed to load config v${summary.dataVersion} for '
      'podcastId=$podcastId; keeping stale cache and retrying '
      'migration on next read',
      error: error,
      stackTrace: stackTrace,
    );
    // Without the new config episodes cannot be re-extracted. Keep
    // the stale cache and serve a transient re-resolve; the next
    // read retries the migration.
    return _reResolveFromEpisodes(deps, podcastId, feedUrl);
  }

  final episodes = await episodeRepo.getByPodcastId(podcastId);
  final changed = EpisodeReExtractionService().reExtract(episodes, config);
  if (!deps.isMounted) return null;
  if (changed.isNotEmpty) {
    await episodeRepo.upsertEpisodes(changed);
  }
  logger.d(
    'Config version changed to ${summary.dataVersion} for '
    'podcastId=$podcastId: re-extracted ${changed.length}/'
    '${episodes.length} episodes',
  );

  if (!deps.isMounted) return null;
  await playlistDatasource.deleteByPodcastId(podcastId);
  await playlistDatasource.deleteGroupsByPodcastId(podcastId);

  return _resolveAndPersistSmartPlaylists(deps, podcastId, feedUrl);
}

/// Resolves smart playlists from episodes and persists to
/// database.
Future<SmartPlaylistGrouping?> _resolveAndPersistSmartPlaylists(
  _SmartPlaylistDeps deps,
  int podcastId,
  String feedUrl, {
  String? podcastImageUrl,
  ({PresetSummary summary, PresetConfig config})? preloaded,
}) async {
  final _SmartPlaylistDeps(
    :logger,
    :episodeRepo,
    :playlistDatasource,
    configRepo: repo,
  ) = deps;

  final summary = preloaded?.summary ?? repo.findMatchingPreset(null, feedUrl);
  var config = preloaded?.config;
  if (summary != null) {
    logger.d(
      'Matched preset: '
      '"${summary.displayName}" dataVersion=${summary.dataVersion}',
    );
    config ??= await _tryLoadPreset(
      repo,
      summary,
      podcastId,
      logger,
      onFailure: 'serving unpersisted grouping',
    );
    // Persisting a preset-less fallback would stamp it with the
    // preset's version and fingerprint, so later reads would accept
    // it and never retry the preset. Serve it transiently instead.
    if (config == null) {
      return _reResolveFromEpisodes(
        deps,
        podcastId,
        feedUrl,
        podcastImageUrl: podcastImageUrl,
      );
    }
  }

  final resolverService = SmartPlaylistResolverService(
    resolvers: [
      SeasonNumberResolver(logger: logger),
      TitleClassifierResolver(),
      TitleDiscoveryResolver(),
      YearResolver(),
    ],
    presets: config != null ? [config] : [],
    logger: logger,
  );

  final episodes = await episodeRepo.getByPodcastId(podcastId);
  if (episodes.isEmpty) {
    logger.d('No episodes found for podcastId=$podcastId');
    return null;
  }

  // Debug: count episodes with season numbers
  final withSeason = episodes.where((e) => e.seasonNumber != null).length;
  logger.d(
    'Resolving smart playlists: podcastId=$podcastId, '
    'feedUrl=$feedUrl, '
    'episodes=${episodes.length}, '
    'withSeasonNumber=$withSeason',
  );

  final result = resolverService.resolveSmartPlaylists(
    podcastGuid: null,
    feedUrl: feedUrl,
    episodes: episodes,
  );

  logger.d(
    'Smart playlist resolution result: '
    '${result?.playlists.length ?? 0} playlists, '
    '${result?.ungroupedEpisodeIds.length ?? 0} ungrouped',
  );

  if (result == null) return null;

  // Find the latest episode thumbnail for each smart playlist
  final enrichedPlaylists = <SmartPlaylist>[];
  final entities = <SmartPlaylistEntity>[];
  final podcastImage = podcastImageUrl ?? findPodcastImageUrl(episodes);

  final configVersion = summary?.dataVersion;
  final heuristicVer = summary == null ? autoDetectHeuristicVersion : null;
  final episodeFingerprint = computeEpisodeFingerprint(episodes);

  for (final playlist in result.playlists) {
    _enrichPlaylist(
      playlist,
      episodes,
      result,
      podcastId,
      enrichedPlaylists,
      entities,
      podcastImageUrl: podcastImage,
      configVersion: configVersion,
      heuristicVersion: heuristicVer,
      episodeFingerprint: episodeFingerprint,
    );
  }

  // Once started, persisting runs to the end: stopping between the
  // playlist and group writes would leave playlists without groups
  // that later reads accept as a valid cache.
  if (!deps.isMounted) return null;
  await playlistDatasource.upsertAllForPodcast(podcastId, entities);

  // Persist groups with cached metadata
  for (final playlist in enrichedPlaylists) {
    if (playlist.groups != null && playlist.groups!.isNotEmpty) {
      final groupEntities = playlist.groups!.map((g) {
        return SmartPlaylistGroupEntity()
          ..podcastId = podcastId
          ..playlistId = playlist.id
          ..groupId = g.id
          ..displayName = g.displayName
          ..sortKey = g.sortKey
          ..thumbnailUrl = g.thumbnailUrl
          ..episodeIds = g.episodeIds.join(',')
          ..yearOverride = g.yearOverride?.name
          ..earliestDate = g.earliestDate
          ..latestDate = g.latestDate
          ..totalDurationMs = g.totalDurationMs
          ..showDateRange = g.showDateRange
          ..showYearHeaders = g.showYearHeaders
          ..prependSeasonNumber = g.prependSeasonNumber
          ..episodeSortField = g.episodeSort?.field.name
          ..episodeSortOrder = g.episodeSort?.order.name;
      }).toList();
      await playlistDatasource.upsertGroupsForPlaylist(
        podcastId,
        playlist.id,
        groupEntities,
      );
    }
  }

  logger.d(
    'Persisted ${entities.length} smart playlists '
    'to database',
  );

  return SmartPlaylistGrouping(
    playlists: enrichedPlaylists,
    ungroupedEpisodeIds: result.ungroupedEpisodeIds,
    resolverType: result.resolverType,
  );
}

/// Finds the podcast-level imageUrl when a clear majority of
/// episodes share the same artwork.
///
/// Returns the most common imageUrl only if it appears in more
/// than half of the episodes that have an imageUrl. This avoids
/// false positives when seasons use distinct artwork with
/// similar episode counts.
@visibleForTesting
String? findPodcastImageUrl(List<Episode> episodes) {
  final counts = <String, int>{};
  var totalWithImage = 0;
  for (final ep in episodes) {
    final url = ep.imageUrl;
    if (url != null) {
      totalWithImage++;
      counts[url] = (counts[url] ?? 0) + 1;
    }
  }
  if (counts.isEmpty) return null;

  String? mostCommon;
  var maxCount = 0;
  for (final entry in counts.entries) {
    if (maxCount < entry.value) {
      maxCount = entry.value;
      mostCommon = entry.key;
    }
  }

  // Require a strict majority to avoid ambiguous cases
  if (maxCount * 2 <= totalWithImage) return null;

  return mostCommon;
}

/// Enriches a playlist with thumbnails and builds the
/// entity for database persistence.
void _enrichPlaylist(
  SmartPlaylist playlist,
  List<Episode> episodes,
  SmartPlaylistGrouping result,
  int podcastId,
  List<SmartPlaylist> enrichedPlaylists,
  List<SmartPlaylistEntity> entities, {
  String? podcastImageUrl,
  int? configVersion,
  int? heuristicVersion,
  String? episodeFingerprint,
}) {
  // Get episodes for this playlist, sorted by publishedAt
  // (newest first)
  final playlistEpisodes =
      episodes.where((e) => playlist.episodeIds.contains(e.id)).toList()
        ..sort((a, b) {
          final aPub = a.publishedAt;
          final bPub = b.publishedAt;
          if (aPub == null && bPub == null) return 0;
          if (aPub == null) return 1;
          if (bPub == null) return -1;
          return bPub.compareTo(aPub); // Newest first
        });

  // Get thumbnail from latest episode (first in sorted list)
  String? thumbnailUrl;
  for (final ep in playlistEpisodes) {
    if (ep.imageUrl != null) {
      thumbnailUrl = ep.imageUrl;
      break;
    }
  }

  // Enrich groups with thumbnails
  final enrichedGroups = playlist.groups?.map((group) {
    return _enrichGroup(group, episodes, podcastImageUrl: podcastImageUrl);
  }).toList();

  enrichedPlaylists.add(
    playlist.copyWith(thumbnailUrl: thumbnailUrl, groups: enrichedGroups),
  );
  entities.add(
    SmartPlaylistEntity()
      ..podcastId = podcastId
      ..playlistNumber = playlist.sortKey
      ..playlistId = playlist.id
      ..displayName = playlist.displayName
      ..sortKey = playlist.sortKey
      ..resolverType = result.resolverType
      ..thumbnailUrl = thumbnailUrl
      ..playlistStructure = playlist.isSeparate ? 'separate' : 'combined'
      ..yearGrouped = playlist.yearBinding != YearBinding.none
      ..yearHeaderMode = playlist.yearBinding.name
      ..showDateRange = playlist.showDateRange
      ..showYearHeaders = playlist.showYearHeaders
      ..userSortable = playlist.userSortable
      ..prependSeasonNumber = playlist.prependSeasonNumber
      ..groupSortField = playlist.groupSort?.field.name
      ..groupSortOrder = playlist.groupSort?.order.name
      ..episodeSortField = playlist.episodeSort?.field.name
      ..episodeSortOrder = playlist.episodeSort?.order.name
      ..configVersion = configVersion
      ..heuristicVersion = heuristicVersion
      ..episodeFingerprint = episodeFingerprint,
  );
}

/// Enriches a group with thumbnail and date/duration metadata.
///
/// When [podcastImageUrl] is provided, group thumbnails that match
/// it are suppressed (set to null) to avoid redundant artwork.
SmartPlaylistGroup _enrichGroup(
  SmartPlaylistGroup group,
  List<Episode> episodes, {
  String? podcastImageUrl,
}) {
  final groupEpisodes =
      episodes.where((e) => group.episodeIds.contains(e.id)).toList()
        ..sort((a, b) {
          final aPub = a.publishedAt;
          final bPub = b.publishedAt;
          if (aPub == null && bPub == null) return 0;
          if (aPub == null) return 1;
          if (bPub == null) return -1;
          return bPub.compareTo(aPub);
        });

  String? groupThumb;
  for (final ep in groupEpisodes) {
    if (ep.imageUrl != null) {
      groupThumb = ep.imageUrl;
      break;
    }
  }

  // Suppress thumbnail if it matches the podcast-level image
  if (groupThumb != null && podcastImageUrl != null) {
    if (groupThumb == podcastImageUrl) {
      groupThumb = null;
    }
  }

  DateTime? earliest;
  DateTime? latest;
  var totalMs = 0;
  var hasDuration = false;
  for (final ep in groupEpisodes) {
    final pub = ep.publishedAt;
    if (pub != null) {
      if (earliest == null || pub.isBefore(earliest)) {
        earliest = pub;
      }
      if (latest == null || pub.isAfter(latest)) {
        latest = pub;
      }
    }
    final dur = ep.durationMs;
    if (dur != null && 0 < dur) {
      totalMs += dur;
      hasDuration = true;
    }
  }

  return SmartPlaylistGroup(
    id: group.id,
    displayName: group.displayName,
    sortKey: group.sortKey,
    episodeIds: group.episodeIds,
    thumbnailUrl: groupThumb,
    yearOverride: group.yearOverride,
    showDateRange: group.showDateRange,
    showYearHeaders: group.showYearHeaders,
    episodeSort: group.episodeSort,
    earliestDate: earliest,
    latestDate: latest,
    totalDurationMs: hasDuration ? totalMs : null,
  );
}

/// Whether the smart playlist view toggle should be visible
/// for a podcast.
@riverpod
Future<bool> hasSmartPlaylistView(Ref ref, int podcastId) async {
  final grouping = await ref.watch(
    podcastSmartPlaylistsProvider(podcastId).future,
  );
  return grouping != null;
}

/// Whether the smart playlist view toggle should be visible
/// for a podcast by feed URL.
///
/// Looks up the subscription by feedUrl and delegates to
/// [hasSmartPlaylistView]. All visited podcasts have a
/// subscription entry (real or cached).
@riverpod
Future<bool> hasSmartPlaylistViewByFeedUrl(Ref ref, String feedUrl) async {
  final subscriptionRepo = ref.watch(subscriptionRepositoryProvider);
  final subscription = await subscriptionRepo.getByFeedUrl(feedUrl);
  // The id is only known after the lookup; an abandoned build must
  // not touch the stale Ref.
  if (subscription == null || !ref.mounted) return false;

  return ref.watch(hasSmartPlaylistViewProvider(subscription.id).future);
}

/// Provides the smart playlist grouping for a podcast by
/// feed URL.
///
/// Looks up the subscription by feedUrl and returns the
/// [SmartPlaylistGrouping] if episodes can be grouped into
/// smart playlists. All visited podcasts have a subscription
/// entry (real or cached).
@riverpod
Future<SmartPlaylistGrouping?> podcastSmartPlaylistsByFeedUrl(
  Ref ref,
  String feedUrl,
) async {
  final subscriptionRepo = ref.watch(subscriptionRepositoryProvider);
  final subscription = await subscriptionRepo.getByFeedUrl(feedUrl);
  // The id is only known after the lookup; an abandoned build must
  // not touch the stale Ref.
  if (subscription == null || !ref.mounted) return null;

  return ref.watch(podcastSmartPlaylistsProvider(subscription.id).future);
}

/// Data class containing an episode with its progress
/// information.
class SmartPlaylistEpisodeData {
  const SmartPlaylistEpisodeData({
    required this.episode,
    this.progress,
    this.siblingEpisodeIds,
  });

  final Episode episode;
  final EpisodeWithProgress? progress;

  /// Episode IDs in the same group for adhoc queue building.
  /// Set by the screen when episodes are displayed in a
  /// sub-category.
  final List<int>? siblingEpisodeIds;

  /// The episode's length as its row shows it: measured once a play has
  /// measured it, else the feed's (issue #846).
  Duration? get duration =>
      episode.lengthWith(progress?.history?.measuredDuration);

  /// Creates a copy with the given [siblingEpisodeIds].
  SmartPlaylistEpisodeData withSiblingEpisodeIds(List<int> ids) =>
      SmartPlaylistEpisodeData(
        episode: episode,
        progress: progress,
        siblingEpisodeIds: ids,
      );
}

/// Total length in milliseconds of [episodes], each counted by
/// [SmartPlaylistEpisodeData.duration] so a series or playlist total agrees
/// with its rows; null when none has a known length.
///
/// The group's cached `totalDurationMs` holds the feed lengths only: it is
/// written when the feed is resolved and not when a play measures a length,
/// so views that hold the loaded episodes add them up with this instead.
int? totalDurationMsOf(Iterable<SmartPlaylistEpisodeData> episodes) {
  var totalMs = 0;
  var hasDuration = false;
  for (final data in episodes) {
    final ms = data.duration?.inMilliseconds;
    if (ms == null || ms <= 0) continue;
    totalMs += ms;
    hasDuration = true;
  }
  return hasDuration ? totalMs : null;
}

/// Fetches episodes for a smart playlist by their IDs with
/// progress data.
///
/// Episodes are sorted by publish date (oldest first).
/// Callers reverse the list for "newest first" display.
@riverpod
Future<List<SmartPlaylistEpisodeData>> smartPlaylistEpisodes(
  Ref ref,
  List<int> episodeIds,
) async {
  if (episodeIds.isEmpty) return [];

  final episodeRepo = ref.watch(episodeRepositoryProvider);
  final historyRepo = ref.watch(playbackHistoryRepositoryProvider);

  // Fetch episodes
  final episodes = await episodeRepo.getByIds(episodeIds);
  if (episodes.isEmpty) return [];

  // One batch read: a per-episode lookup made a large series (thousands
  // of episodes) load for seconds, and each synced change restarts it.
  final historyMap = await historyRepo.getByEpisodeIds([
    for (final episode in episodes) episode.id,
  ]);

  // Build result with progress data
  final result = episodes.map((episode) {
    final history = historyMap[episode.id];
    return SmartPlaylistEpisodeData(
      episode: episode,
      progress: EpisodeWithProgress(episode: episode, history: history),
    );
  }).toList();

  sortEpisodeDataByPublishDate(result);

  return result;
}

/// Re-resolves smart playlists from episodes using the
/// resolver service, enriches with thumbnails, but does not
/// persist (data is already cached).
Future<SmartPlaylistGrouping?> _reResolveFromEpisodes(
  _SmartPlaylistDeps deps,
  int podcastId,
  String feedUrl, {
  String? podcastImageUrl,
}) async {
  final _SmartPlaylistDeps(
    reResolveLogger: logger,
    :episodeRepo,
    configRepo: repo,
  ) = deps;

  final summary = repo.findMatchingPreset(null, feedUrl);
  PresetConfig? config;
  if (summary != null) {
    try {
      config = await repo.getConfig(summary);
    } on Object {
      // If remote fetch fails, continue without config
    }
  }

  final resolverService = SmartPlaylistResolverService(
    resolvers: [
      SeasonNumberResolver(logger: logger),
      TitleClassifierResolver(),
      TitleDiscoveryResolver(),
      YearResolver(),
    ],
    presets: config != null ? [config] : [],
    logger: logger,
  );

  final episodes = await episodeRepo.getByPodcastId(podcastId);
  if (episodes.isEmpty) return null;

  final result = resolverService.resolveSmartPlaylists(
    podcastGuid: null,
    feedUrl: feedUrl,
    episodes: episodes,
  );
  if (result == null) return null;

  // Enrich playlists and their groups with thumbnails
  final podcastImage = podcastImageUrl ?? findPodcastImageUrl(episodes);
  final enriched = result.playlists.map((playlist) {
    final playlistEpisodes =
        episodes.where((e) => playlist.episodeIds.contains(e.id)).toList()
          ..sort((a, b) {
            final aPub = a.publishedAt;
            final bPub = b.publishedAt;
            if (aPub == null && bPub == null) return 0;
            if (aPub == null) return 1;
            if (bPub == null) return -1;
            return bPub.compareTo(aPub);
          });

    String? thumbnailUrl;
    for (final ep in playlistEpisodes) {
      if (ep.imageUrl != null) {
        thumbnailUrl = ep.imageUrl;
        break;
      }
    }

    // Enrich groups with thumbnails
    final enrichedGroups = playlist.groups?.map((group) {
      return _enrichGroup(group, episodes, podcastImageUrl: podcastImage);
    }).toList();

    return playlist.copyWith(
      thumbnailUrl: thumbnailUrl,
      groups: enrichedGroups,
    );
  }).toList();

  return SmartPlaylistGrouping(
    playlists: enriched,
    ungroupedEpisodeIds: result.ungroupedEpisodeIds,
    resolverType: result.resolverType,
  );
}

/// Sorts [SmartPlaylistEpisodeData] by publish date ascending
/// (oldest first). Episodes with null dates sort after those
/// with dates.
@visibleForTesting
void sortEpisodeDataByPublishDate(List<SmartPlaylistEpisodeData> data) {
  data.sort((a, b) {
    final aPub = a.episode.publishedAt;
    final bPub = b.episode.publishedAt;
    if (aPub != null && bPub != null) {
      return aPub.compareTo(bPub);
    }
    if (aPub != null) return -1;
    if (bPub != null) return 1;
    return 0;
  });
}

/// Sorts [SmartPlaylistEpisodeData] using the given [rule].
///
/// When [rule] is null, defaults to publishedAt ascending.
/// The sort is performed in-place.
void sortEpisodeData(
  List<SmartPlaylistEpisodeData> data,
  EpisodeSortRule? rule,
) {
  if (rule == null) {
    sortEpisodeDataByPublishDate(data);
    return;
  }

  final ascending = rule.order == SortOrder.ascending;

  data.sort((a, b) {
    final cmp = switch (rule.field) {
      EpisodeSortField.publishedAt => _comparePublishDate(a, b),
      EpisodeSortField.episodeNumber => _compareEpisodeNumber(a, b),
      EpisodeSortField.title => a.episode.title.compareTo(b.episode.title),
    };
    return ascending ? cmp : -cmp;
  });
}

int _comparePublishDate(
  SmartPlaylistEpisodeData a,
  SmartPlaylistEpisodeData b,
) {
  final aPub = a.episode.publishedAt;
  final bPub = b.episode.publishedAt;
  if (aPub != null && bPub != null) return aPub.compareTo(bPub);
  if (aPub != null) return -1;
  if (bPub != null) return 1;
  return 0;
}

int _compareEpisodeNumber(
  SmartPlaylistEpisodeData a,
  SmartPlaylistEpisodeData b,
) {
  final aNum = a.episode.episodeNumber;
  final bNum = b.episode.episodeNumber;
  if (aNum != null && bNum != null) return aNum.compareTo(bNum);
  if (aNum != null) return -1;
  if (bNum != null) return 1;
  return 0;
}
