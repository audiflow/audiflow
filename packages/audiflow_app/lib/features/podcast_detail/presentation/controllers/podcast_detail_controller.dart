import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'podcast_detail_controller.g.dart';

/// Refresh window in minutes - skip fetch if last fetched within this time.
const _refreshWindowMinutes = 10;

/// Checks if remote fetch should be performed.
///
/// Returns false if:
/// - Offline
/// - Within refresh window (10 minutes)
bool shouldFetchRemote({
  required DateTime? lastFetchedAt,
  required bool isOnline,
}) {
  if (!isOnline) return false;
  if (lastFetchedAt == null) return true;

  const refreshWindow = Duration(minutes: _refreshWindowMinutes);
  final elapsed = DateTime.now().difference(lastFetchedAt);
  return refreshWindow <= elapsed;
}

/// Whether the Episodes / Smart-Playlist toggle should be shown on
/// the podcast detail screen.
///
/// - Hidden when no smart playlists are available.
/// - Hidden when auto-detect collapses to a single bucket — the lone
///   playlist mirrors the Episodes view, so the toggle is redundant.
/// - Shown for pattern-driven configs even with a single playlist:
///   the config author deliberately selected that grouping.
bool shouldShowSmartPlaylistToggle({
  required bool hasPattern,
  required int displayPlaylistsCount,
}) {
  if (displayPlaylistsCount == 0) return false;
  return hasPattern || 1 < displayPlaylistsCount;
}

/// The view mode actually used for rendering the podcast detail.
///
/// Coerces to [PodcastViewMode.episodes] whenever the toggle is
/// hidden so a persisted `smartPlaylists` preference cannot strand
/// the user on a playlist view with no way to switch back.
PodcastViewMode effectivePodcastViewMode({
  required PodcastViewMode preferredMode,
  required bool showPlaylistToggle,
}) {
  if (!showPlaylistToggle) return PodcastViewMode.episodes;
  return preferredMode;
}

/// Provider for subscription repository access.
///
/// Re-exported from audiflow_domain for convenience.
@riverpod
SubscriptionRepository subscriptionRepositoryAccess(Ref ref) {
  return ref.watch(subscriptionRepositoryProvider);
}

/// Provides a Dio client for RSS feed fetching.
@Riverpod(keepAlive: true)
Dio feedHttpClient(Ref ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/rss+xml, application/xml, text/xml, */*',
        'User-Agent': 'audiflow/2.0 (Podcast Player)',
      },
    ),
  );
  ref.onDispose(() => dio.close());
  return dio;
}

/// Podcast metadata hints for creating cached subscriptions.
///
/// A simple static map (not a Riverpod provider) to avoid
/// "modified during build" errors. The podcast detail screen
/// sets metadata here before watching [podcastDetailProvider],
/// which reads it to create cached subscriptions.
class PodcastMetadataHints {
  PodcastMetadataHints._();

  static final _hints = <String, Podcast>{};

  /// Stores podcast metadata keyed by feedUrl.
  static void set(String feedUrl, Podcast podcast) {
    _hints[feedUrl] = podcast;
  }

  /// Returns the stored podcast metadata for a feedUrl.
  static Podcast? get(String feedUrl) => _hints[feedUrl];

  /// Removes the stored hint for a feedUrl.
  static void remove(String feedUrl) {
    _hints.remove(feedUrl);
  }
}

/// The podcast's stored feed, served because refreshing it failed.
///
/// Lets the screen list what is already on the device and still tell the
/// listener that the feed could not be refreshed.
class StoredParsedFeed extends ParsedFeed {
  const StoredParsedFeed({
    required super.podcast,
    required super.episodes,
    required this.refreshError,
  });

  /// Why the refresh failed; only a localized summary of it is shown.
  final Object refreshError;
}

/// The refresh failure to tell the listener about once [next] settles on a
/// [StoredParsedFeed], or null.
///
/// Loading states keep the previous value, so they return null: the
/// notice shows once per fetch, not again while the next one runs. A
/// manual refresh is such a state too, even though Riverpod hands it over
/// as an [AsyncData] that is still loading.
Object? settledRefreshFailure(AsyncValue<ParsedFeed> next) {
  if (next is! AsyncData<ParsedFeed> || next.isLoading) return null;
  final feed = next.value;
  return feed is StoredParsedFeed ? feed.refreshError : null;
}

/// Fetches and provides parsed podcast feed data for a given feed URL.
///
/// Uses Dio for network requests to avoid dart:io HttpClient issues on mobile.
/// Returns [ParsedFeed] containing podcast metadata and episodes.
/// Throws [PodcastException] if the feed cannot be fetched or parsed.
///
/// Persists episodes to Isar when a subscription entry exists or can
/// be created from metadata hints. Non-subscribed podcasts get a
/// cached subscription entry so the smart playlist resolver works.
///
/// When the fetch fails (offline, server error, unparsable feed) and the
/// podcast already has episodes stored, returns them as a
/// [StoredParsedFeed] instead of failing: offline-first, a refresh failure
/// must not hide what is already on the device. Fails only when nothing
/// is stored, so the screen can offer a retry.
@riverpod
Future<ParsedFeed> podcastDetail(Ref ref, String feedUrl) async {
  final logger = ref.watch(namedLoggerProvider('PodcastDetail'));
  // Read before the fetch awaits: the fallback runs after it, when the
  // provider may already be rebuilding.
  final subscriptionRepo = ref.read(subscriptionRepositoryProvider);
  final episodeRepo = ref.read(episodeRepositoryProvider);
  try {
    return await _fetchAndStoreFeed(ref, feedUrl, logger);
  } catch (error, stackTrace) {
    final stored = await _readStoredFeed(
      subscriptionRepo,
      episodeRepo,
      feedUrl,
      refreshError: error,
      logger: logger,
    );
    if (stored == null) rethrow;
    // The fetch may have stored new episodes before it failed (a later
    // write threw); views that loaded before then would leave them without
    // ids and actions. The fetch awaited, so this provider may be gone.
    if (ref.mounted) {
      _refreshStoredEpisodeViews(
        ref,
        subscriptionId: stored.subscriptionId,
        feedUrl: feedUrl,
      );
    }
    // The provider succeeds, so error monitoring would never see this
    // failure; log it at error level so a server or parse failure is still
    // reported (a connectivity failure stays a breadcrumb).
    logger.e(
      'Feed refresh failed; showing ${stored.feed.episodes.length} '
      'stored episodes',
      error: error,
      stackTrace: stackTrace,
    );
    return stored.feed;
  }
}

/// Refetches the views that read the podcast's stored episodes once per
/// fetch: smart playlists (keyed by id and by feed URL) and the progress
/// map, which supplies episode ids to the list tiles for download and
/// queue actions.
void _refreshStoredEpisodeViews(
  Ref ref, {
  required int subscriptionId,
  required String feedUrl,
}) {
  ref
    ..invalidate(podcastSmartPlaylistsProvider(subscriptionId))
    ..invalidate(hasSmartPlaylistViewProvider(subscriptionId))
    ..invalidate(podcastSmartPlaylistsByFeedUrlProvider(feedUrl))
    ..invalidate(hasSmartPlaylistViewByFeedUrlProvider(feedUrl))
    ..invalidate(podcastEpisodeProgressProvider(feedUrl));
}

/// The podcast's stored channel and episodes, or null when nothing is
/// stored or the store cannot be read (the caller then reports the
/// original fetch failure rather than this one).
Future<({StoredParsedFeed feed, int subscriptionId})?> _readStoredFeed(
  SubscriptionRepository subscriptionRepo,
  EpisodeRepository episodeRepo,
  String feedUrl, {
  required Object refreshError,
  required Logger logger,
}) async {
  try {
    final subscription = await subscriptionRepo.getByFeedUrl(feedUrl);
    if (subscription == null) return null;
    final episodes = await episodeRepo.getByPodcastId(subscription.id);
    if (episodes.isEmpty) return null;
    return (
      feed: StoredParsedFeed(
        podcast: _storedChannel(subscription, feedUrl),
        episodes: _storedItems(episodes, feedUrl),
        refreshError: refreshError,
      ),
      subscriptionId: subscription.id,
    );
  } catch (error, stackTrace) {
    logger.w(
      'Could not read stored episodes after a failed refresh',
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

/// Channel metadata rebuilt from the stored subscription, for answers
/// that carry no feed body (304 Not Modified, or a failed refresh).
PodcastFeed _storedChannel(Subscription subscription, String feedUrl) {
  return PodcastFeed(
    parsedAt: DateTime.now(),
    sourceUrl: feedUrl,
    title: subscription.title,
    description: subscription.description ?? '',
    author: subscription.artistName,
    link: subscription.websiteUrl,
  );
}

List<PodcastItem> _storedItems(List<Episode> episodes, String feedUrl) {
  return episodes.map((e) => e.toPodcastItem(feedUrl: feedUrl)).toList();
}

/// Fetches the feed, stores its episodes, and returns the full stored set.
Future<ParsedFeed> _fetchAndStoreFeed(
  Ref ref,
  String feedUrl,
  Logger logger,
) async {
  logger.i('Starting to fetch feed from: $feedUrl');

  final dio = ref.watch(feedHttpClientProvider);
  final feedParser = ref.watch(feedParserServiceProvider);

  try {
    // Look up existing subscription for conditional request headers
    final subscriptionRepo = ref.read(subscriptionRepositoryProvider);
    var subscription = await subscriptionRepo.getByFeedUrl(feedUrl);

    // Build conditional request headers from cached HTTP metadata
    final conditionalHeaders = <String, String>{};
    // A subscription missing channel metadata parses the feed in full: a
    // 304 would rebuild from Isar and never read the channel.
    if (subscription != null &&
        !SubscriptionMetadataUpdater.needsChannelBackfill(subscription)) {
      if (subscription.httpEtag != null) {
        conditionalHeaders['If-None-Match'] = subscription.httpEtag!;
      }
      if (subscription.httpLastModified != null) {
        conditionalHeaders['If-Modified-Since'] =
            subscription.httpLastModified!;
      }
    }

    // Fetch XML content using Dio (better mobile compatibility)
    final response = await dio.get<String>(
      feedUrl,
      options: Options(
        responseType: ResponseType.plain,
        headers: conditionalHeaders.isEmpty ? null : conditionalHeaders,
        validateStatus: (status) =>
            status != null &&
            (status == 304 || (200 <= status && status < 300)),
      ),
    );

    // 304 Not Modified — feed unchanged, rebuild from Isar.
    // RFC 9110 allows 304 to include updated validators, so persist them.
    if (response.statusCode == 304 && subscription != null) {
      logger.i('Feed not modified (304), loading episodes from Isar');
      final responseEtag = response.headers.value('etag');
      final responseLastModified = response.headers.value('last-modified');
      await subscriptionRepo.updateHttpCacheHeaders(
        subscription.id,
        etag: responseEtag ?? subscription.httpEtag,
        lastModified: responseLastModified ?? subscription.httpLastModified,
      );
      await subscriptionRepo.updateLastAccessed(subscription.id);

      final episodeRepo = ref.read(episodeRepositoryProvider);
      final episodes = await episodeRepo.getByPodcastId(subscription.id);
      return ParsedFeed(
        podcast: _storedChannel(subscription, feedUrl),
        episodes: _storedItems(episodes, feedUrl),
      );
    }

    if (response.data == null || response.data!.isEmpty) {
      throw PodcastException(
        message: 'Empty response from feed URL',
        sourceUrl: feedUrl,
      );
    }

    logger.d('Fetched ${response.data!.length} bytes, parsing...');

    // Capture HTTP cache headers — persisted only after successful import
    final etag = response.headers.value('etag');
    final lastModified = response.headers.value('last-modified');

    // Look up newest known episode for pubDate-based early-stop
    DateTime? knownNewestPubDate;
    String? knownNewestGuid;

    if (subscription != null) {
      final episodeRepo = ref.read(episodeRepositoryProvider);
      final newest = await episodeRepo.getNewestByPodcastId(subscription.id);
      knownNewestPubDate = newest?.publishedAt;
      knownNewestGuid = newest?.guid;
    }

    // Parse the XML content with early-stop when possible
    final result = await feedParser.parseFromString(
      response.data!,
      knownNewestPubDate: knownNewestPubDate,
      knownNewestGuid: knownNewestGuid,
    );

    logger.i(
      'Successfully parsed feed: '
      '${result.episodeCount} episodes',
    );

    if (subscription != null) {
      // Hint no longer needed -- subscription already exists
      PodcastMetadataHints.remove(feedUrl);
    } else {
      // Create a cached subscription for non-subscribed podcasts
      final hint = PodcastMetadataHints.get(feedUrl);
      if (hint != null) {
        subscription = await subscriptionRepo.getOrCreateCached(
          itunesId: hint.id,
          feedUrl: feedUrl,
          title: hint.name,
          artistName: hint.artistName,
          artworkUrl: hint.artworkUrl,
          description: hint.description,
          genres: hint.genres,
          explicit: hint.explicit,
        );
        logger.d('Created cached subscription id=${subscription.id}');
        PodcastMetadataHints.remove(feedUrl);
      }
    }

    if (subscription != null) {
      // Update last accessed timestamp
      await subscriptionRepo.updateLastAccessed(subscription.id);

      // Persist the RSS channel metadata so 304 Not Modified responses can
      // return it via the rebuild-from-Isar path, and so a podcast reached
      // from here gets the same backfill a feed sync would have given it.
      // iTunes-sourced descriptions are often empty; RSS provides the rich
      // content.
      await SubscriptionMetadataUpdater(subscriptionRepo).apply(
        subscription,
        imageUrl: result.podcast.primaryImage?.url,
        author: result.podcast.author,
        description: result.podcast.description,
        link: result.podcast.link,
        podcastGuid: result.podcast.podcastGuid,
      );

      final episodeRepo = ref.read(episodeRepositoryProvider);

      // Look up the matching preset for per-group extraction
      final pattern = await ref.read(presetByFeedUrlProvider(feedUrl).future);
      logger.d(
        'Preset lookup: '
        'feedUrl=$feedUrl, '
        'pattern=${pattern?.id}',
      );

      if (pattern != null) {
        await episodeRepo.upsertFromFeedItemsWithConfig(
          subscription.id,
          result.episodes,
          config: pattern,
        );
      } else {
        await episodeRepo.upsertFromFeedItems(subscription.id, result.episodes);
      }
      logger.d(
        'Persisted ${result.episodes.length} episodes '
        'for subscription',
      );

      // Persist HTTP cache headers only after successful parse + upsert.
      // Always update so previously stored values are cleared when headers
      // are no longer sent by the server.
      await subscriptionRepo.updateHttpCacheHeaders(
        subscription.id,
        etag: etag,
        lastModified: lastModified,
      );

      // These views may have loaded before the episodes were stored,
      // which left newly fetched episodes out of playlists and without
      // download and queue actions.
      _refreshStoredEpisodeViews(
        ref,
        subscriptionId: subscription.id,
        feedUrl: feedUrl,
      );

      // The parser may have early-stopped after the newest known
      // pubDate, so result.episodes only contains the newly fetched
      // items. Return the full set from Isar so callers see every
      // historical episode, not just the delta.
      final allEpisodes = await episodeRepo.getByPodcastId(subscription.id);
      return ParsedFeed(
        podcast: result.podcast,
        episodes: _storedItems(allEpisodes, feedUrl),
      );
    }

    return result;
  } on DioException catch (e) {
    // A warning, not an error: the provider fails with the exception below
    // and error monitoring reports that failure. Logging the DioException
    // at error level would report the same failure a second time.
    logger.w('Network error fetching feed', error: e);
    final message = 'Network error: ${e.message}';
    // Only a connectivity failure is tagged as a transport error, so the UI
    // tells the user to check the connection only when that can help and
    // monitoring treats it as expected.
    if (isConnectivityFailure(e)) {
      throw PodcastException.network(message, sourceUrl: feedUrl);
    }
    // The status code keeps server errors apart from transport failures.
    final statusCode = e.response?.statusCode;
    if (statusCode != null) {
      throw PodcastException.network(
        message,
        statusCode: statusCode,
        sourceUrl: feedUrl,
      );
    }
    throw PodcastException(message: message, sourceUrl: feedUrl);
  } catch (e, stack) {
    logger.e('Error fetching/parsing feed', error: e, stackTrace: stack);
    rethrow;
  }
}

/// Refetches every view that shows an episode's played state: list
/// progress maps, filtered lists, smart playlists and the episode detail.
///
/// The detail screen must be included: one left open across an
/// auto-completion or a replay otherwise keeps its earlier snapshot and
/// offers the wrong "mark as played / unplayed" action (#599).
void refreshPlayedStateViews(Ref ref) {
  ref
    ..invalidate(episodeProgressProvider)
    ..invalidate(episodeProgressByIdProvider)
    ..invalidate(podcastEpisodeProgressProvider)
    ..invalidate(filteredSortedEpisodesProvider)
    ..invalidate(smartPlaylistEpisodesProvider);
}

/// Refetches the played-state views each time another device's synced
/// changes reach an episode: they read playback history once per fetch,
/// so a list already on screen would keep showing the old progress.
/// Read once at startup; a build without a relay starts nothing.
@Riverpod(keepAlive: true)
void syncedPlayedStateRefresh(Ref ref) {
  if (ref.watch(syncRelayUrlProvider) == null) return;
  final merged = ref
      .watch(syncControllerProvider)
      .episodesMerged
      .listen((_) => refreshPlayedStateViews(ref));
  ref.onDispose(merged.cancel);
}

/// Fetches episode progress for a given audio URL.
///
/// Returns [EpisodeWithProgress] if the episode exists in the database,
/// otherwise returns null (episode not yet persisted).
@riverpod
Future<EpisodeWithProgress?> episodeProgress(Ref ref, String audioUrl) async {
  final episodeRepo = ref.watch(episodeRepositoryProvider);
  final historyRepo = ref.watch(playbackHistoryRepositoryProvider);

  final episode = await episodeRepo.getByAudioUrl(audioUrl);
  if (episode == null) return null;

  final history = await historyRepo.getByEpisodeId(episode.id);
  return EpisodeWithProgress(episode: episode, history: history);
}

/// Fetches progress for the stored episode [episodeId].
///
/// For callers holding the episode row: two rows can share one audio URL
/// (the same show subscribed twice), so [episodeProgress] may read the
/// other row's history.
@riverpod
Future<EpisodeWithProgress?> episodeProgressById(Ref ref, int episodeId) async {
  final episodeRepo = ref.watch(episodeRepositoryProvider);
  final historyRepo = ref.watch(playbackHistoryRepositoryProvider);

  final episode = await episodeRepo.getById(episodeId);
  if (episode == null) return null;

  final history = await historyRepo.getByEpisodeId(episodeId);
  return EpisodeWithProgress(episode: episode, history: history);
}

/// Map of audioUrl -> EpisodeWithProgress for a podcast.
typedef EpisodeProgressMap = Map<String, EpisodeWithProgress>;

/// Batch-fetches all episode progress for a podcast in a single query.
///
/// This is much more efficient than N individual episodeProgress queries
/// when displaying a list of episodes.
@riverpod
Future<EpisodeProgressMap> podcastEpisodeProgress(
  Ref ref,
  String feedUrl,
) async {
  final subscriptionRepo = ref.watch(subscriptionRepositoryProvider);
  final subscription = await subscriptionRepo.getByFeedUrl(feedUrl);
  if (subscription == null) return {};

  final episodeRepo = ref.watch(episodeRepositoryProvider);
  final historyRepo = ref.watch(playbackHistoryRepositoryProvider);

  // Single batch query for all episodes
  final episodes = await episodeRepo.getByPodcastId(subscription.id);
  if (episodes.isEmpty) return {};

  // Single batch query for all histories
  final histories = await historyRepo.getByPodcastId(subscription.id);

  // Build map keyed by audioUrl for O(1) lookup in list tiles
  final result = <String, EpisodeWithProgress>{};
  for (final episode in episodes) {
    final history = histories[episode.id];
    result[episode.audioUrl] = EpisodeWithProgress(
      episode: episode,
      history: history,
    );
  }
  return result;
}

/// Extracts only the current episode URL from playback state.
///
/// This allows tiles to watch ONLY the URL, preventing rebuilds when
/// other playback properties change (e.g., position updates).
@riverpod
String? currentPlayingEpisodeUrl(Ref ref) {
  final playbackState = ref.watch(audioPlayerControllerProvider);
  return playbackState.maybeWhen(
    playing: (url) => url,
    paused: (url) => url,
    loading: (url) => url,
    orElse: () => null,
  );
}

/// Returns true if the given URL is currently playing (not paused).
@riverpod
bool isEpisodePlaying(Ref ref, String audioUrl) {
  final playbackState = ref.watch(audioPlayerControllerProvider);
  return playbackState.maybeWhen(
    playing: (url) => url == audioUrl,
    orElse: () => false,
  );
}

/// Returns true if the given URL is currently loading.
@riverpod
bool isEpisodeLoading(Ref ref, String audioUrl) {
  final playbackState = ref.watch(audioPlayerControllerProvider);
  return playbackState.maybeWhen(
    loading: (url) => url == audioUrl,
    orElse: () => false,
  );
}

/// Filters and sorts episodes based on preferences.
///
/// Returns filtered and sorted list of [PodcastItem].
@riverpod
Future<List<PodcastItem>> filteredSortedEpisodes(
  Ref ref,
  String feedUrl,
  EpisodeFilter filter,
  SortOrder sortOrder,
) async {
  final feed = await ref.watch(podcastDetailProvider(feedUrl).future);
  final episodes = filter == EpisodeFilter.all
      ? feed.episodes
      : await _filterByStatus(ref, feedUrl, feed.episodes, filter);
  return _sortByPublishDate(episodes, sortOrder);
}

/// Narrows [items] to [filter] using batch-fetched progress and downloads.
///
/// Watching the progress map and the completed-download ids makes the list
/// rebuild when either changes, so a download finishing or being removed
/// shows up while the Downloaded filter is active.
Future<List<PodcastItem>> _filterByStatus(
  Ref ref,
  String feedUrl,
  List<PodcastItem> items,
  EpisodeFilter filter,
) async {
  final progressByUrl = await ref.watch(
    podcastEpisodeProgressProvider(feedUrl).future,
  );
  final downloadedEpisodeIds = filter == EpisodeFilter.downloaded
      ? await ref.watch(completedDownloadEpisodeIdsProvider.future)
      : const <int>{};
  return [
    for (final item in items)
      if (item.enclosureUrl case final audioUrl?)
        if (matchesEpisodeFilter(
          filter,
          progress: progressByUrl[audioUrl],
          downloadedEpisodeIds: downloadedEpisodeIds,
        ))
          item,
  ];
}

/// Whether an episode with [progress] belongs in the list under [filter].
///
/// [progress] is null for an episode not yet stored locally, which counts
/// as unplayed and not downloaded.
bool matchesEpisodeFilter(
  EpisodeFilter filter, {
  required EpisodeWithProgress? progress,
  required Set<int> downloadedEpisodeIds,
}) {
  // An episode being replayed is both played and in progress (FR 04), so
  // it shows under Played and In progress but never under Unplayed.
  final isPlayed = progress?.isCompleted ?? false;
  final isInProgress = progress?.isInProgress ?? false;
  return switch (filter) {
    EpisodeFilter.all => true,
    EpisodeFilter.unplayed => !isPlayed && !isInProgress,
    EpisodeFilter.inProgress => isInProgress,
    EpisodeFilter.played => isPlayed,
    EpisodeFilter.downloaded =>
      progress != null && downloadedEpisodeIds.contains(progress.episode.id),
  };
}

List<PodcastItem> _sortByPublishDate(
  List<PodcastItem> episodes,
  SortOrder sortOrder,
) {
  final fallback = DateTime(1970);
  final sorted = List<PodcastItem>.from(episodes);
  sorted.sort((a, b) {
    final aDate = a.publishDate ?? fallback;
    final bDate = b.publishDate ?? fallback;
    return sortOrder == SortOrder.ascending
        ? aDate.compareTo(bDate)
        : bDate.compareTo(aDate);
  });
  return sorted;
}

/// Whether smart playlist view is available for a podcast.
///
/// Checks for season numbers in feed data or a registered
/// pattern matching the feed URL.
@riverpod
Future<bool> hasSmartPlaylistViewAfterLoad(Ref ref, String feedUrl) async {
  // Check for a registered pattern first (e.g., category-based)
  final pattern = await ref.watch(presetByFeedUrlProvider(feedUrl).future);
  if (pattern != null) return true;
  // The feed is only needed without a pattern; an abandoned build must
  // not touch the stale Ref.
  if (!ref.mounted) return false;

  final feed = await ref.watch(podcastDetailProvider(feedUrl).future);
  return feed.episodes.any((e) => e.seasonNumber != null);
}

/// Provides sorted smart playlists for a podcast.
///
/// All visited podcasts have episodes in Isar (cached or
/// subscribed), so database-backed resolution always works.
@riverpod
Future<SmartPlaylistGrouping?> sortedPodcastSmartPlaylists(
  Ref ref,
  String feedUrl,
) async {
  // Watch every dependency before the first await: the provider can be
  // disposed (screen left) or rebuilt (feed sync) during any await, and a
  // stale Ref throws UnmountedRefException on every use.
  final groupingFuture = ref.watch(
    podcastSmartPlaylistsByFeedUrlProvider(feedUrl).future,
  );
  final subscriptionFuture = ref.watch(
    subscriptionByFeedUrlProvider(feedUrl).future,
  );
  final patternFuture = ref.watch(presetByFeedUrlProvider(feedUrl).future);
  final episodeRepo = ref.watch(episodeRepositoryProvider);

  // Database-backed resolution works for all visited podcasts
  final grouping = await groupingFuture;
  if (grouping == null) return null;

  // Get persisted preferences if subscribed,
  // otherwise use defaults
  final subscription = await subscriptionFuture;
  SmartPlaylistSortField sortField;
  SortOrder sortOrder;

  if (subscription != null) {
    // The id is only known after the lookup; an abandoned build must
    // not touch the stale Ref.
    if (!ref.mounted) return null;
    final prefs = await ref.watch(
      podcastViewPreferenceControllerProvider(subscription.id).future,
    );
    sortField = prefs.smartPlaylistSortField;
    sortOrder = prefs.smartPlaylistSortOrder;
  } else {
    sortField = SmartPlaylistSortField.playlistNumber;
    sortOrder = SortOrder.descending;
  }
  final pattern = await patternFuture;

  // Sort smart playlists based on config
  final sortedPlaylists = List<SmartPlaylist>.from(grouping.playlists);

  // Cache for newest episode dates (computed lazily)
  final newestDates = <String, DateTime?>{};

  Future<DateTime?> getNewestDate(SmartPlaylist playlist) async {
    if (!newestDates.containsKey(playlist.id)) {
      final episodes = await episodeRepo.getByIds(playlist.episodeIds);
      DateTime? newest;
      for (final ep in episodes) {
        if (ep.publishedAt != null) {
          if (newest == null || newest.isBefore(ep.publishedAt!)) {
            newest = ep.publishedAt;
          }
        }
      }
      newestDates[playlist.id] = newest;
    }
    return newestDates[playlist.id];
  }

  // Multiple playlist definitions means parent playlists
  // already in config order — skip custom sorting.
  final hasParentPlaylists = pattern != null && 1 < pattern.playlists.length;

  // For single-playlist configs, use that playlist's
  // groupSort. Multi-playlist configs preserve config order.
  final groupSort = (pattern != null && pattern.playlists.length == 1)
      ? pattern.playlists.first.groupListing?.sort
      : null;
  if (hasParentPlaylists) {
    // Preserve config order as-is.
  } else if (groupSort != null) {
    for (final playlist in sortedPlaylists) {
      await getNewestDate(playlist);
    }

    final numberedPlaylists = sortedPlaylists
        .where((s) => 0 < s.sortKey)
        .toList();
    final specialPlaylists = sortedPlaylists
        .where((s) => s.sortKey == 0)
        .toList();

    numberedPlaylists.sort((a, b) {
      final comparison = _compareByField(a, b, groupSort.field, newestDates);
      final directed = groupSort.order == SortOrder.ascending
          ? comparison
          : -comparison;
      return sortOrder != groupSort.order ? -directed : directed;
    });

    specialPlaylists.sort(
      (a, b) => _compareDates(newestDates[a.id], newestDates[b.id]),
    );

    sortedPlaylists
      ..clear()
      ..addAll(numberedPlaylists)
      ..addAll(specialPlaylists);
  } else {
    // Apply simple user-selected sort
    if (sortField == SmartPlaylistSortField.newestEpisodeDate) {
      for (final playlist in sortedPlaylists) {
        await getNewestDate(playlist);
      }
    }

    sortedPlaylists.sort((a, b) {
      final comparison = _compareByField(a, b, sortField, newestDates);
      return sortOrder == SortOrder.ascending ? comparison : -comparison;
    });
  }

  return SmartPlaylistGrouping(
    playlists: sortedPlaylists,
    ungroupedEpisodeIds: grouping.ungroupedEpisodeIds,
    resolverType: grouping.resolverType,
  );
}

int _compareByField(
  SmartPlaylist a,
  SmartPlaylist b,
  SmartPlaylistSortField field,
  Map<String, DateTime?> newestDates,
) {
  return switch (field) {
    SmartPlaylistSortField.playlistNumber => a.sortKey.compareTo(b.sortKey),
    SmartPlaylistSortField.alphabetical => a.displayName.compareTo(
      b.displayName,
    ),
    SmartPlaylistSortField.newestEpisodeDate => _compareDates(
      newestDates[a.id],
      newestDates[b.id],
    ),
  };
}

int _compareDates(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1; // null dates go last
  if (b == null) return -1;
  return a.compareTo(b);
}
