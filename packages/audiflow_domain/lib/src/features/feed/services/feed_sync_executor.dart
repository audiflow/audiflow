import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import '../../../common/services/dio_error_classification.dart';
import '../../settings/repositories/app_settings_repository.dart';
import '../../subscription/models/subscriptions.dart';
import '../../subscription/repositories/subscription_repository.dart';
import '../../subscription/services/feed_url_variants.dart';
import '../models/feed_parse_progress.dart';
import '../models/feed_sync_result.dart';
import '../repositories/episode_repository.dart';
import 'dropped_episode_remover.dart';
import 'feed_parser_service.dart';
import 'feed_sync_diagnostic.dart';
import 'subscription_metadata_updater.dart';

/// Pure feed sync executor with constructor-injected dependencies.
///
/// Unlike [FeedSyncService], this class has no Riverpod [Ref] dependency,
/// making it safe to use inside background isolates (e.g. workmanager).
///
/// It performs the core RSS fetch → parse → upsert → timestamp update cycle
/// without smart playlist resolution or transcript/chapter extraction.
class FeedSyncExecutor {
  FeedSyncExecutor({
    required this._subscriptionRepo,
    required this._episodeRepo,
    required this._droppedEpisodeRemover,
    required this._settingsRepo,
    required this._feedParser,
    required this._dio,
    this._logger,
    FeedSyncDiagnosticSink? onDiagnostic,
  }) : _onDiagnostic = onDiagnostic ?? noopFeedSyncDiagnosticSink;

  final SubscriptionRepository _subscriptionRepo;
  final EpisodeRepository _episodeRepo;
  final DroppedEpisodeRemover _droppedEpisodeRemover;
  final AppSettingsRepository _settingsRepo;
  final FeedParserService _feedParser;
  final Dio _dio;
  final Logger? _logger;
  final FeedSyncDiagnosticSink _onDiagnostic;

  /// Sync interval derived from user settings.
  Duration get _syncInterval =>
      Duration(minutes: _settingsRepo.getSyncIntervalMinutes());

  /// Syncs a single podcast feed with early termination.
  ///
  /// Skips if the feed was refreshed within the sync interval,
  /// unless [forceRefresh] is true.
  /// Stores transcript and chapter metadata from a parsed batch, as the
  /// foreground sync does, so episodes first seen by a background refresh
  /// still get them.
  ///
  /// Like the cosmetic feed metadata, a failure here must not fail the sync,
  /// or drop detection, the cache headers, and lastRefreshedAt are skipped.
  Future<void> _storeMediaMetas(
    Subscription sub,
    List<ParsedEpisodeMediaMeta> mediaMetas,
  ) async {
    if (mediaMetas.isEmpty) return;
    try {
      await _episodeRepo.storeTranscriptAndChapterDataFromParsed(
        sub.id,
        mediaMetas,
      );
    } catch (e, st) {
      // Isar throws Error subclasses, so catch everything.
      _logger?.w(
        'Transcript/chapter metadata failed for "${sub.title}"; sync continues',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<SingleFeedSyncResult> syncFeed(
    Subscription sub, {
    bool forceRefresh = false,
  }) async {
    try {
      if (!forceRefresh && !_shouldSync(sub.lastRefreshedAt)) {
        _logger?.d('Skipping sync for "${sub.title}" (recently refreshed)');
        _onDiagnostic('feed-sync:skipped', {
          'path': 'background',
          'podcastId': sub.id,
          'title': sub.title,
          'reason': 'recently-refreshed',
        });
        return SingleFeedSyncResult(
          podcastId: sub.id,
          success: true,
          skipped: true,
        );
      }

      // Older installs can hold such a row, and no sync can repair it. A
      // warning because each sync would otherwise report the same stored value
      // as a new error; the listener can still unsubscribe.
      if (!isFetchableFeedUrl(sub.feedUrl)) {
        _logger?.w('Skipping sync for "${sub.title}": invalid feed URL');
        return SingleFeedSyncResult(
          podcastId: sub.id,
          success: false,
          skipped: false,
          errorMessage: 'Invalid feed URL',
        );
      }

      _logger?.d('Syncing feed for "${sub.title}"');
      _onDiagnostic('feed-sync:start', {
        'path': 'background',
        'podcastId': sub.id,
        'title': sub.title,
        'forceRefresh': forceRefresh,
        'hasEtag': sub.httpEtag != null,
        'hasLastModified': sub.httpLastModified != null,
      });

      // Build conditional request headers. A subscription still missing
      // channel metadata (artwork, website) has to parse the feed to get it,
      // so it asks unconditionally: a 304 skips the parse, and a show that
      // never publishes again would stay blank forever.
      final needsChannel = SubscriptionMetadataUpdater.needsChannelBackfill(
        sub,
      );
      final conditionalHeaders = <String, String>{
        'Accept': 'application/rss+xml, application/xml, text/xml',
      };
      if (!needsChannel && sub.httpEtag != null) {
        conditionalHeaders['If-None-Match'] = sub.httpEtag!;
      }
      if (!needsChannel && sub.httpLastModified != null) {
        conditionalHeaders['If-Modified-Since'] = sub.httpLastModified!;
      }

      final response = await _dio.get<String>(
        sub.feedUrl,
        options: Options(
          headers: conditionalHeaders,
          responseType: ResponseType.plain,
          validateStatus: (status) =>
              status != null &&
              (status == 304 || (200 <= status && status < 300)),
        ),
      );

      // 304 Not Modified — feed unchanged, skip parsing.
      // RFC 9110 allows 304 to include updated validators, so persist them.
      if (response.statusCode == 304) {
        _logger?.d('Feed not modified (304) for "${sub.title}"');
        _onDiagnostic('feed-sync:not-modified', {
          'path': 'background',
          'podcastId': sub.id,
          'title': sub.title,
        });
        final newEtag = response.headers.value('etag');
        final newLastModified = response.headers.value('last-modified');
        await _subscriptionRepo.updateHttpCacheHeaders(
          sub.id,
          etag: newEtag ?? sub.httpEtag,
          lastModified: newLastModified ?? sub.httpLastModified,
        );
        await _subscriptionRepo.updateLastRefreshed(
          sub.itunesId,
          DateTime.now(),
        );
        return SingleFeedSyncResult(
          podcastId: sub.id,
          success: true,
          skipped: false,
        );
      }

      // Capture HTTP cache headers — persisted only after successful import
      final etag = response.headers.value('etag');
      final lastModified = response.headers.value('last-modified');

      final xmlContent = response.data;
      if (xmlContent == null || xmlContent.isEmpty) {
        _logger?.w('Empty RSS response for "${sub.title}"');
        return SingleFeedSyncResult(
          podcastId: sub.id,
          success: false,
          skipped: false,
          errorMessage: 'Empty RSS response',
        );
      }

      final knownAudioUrls = await _episodeRepo.getAudioUrlsByGuid(sub.id);
      final knownGuids = knownAudioUrls.keys.toSet();

      final metadataUpdater = SubscriptionMetadataUpdater(_subscriptionRepo);

      var newEpisodeCount = 0;
      var stoppedEarly = false;
      var tailGuidCount = 0;
      final observedGuids = <String>{};
      await for (final progress in _feedParser.parseWithProgress(
        xmlContent: xmlContent,
        podcastId: sub.id,
        knownGuids: knownGuids,
        knownEnclosureUrls: knownAudioUrls,
        onBatchReady: (episodes, mediaMetas) async {
          await _episodeRepo.upsertEpisodes(episodes);
          // After the upsert, each guid is the key the episode is stored
          // under, which may be a duplicate-guid key.
          observedGuids.addAll(episodes.map((e) => e.guid));
          await _storeMediaMetas(sub, mediaMetas);
        },
      )) {
        if (progress is FeedMetaReady) {
          // Cosmetic metadata must not fail the sync: without this guard a
          // failed write would abort the loop before drop detection, the
          // cache headers, and lastRefreshedAt, so the feed stops converging.
          // Use catch (e, st) instead of on Exception: Isar throws Error
          // subclasses, not Exception, on database failures.
          try {
            await metadataUpdater.applyFeedMeta(sub, progress);
          } catch (e, st) {
            _logger?.w(
              'Metadata backfill failed for "${sub.title}"; sync continues',
              error: e,
              stackTrace: st,
            );
          }
        }
        if (progress is FeedParseComplete) {
          newEpisodeCount = progress.total;
          stoppedEarly = progress.stoppedEarly;
          tailGuidCount = progress.tailGuids.length;
          observedGuids.addAll(progress.tailGuids);
        }
      }

      _onDiagnostic('feed-sync:parse-complete', {
        'path': 'background',
        'podcastId': sub.id,
        'title': sub.title,
        'stoppedEarly': stoppedEarly,
        'knownGuidsCount': knownGuids.length,
        'observedGuidsCount': observedGuids.length,
        'tailGuidsCount': tailGuidCount,
        'newEpisodeCount': newEpisodeCount,
      });

      // Remove episodes whose GUIDs are no longer in the feed.
      // observedGuids now includes both newly parsed episodes and GUIDs
      // scanned (regex-only) after the early-stop point, giving a complete
      // picture even for incremental syncs. Guard against malformed feeds
      // that parse to zero items.
      var isDropCleanupComplete = true;
      if (observedGuids.isNotEmpty) {
        final droppedBefore = knownGuids.difference(observedGuids);
        var droppedGuids = droppedBefore;

        // When the feed was not fully parsed, the tail scan cannot match
        // episodes stored under synthetic IDs (unknown-*) because those
        // items lack both <guid> and <enclosure>. Exclude them to avoid
        // false deletions; they will be cleaned up on the next full parse.
        if (stoppedEarly) {
          droppedGuids = droppedGuids
              .where((g) => !g.startsWith('unknown-'))
              .toSet();
        }

        _onDiagnostic('feed-sync:drop-candidates', {
          'path': 'background',
          'podcastId': sub.id,
          'title': sub.title,
          'stoppedEarly': stoppedEarly,
          'droppedBeforeSyntheticFilter': droppedBefore.length,
          'droppedAfterSyntheticFilter': droppedGuids.length,
          // First 5 GUIDs to eyeball XML decoding / synthetic-ID issues.
          'sampleDroppedGuids': droppedGuids.take(5).toList(),
        });

        if (droppedGuids.isNotEmpty) {
          final removal = await _droppedEpisodeRemover.remove(
            sub.id,
            droppedGuids,
          );
          isDropCleanupComplete = removal.kept == 0;
          _logger?.i(
            'Removed ${removal.deleted} dropped episodes from '
            '"${sub.title}"',
          );
          _onDiagnostic('feed-sync:drop-result', {
            'path': 'background',
            'podcastId': sub.id,
            'title': sub.title,
            'requested': droppedGuids.length,
            'deleted': removal.deleted,
            'kept': removal.kept,
          });
        }
      }

      // Persist HTTP cache headers only after successful parse + upsert.
      // Always update so previously stored values are cleared when headers
      // are no longer sent by the server. While dropped episodes are still
      // waiting on their downloads, clear them instead: an unchanged feed
      // would answer 304 and skip the parse that retries the removal.
      await _subscriptionRepo.updateHttpCacheHeaders(
        sub.id,
        etag: isDropCleanupComplete ? etag : null,
        lastModified: isDropCleanupComplete ? lastModified : null,
      );

      await _subscriptionRepo.updateLastRefreshed(sub.itunesId, DateTime.now());

      _logger?.i('Synced "${sub.title}": $newEpisodeCount episodes processed');

      return SingleFeedSyncResult(
        podcastId: sub.id,
        success: true,
        skipped: false,
        newEpisodeCount: newEpisodeCount,
      );
    } catch (e, stack) {
      // The device's network failed, not the app or the feed host, and the
      // next refresh retries; an error would report each flaky connection.
      if (e is DioException && isConnectionFailure(e)) {
        _logger?.w(
          'Network failure syncing feed for "${sub.title}": '
          '${describeDioError(e)}',
        );
      } else {
        _logger?.e(
          'Failed to sync feed for "${sub.title}"',
          error: e,
          stackTrace: stack,
        );
      }
      return SingleFeedSyncResult(
        podcastId: sub.id,
        success: false,
        skipped: false,
        errorMessage: e.toString(),
      );
    }
  }

  bool _shouldSync(DateTime? lastRefreshedAt) {
    if (lastRefreshedAt == null) return true;
    final elapsed = DateTime.now().difference(lastRefreshedAt);
    return _syncInterval <= elapsed;
  }
}
