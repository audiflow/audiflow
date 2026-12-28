import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';

import '../../download/models/download_status.dart';
import '../../download/models/download_task.dart';
import '../../feed/models/episode.dart';
import '../../player/datasources/local/playback_history_local_datasource.dart';
import '../../player/models/episode_length.dart';
import '../../player/models/playback_history.dart';
import '../../user_state/services/episode_user_state_access.dart';
import '../models/station.dart';
import '../models/station_duration_filter.dart';
import '../models/station_episode.dart';
import '../models/station_podcast.dart';

/// Evaluates episodes against station filter conditions and maintains
/// the [StationEpisode] materialized view via diff-based updates.
class StationReconciler {
  StationReconciler({required this._isar});

  final Isar _isar;

  /// Full reconciliation: recalculate all episodes for a station.
  ///
  /// Called when station config changes (filters, podcasts added/removed).
  /// For each podcast, queries the newest N episodes (per [Station.defaultEpisodeLimit]
  /// or [StationPodcast.episodeLimit]), then evaluates attribute conditions
  /// (hideCompleted, filterDownloaded, filterFavorited, durationFilter).
  Future<void> reconcileFull(int stationId) async {
    final station = await _isar.stations.get(stationId);
    if (station == null) return;

    final now = DateTime.now();

    final stationPodcasts = await _isar.stationPodcasts
        .filter()
        .stationIdEqualTo(stationId)
        .findAll();

    // episodePodcastSortKeys maps episodeId -> sortOrder from its StationPodcast
    final episodePodcastSortKeys = <int, int>{};
    final episodes = <Episode>[];

    for (final sp in stationPodcasts) {
      // episodeLimit 0 means "explicitly all episodes" (per-podcast override).
      final rawLimit = sp.episodeLimit ?? station.defaultEpisodeLimit;
      final limit = (rawLimit == null || rawLimit == 0) ? null : rawLimit;

      // Apply count limit purely by date (ties broken by guid desc) — attribute
      // filters (favorited, duration, completed, downloaded) are evaluated in
      // _matchesConditions so the limit always selects the N most-recent
      // episodes regardless of filter match.
      final sorted = _isar.episodes
          .where()
          .podcastIdEqualToAnyGuid(sp.podcastId)
          .sortByPublishedAtDesc()
          .thenByGuidDesc();
      final podcastEpisodes = limit != null
          ? await sorted.limit(limit).findAll()
          : await sorted.findAll();

      for (final ep in podcastEpisodes) {
        episodePodcastSortKeys[ep.id] = sp.sortOrder;
      }
      episodes.addAll(podcastEpisodes);
    }

    final podcastIds = stationPodcasts.map((sp) => sp.podcastId).toList();

    debugPrint(
      '[Reconciler] reconcileFull: station=$stationId '
      'podcasts=${podcastIds.length} '
      'candidates=${episodes.length}',
    );

    final histories = await _historiesFor(station, episodes);
    final matchingIds = <int>{};
    for (final episode in episodes) {
      if (await _matchesConditions(
        episode,
        station,
        now: now,
        history: histories[episode.id],
      )) {
        matchingIds.add(episode.id);
      }
    }

    final episodeMap = {for (final e in episodes) e.id: e};

    await _isar.writeTxn(() async {
      // Read the station's rows inside the write: another pass (feed sync,
      // playback, the station screen) may have committed rows since the
      // matching above, and diffing against a stale read inserts duplicates.
      final current = await _isar.stationEpisodes
          .filter()
          .stationIdEqualTo(stationId)
          .findAll();
      final currentIds = current.map((e) => e.episodeId).toSet();

      final toInsert = matchingIds.difference(currentIds);
      final toDelete = currentIds.difference(matchingIds);
      final toKeep = matchingIds.intersection(currentIds);

      debugPrint(
        '[Reconciler] reconcileFull: '
        'matching=${matchingIds.length} '
        'insert=${toInsert.length} '
        'delete=${toDelete.length} '
        'keep=${toKeep.length}',
      );

      final currentMap = {for (final e in current) e.episodeId: e};

      if (toDelete.isNotEmpty) {
        final deleteIds = current
            .where((e) => toDelete.contains(e.episodeId))
            .map((e) => e.id)
            .toList();
        await _isar.stationEpisodes.deleteAll(deleteIds);
      }

      final upsertEntries = <StationEpisode>[];

      for (final episodeId in toInsert) {
        upsertEntries.add(
          StationEpisode()
            ..stationId = stationId
            ..episodeId = episodeId
            ..sortKey = episodeMap[episodeId]?.publishedAt
            ..podcastSortKey = episodePodcastSortKeys[episodeId] ?? 0,
        );
      }

      // Update sortKey/podcastSortKey for existing entries whose values changed.
      for (final episodeId in toKeep) {
        final existing = currentMap[episodeId];
        final newSortKey = episodeMap[episodeId]?.publishedAt;
        final newPodcastSortKey = episodePodcastSortKeys[episodeId] ?? 0;
        if (existing != null &&
            (existing.sortKey != newSortKey ||
                existing.podcastSortKey != newPodcastSortKey)) {
          upsertEntries.add(
            StationEpisode()
              ..id = existing.id
              ..stationId = stationId
              ..episodeId = episodeId
              ..sortKey = newSortKey
              ..podcastSortKey = newPodcastSortKey,
          );
        }
      }

      if (upsertEntries.isNotEmpty) {
        await _isar.stationEpisodes.putAll(upsertEntries);
      }
    });
  }

  /// Differential reconciliation: re-evaluate a single episode
  /// across all stations that include its podcast.
  Future<void> reconcileEpisode(int episodeId) async {
    final episode = await _isar.episodes.get(episodeId);
    if (episode == null) return;

    final now = DateTime.now();

    final stationPodcasts = await _isar.stationPodcasts
        .filter()
        .podcastIdEqualTo(episode.podcastId)
        .findAll();

    if (stationPodcasts.isEmpty) return;

    for (final sp in stationPodcasts) {
      final station = await _isar.stations.get(sp.stationId);
      if (station == null) continue;

      final rawLimit = sp.episodeLimit ?? station.defaultEpisodeLimit;
      final limit = (rawLimit == null || rawLimit == 0) ? null : rawLimit;
      final withinLimit = await _isWithinCountLimit(
        episode,
        episode.podcastId,
        limit,
      );

      final histories = withinLimit
          ? await _historiesFor(station, [episode])
          : const <int, PlaybackHistory>{};
      final matches =
          withinLimit &&
          await _matchesConditions(
            episode,
            station,
            now: now,
            history: histories[episode.id],
          );

      await _isar.writeTxn(() async {
        // Inside the write so an overlapping pass cannot insert the row
        // between this check and the put.
        final existing = await _isar.stationEpisodes
            .filter()
            .stationIdEqualTo(sp.stationId)
            .and()
            .episodeIdEqualTo(episodeId)
            .findFirst();
        if (matches && existing == null) {
          await _isar.stationEpisodes.put(
            StationEpisode()
              ..stationId = sp.stationId
              ..episodeId = episodeId
              ..sortKey = episode.publishedAt
              ..podcastSortKey = sp.sortOrder,
          );
        } else if (matches && existing != null) {
          if (existing.sortKey != episode.publishedAt ||
              existing.podcastSortKey != sp.sortOrder) {
            existing
              ..sortKey = episode.publishedAt
              ..podcastSortKey = sp.sortOrder;
            await _isar.stationEpisodes.put(existing);
          }
        } else if (!matches && existing != null) {
          await _isar.stationEpisodes.delete(existing.id);
        }
      });

      // Sync siblings: when a count limit is active, ensure exactly the
      // top N episodes for this podcast are in the station (evict excess
      // and backfill replacements when an episode drops out).
      if (limit != null) {
        await _syncPodcastTopN(sp.stationId, station, sp, limit, now: now);
      }
    }
  }

  /// Returns true if the episode is within the top [limit] newest episodes
  /// for its podcast. If [limit] is null, always returns true.
  ///
  /// Uses the same ordering as [reconcileFull] (publishedAt desc, guid desc)
  /// to ensure consistent top-N selection between full and incremental paths.
  Future<bool> _isWithinCountLimit(
    Episode episode,
    int podcastId,
    int? limit,
  ) async {
    if (limit == null) return true;

    // Fetch only IDs for the top N episodes to avoid deserializing full
    // Episode objects on the incremental reconcile path.
    final topNIds = await _isar.episodes
        .where()
        .podcastIdEqualToAnyGuid(podcastId)
        .sortByPublishedAtDesc()
        .thenByGuidDesc()
        .limit(limit)
        .idProperty()
        .findAll();

    return topNIds.contains(episode.id);
  }

  /// Ensures the station contains exactly the correct top-N episodes for a
  /// single podcast. Evicts episodes that fell outside the top N and
  /// backfills replacements that should now be included.
  Future<void> _syncPodcastTopN(
    int stationId,
    Station station,
    StationPodcast sp,
    int limit, {
    DateTime? now,
  }) async {
    // Determine the top N episodes (same ordering as reconcileFull).
    final topN = await _isar.episodes
        .where()
        .podcastIdEqualToAnyGuid(sp.podcastId)
        .sortByPublishedAtDesc()
        .thenByGuidDesc()
        .limit(limit)
        .findAll();
    final topNIds = topN.map((e) => e.id).toSet();

    // Top-N episodes that pass the attribute filters, whether or not the
    // station holds them yet.
    final effectiveNow = now ?? DateTime.now();
    final histories = await _historiesFor(station, topN);
    final matchingTopN = <Episode>[];
    for (final ep in topN) {
      if (await _matchesConditions(
        ep,
        station,
        now: effectiveNow,
        history: histories[ep.id],
      )) {
        matchingTopN.add(ep);
      }
    }

    await _isar.writeTxn(() async {
      // Diff against the station's rows read inside the write, so an
      // overlapping pass that already backfilled cannot make this one insert
      // the same rows again.
      // TODO(perf): denormalize podcastId onto StationEpisode to query directly.
      final stationEntries = await _isar.stationEpisodes
          .filter()
          .stationIdEqualTo(stationId)
          .findAll();
      // Build a set of episode IDs belonging to this podcast via a lightweight
      // ID-only query, then filter station entries by membership.
      final podcastEpisodeIds = await _isar.episodes
          .where()
          .podcastIdEqualToAnyGuid(sp.podcastId)
          .idProperty()
          .findAll();
      final podcastIdSet = podcastEpisodeIds.toSet();
      final podcastEntries = stationEntries
          .where((e) => podcastIdSet.contains(e.episodeId))
          .toList();
      final currentEpisodeIds = podcastEntries.map((e) => e.episodeId).toSet();

      // Evict entries no longer in the top N.
      final toEvict = podcastEntries
          .where((e) => !topNIds.contains(e.episodeId))
          .map((e) => e.id)
          .toList();

      // Backfill episodes in top N that are not yet in the station.
      final toBackfill = [
        for (final ep in matchingTopN)
          if (!currentEpisodeIds.contains(ep.id))
            StationEpisode()
              ..stationId = stationId
              ..episodeId = ep.id
              ..sortKey = ep.publishedAt
              ..podcastSortKey = sp.sortOrder,
      ];

      if (toEvict.isNotEmpty) {
        await _isar.stationEpisodes.deleteAll(toEvict);
      }
      if (toBackfill.isNotEmpty) {
        await _isar.stationEpisodes.putAll(toBackfill);
      }
    });
  }

  /// Evaluates whether an episode matches all station attribute filter
  /// conditions (hideCompleted, filterDownloaded, filterFavorited,
  /// durationFilter, publishedWithinDays). Count-based limiting is handled
  /// separately.
  ///
  /// [now] should be captured once per reconciliation pass to ensure
  /// consistent filtering across all episodes within the same pass.
  /// [history] is the episode's playback history from [_historiesFor].
  Future<bool> _matchesConditions(
    Episode episode,
    Station station, {
    required DateTime now,
    required PlaybackHistory? history,
  }) async {
    if (station.hideCompleted && history?.completedAt != null) {
      return false;
    }
    if (station.filterDownloaded && !await _isDownloaded(episode.id)) {
      return false;
    }
    if (station.filterFavorited &&
        !await EpisodeUserStateAccess(_isar).isFavorited(episode)) {
      return false;
    }
    if (station.durationFilter != null) {
      final length = episode.lengthWith(history?.measuredDuration);
      if (!_matchesDuration(length, station.durationFilter!)) return false;
    }
    // Backward compatibility: honor legacy publishedWithinDays for stations
    // created before the v2 count-based limiting migration.
    if (station.publishedWithinDays != null) {
      final cutoff = now.subtract(Duration(days: station.publishedWithinDays!));
      final publishedAt = episode.publishedAt;
      if (publishedAt == null || publishedAt.isBefore(cutoff)) return false;
    }
    return true;
  }

  /// The playback histories [_matchesConditions] reads for [episodes], in
  /// a fixed number of queries; empty when [station] filters on neither
  /// played state nor length. A read per episode made a full pass over a
  /// podcast with thousands of episodes slow.
  Future<Map<int, PlaybackHistory>> _historiesFor(
    Station station,
    List<Episode> episodes,
  ) async {
    if (!station.hideCompleted && station.durationFilter == null) {
      return const {};
    }
    return PlaybackHistoryLocalDatasource(
      _isar,
    ).getByEpisodeIds([for (final e in episodes) e.id]);
  }

  Future<bool> _isDownloaded(int episodeId) async {
    final task = await _isar.downloadTasks
        .filter()
        .episodeIdEqualTo(episodeId)
        .findFirst();
    if (task == null) return false;
    return task.downloadStatus == const DownloadStatus.completed();
  }

  /// [length] is the one the episode's rows show: measured once a play has
  /// measured it, else the feed's (issue #846), so the filter agrees with
  /// what the listener sees.
  bool _matchesDuration(Duration? length, StationDurationFilter filter) {
    final durationMs = length?.inMilliseconds;
    if (durationMs == null) return false;
    final thresholdMs = filter.durationMinutes * 60 * 1000;
    return switch (filter.durationOperator) {
      'shorterThan' => durationMs < thresholdMs,
      'longerThan' => thresholdMs < durationMs,
      _ => false,
    };
  }
}
