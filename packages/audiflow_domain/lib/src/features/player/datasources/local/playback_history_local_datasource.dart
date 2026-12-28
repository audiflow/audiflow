import 'dart:async';

import 'package:isar_community/isar.dart';

import '../../../feed/models/episode.dart';
import '../../../user_state/models/episode_user_state.dart';
import '../../../user_state/services/episode_user_state_access.dart';
import '../../models/playback_history.dart';
import '../../../user_state/services/user_state_store.dart';
import '../../../user_state/services/watch_query.dart';

/// Local datasource for playback history operations using Isar.
///
/// Playback state lives in [EpisodeUserState], keyed by the episode's
/// stable key; an episode not keyed yet still uses the pre-sync
/// [PlaybackHistory] rows (#838). This class keeps speaking
/// [PlaybackHistory] by local episode id, so callers did not change; see
/// [EpisodeUserStateAccess] for the mapping.
class PlaybackHistoryLocalDatasource {
  PlaybackHistoryLocalDatasource(this._isar);

  final Isar _isar;

  /// How far a newly measured duration may stray from the stored one and
  /// still be ignored. Players re-estimate the length of some files by a
  /// few hundred milliseconds while they play; rewriting it each save
  /// would stamp and sync a change nobody can see.
  static const durationToleranceMs = 2000;

  /// User state writes go through the store; see [UserStateStore].
  late final _store = UserStateStore(_isar);
  late final _access = EpisodeUserStateAccess(_isar);

  /// Returns playback history for an episode, or null if not found.
  Future<PlaybackHistory?> getByEpisodeId(int episodeId) {
    return _access.history(episodeId);
  }

  /// Watches playback history for an episode, emitting null until the
  /// first play. Emits the current value immediately, then after writes
  /// that change it.
  Stream<PlaybackHistory?> watchByEpisodeId(int episodeId) {
    return watchQuery<PlaybackHistory?>(
      triggers: [
        // An episode not keyed yet still writes its pre-sync row (#838).
        _isar.playbackHistorys.where().episodeIdEqualTo(episodeId).watchLazy(),
        // The episode's key is not known synchronously, so any state write
        // re-reads; [watchQuery] drops the unchanged results.
        _isar.episodeUserStates.watchLazy(),
        // Keying the episode can switch it to keyed state already stored.
        _isar.episodes.where().idEqualTo(episodeId).watchLazy(),
      ],
      load: () => getByEpisodeId(episodeId),
      same: (a, b) => a == null || b == null ? a == b : sameHistory(a, b),
    );
  }

  /// Upserts playback history (insert or update on conflict).
  Future<void> upsert(PlaybackHistory history) async {
    await _store.write((txn) async {
      final slot = await _access.loadSlot(history.episodeId);
      await _access.saveHistory(slot, history, txn);
    });
  }

  /// Updates playback position, lastPlayedAt, and accumulated listen time.
  ///
  /// [listenedDeltaMs] and [realtimeDeltaMs] are incremental durations to
  /// add to the running totals. Pass 0 when no accumulation is needed
  /// (e.g. first save of a session).
  ///
  /// Atomic read-then-write inside a single transaction to
  /// prevent unique index violations from concurrent calls.
  Future<void> updateProgress({
    required int episodeId,
    required int positionMs,
    int? durationMs,
    int listenedDeltaMs = 0,
    int realtimeDeltaMs = 0,
  }) async {
    final now = DateTime.now();
    await _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;

      if (existing == null) {
        final history = PlaybackHistory()
          ..episodeId = episodeId
          ..positionMs = positionMs
          ..durationMs = durationMs
          ..firstPlayedAt = now
          ..lastPlayedAt = now
          ..playCount = 1
          ..totalListenedMs = listenedDeltaMs
          ..totalRealtimeMs = realtimeDeltaMs;
        await _access.saveHistory(slot, history, txn);
      } else {
        existing.positionMs = positionMs;
        if (durationMs != null &&
            !_withinTolerance(existing.durationMs, durationMs)) {
          existing.durationMs = durationMs;
        }
        existing.firstPlayedAt ??= now;
        existing.lastPlayedAt = now;
        existing.totalListenedMs = existing.totalListenedMs + listenedDeltaMs;
        existing.totalRealtimeMs = existing.totalRealtimeMs + realtimeDeltaMs;
        await _access.saveHistory(slot, existing, txn);
      }
    });
  }

  static bool _withinTolerance(int? storedMs, int measuredMs) {
    if (storedMs == null || storedMs <= 0) return false;
    return (measuredMs - storedMs).abs() < durationToleranceMs;
  }

  /// Marks an episode as played by the listener.
  ///
  /// Counts a completion only when the episode was not played: marking a
  /// played episode, also one being replayed, ends the replay without
  /// counting one.
  Future<void> markCompleted(int episodeId) =>
      _markCompleted(episodeId, skipPlayed: false);

  /// Marks an episode as played unless it already is, for bulk marking:
  /// a played episode, also one being replayed, is left as it is. Returns
  /// whether the episode changed.
  Future<bool> markCompletedUnlessPlayed(int episodeId) =>
      _markCompleted(episodeId, skipPlayed: true);

  /// Atomic read-then-write inside a single transaction.
  Future<bool> _markCompleted(int episodeId, {required bool skipPlayed}) async {
    final now = DateTime.now();
    return _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;
      if (existing == null) {
        await _access.saveHistory(slot, _firstCompletion(episodeId, now), txn);
        return true;
      }
      if (existing.isPlayed && skipPlayed) return false;
      if (!existing.isPlayed) {
        existing.completedCount = existing.completedCount + 1;
      }
      _closeListen(existing, now);
      await _access.saveHistory(slot, existing, txn);
      return true;
    });
  }

  /// Finishes the current listen at the completion threshold. Returns
  /// false, changing nothing, when the listen is already finished.
  ///
  /// A first listen and a replay started from the beginning count a
  /// completion; a replay reopened by a rewind does not.
  ///
  /// Atomic read-then-write inside a single transaction.
  Future<bool> finishListen(int episodeId) async {
    final now = DateTime.now();
    return _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;
      if (existing == null) {
        await _access.saveHistory(slot, _firstCompletion(episodeId, now), txn);
        return true;
      }
      if (existing.isListenFinished) return false;
      if (!existing.isPlayed || existing.isReplayFromStart) {
        existing.completedCount = existing.completedCount + 1;
      }
      _closeListen(existing, now);
      await _access.saveHistory(slot, existing, txn);
      return true;
    });
  }

  PlaybackHistory _firstCompletion(int episodeId, DateTime now) =>
      PlaybackHistory()
        ..episodeId = episodeId
        ..firstPlayedAt = now
        ..completedAt = now
        ..lastPlayedAt = now
        ..completedCount = 1;

  void _closeListen(PlaybackHistory history, DateTime now) {
    history
      ..firstPlayedAt ??= now
      ..lastPlayedAt = now
      ..completedAt = now
      ..isReplaying = false
      ..isReplayFromStart = false;
  }

  /// Marks an episode as unplayed (removes completedAt and ends any replay).
  Future<void> markIncomplete(int episodeId) async {
    await _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;
      if (existing == null) return;

      existing
        ..completedAt = null
        ..isReplaying = false
        ..isReplayFromStart = false;
      await _access.saveHistory(slot, existing, txn);
    });
  }

  /// Opens a replay of a played episode at [positionMs]. [fromStart]
  /// tells whether the replay starts from the beginning, which makes it
  /// count a completion when it finishes.
  ///
  /// Keeps the played status and makes the new listen resumable. Taking
  /// an open replay back to the beginning makes it count; otherwise does
  /// nothing unless the episode's last listen is finished.
  ///
  /// Atomic read-then-write inside a single transaction.
  Future<void> startReplay(
    int episodeId, {
    required int positionMs,
    required bool fromStart,
  }) async {
    await _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;
      if (existing == null || !existing.isPlayed) return;

      if (existing.isReplaying) {
        if (!fromStart || existing.isReplayFromStart) return;
        existing.isReplayFromStart = true;
      } else {
        existing
          ..isReplaying = true
          ..isReplayFromStart = fromStart
          // The previous listen's position (usually the end) is not where
          // the replay resumes.
          ..positionMs = positionMs
          ..lastPlayedAt = DateTime.now();
      }
      await _access.saveHistory(slot, existing, txn);
    });
  }

  /// Increments play count (called when starting from beginning).
  Future<void> incrementPlayCount(int episodeId) async {
    await _store.write((txn) async {
      final slot = await _access.loadSlot(episodeId);
      final existing = slot.history;
      if (existing == null) return;

      existing.playCount = existing.playCount + 1;
      await _access.saveHistory(slot, existing, txn);
    });
  }

  /// Returns the most recently played in-progress episode, or null.
  Future<PlaybackHistory?> getLastPlayed() async {
    final results = await getInProgress(limit: 1);
    return results.isEmpty ? null : results.first;
  }

  /// Returns episodes whose listen finished at or before [time], replays
  /// excluded.
  Future<List<PlaybackHistory>> getFinishedBefore(DateTime time) =>
      _isar.txn(() => _finishedBefore(time));

  Future<List<PlaybackHistory>> _finishedBefore(DateTime time) async {
    final states = await _isar.episodeUserStates
        .filter()
        .hasPlaybackEqualTo(true)
        .and()
        // Isar sorts null below every date, so LessThan alone would match
        // episodes that were never finished.
        .completedAtIsNotNull()
        .and()
        .completedAtLessThan(time, include: true)
        .and()
        .isReplayingEqualTo(false)
        .findAll();
    // Episodes not keyed yet still keep their state in pre-sync rows
    // (#838).
    final legacy = [
      for (final h in await _access.unkeyedLegacy())
        if (h.completedAt case final at?
            when h.isListenFinished && !time.isBefore(at))
          h,
    ];
    return [...await _access.resolve(states), ...legacy];
  }

  /// Returns episodes that are in progress: started, and their current
  /// listen not finished. Replays of played episodes are included.
  ///
  /// Ordered by lastPlayedAt descending, limited to [limit] items.
  ///
  /// Reads in one read transaction, so every page and the resolution see
  /// the same snapshot and a write in between cannot shift rows across
  /// pages.
  Future<List<PlaybackHistory>> getInProgress({int limit = 10}) =>
      _isar.txn(() => _inProgress(limit));

  Future<List<PlaybackHistory>> _inProgress(int limit) async {
    // Episodes not keyed yet still keep their state in pre-sync rows
    // (#838); there are none once every podcast is keyed.
    final legacy = [
      for (final h in await _access.unkeyedLegacy())
        if (h.isInProgress) h,
    ]..sort(_byLastPlayedDesc);
    // Mirrors [PlaybackHistoryStatus.isInProgress]. Read newest first in
    // pages, since rows whose episode is missing are dropped only after
    // resolving; reading stops once [limit] visible rows are known.
    final pageSize = limit < 10 ? 20 : limit * 2;
    final rows = <EpisodeUserState>[];
    while (true) {
      final page = await _isar.episodeUserStates
          .filter()
          .hasPlaybackEqualTo(true)
          .and()
          .positionMsGreaterThan(0)
          .and()
          .group((q) => q.completedAtIsNull().or().isReplayingEqualTo(true))
          .sortByLastPlayedAtDesc()
          .offset(rows.length)
          .limit(pageSize)
          .findAll();
      rows.addAll(page);
      final resolved = _mergeNewestFirst(await _access.resolve(rows), legacy);
      if (page.length < pageSize) return resolved.take(limit).toList();
      // A pre-sync row can be older than state rows not read yet, so only
      // rows newer than the last one read are known to be among the newest.
      if (limit <= _settledCount(resolved, rows.last.lastPlayedAt)) {
        return resolved.take(limit).toList();
      }
    }
  }

  /// Newest first, null last; ties by episode id so the order is stable.
  static int _byLastPlayedDesc(PlaybackHistory a, PlaybackHistory b) {
    if (_isNewer(a.lastPlayedAt, b.lastPlayedAt)) return -1;
    if (_isNewer(b.lastPlayedAt, a.lastPlayedAt)) return 1;
    return a.episodeId.compareTo(b.episodeId);
  }

  /// Merges two lists sorted by lastPlayedAt descending (null last),
  /// keeping [first] ahead on ties so state rows keep their query order.
  static List<PlaybackHistory> _mergeNewestFirst(
    List<PlaybackHistory> first,
    List<PlaybackHistory> second,
  ) {
    if (second.isEmpty) return first;
    final merged = <PlaybackHistory>[];
    var i = 0;
    var j = 0;
    while (i < first.length && j < second.length) {
      if (_isNewer(second[j].lastPlayedAt, first[i].lastPlayedAt)) {
        merged.add(second[j++]);
      } else {
        merged.add(first[i++]);
      }
    }
    merged
      ..addAll(first.skip(i))
      ..addAll(second.skip(j));
    return merged;
  }

  /// How many of [sorted] are newer than [frontier], the lastPlayedAt of
  /// the last state row read: no unread row can come before them.
  static int _settledCount(List<PlaybackHistory> sorted, DateTime? frontier) =>
      sorted.where((h) => _isNewer(h.lastPlayedAt, frontier)).length;

  /// Whether [a] sorts before [b] newest first, null being the oldest.
  static bool _isNewer(DateTime? a, DateTime? b) {
    if (a == null) return false;
    if (b == null) return true;
    return b.isBefore(a);
  }

  /// Watches episodes that are in progress.
  Stream<List<PlaybackHistory>> watchInProgress({int limit = 10}) {
    return watchQuery<List<PlaybackHistory>>(
      triggers: [
        // An episode not keyed yet still writes its pre-sync row (#838).
        _isar.playbackHistorys.watchLazy(),
        _isar.episodeUserStates.watchLazy(),
        // Keyed state shows only once its episode is in the catalog, so a
        // feed bringing the episode back changes the result too.
        _isar.episodes.watchLazy(),
      ],
      load: () => getInProgress(limit: limit),
      same: (a, b) =>
          a.length == b.length &&
          [
            for (var i = 0; i < a.length; i++) sameHistory(a[i], b[i]),
          ].every((same) => same),
    );
  }

  /// Returns true if the episode is played (see [PlaybackHistoryStatus]).
  Future<bool> isCompleted(int episodeId) async {
    final history = await getByEpisodeId(episodeId);
    return history?.completedAt != null;
  }

  /// Returns all playback histories for episodes in a podcast.
  ///
  /// Queries episodes by podcastId first, then fetches their histories.
  Future<Map<int, PlaybackHistory>> getByPodcastId(int podcastId) =>
      _isar.txn(() => _byPodcastId(podcastId));

  Future<Map<int, PlaybackHistory>> _byPodcastId(int podcastId) async {
    final episodes = await _isar.episodes
        .filter()
        .podcastIdEqualTo(podcastId)
        .findAll();
    return _byEpisodes(episodes);
  }

  /// Returns the playback histories of [episodeIds], keyed by episode id;
  /// episodes never played are absent.
  ///
  /// Reads in a fixed number of queries however many ids are given:
  /// [getByEpisodeId] per episode costs two round trips each, which a
  /// series of a few thousand episodes turns into a multi-second load.
  Future<Map<int, PlaybackHistory>> getByEpisodeIds(List<int> episodeIds) {
    if (episodeIds.isEmpty) return Future.value({});
    return _isar.txn(() async {
      final episodes = await _isar.episodes.getAll(episodeIds);
      return _byEpisodes([...episodes.nonNulls]);
    });
  }

  Future<Map<int, PlaybackHistory>> _byEpisodes(List<Episode> episodes) async {
    if (episodes.isEmpty) return {};

    final keys = {for (final e in episodes) ?e.episodeKey}.toList();
    final byKey = {
      for (final s in await _isar.episodeUserStates.getAllByEpisodeKey(keys))
        if (s != null && s.hasPlayback) s.episodeKey: s,
    };
    // Episodes not keyed yet still keep their state in pre-sync rows
    // (#838).
    final unkeyed = [
      for (final e in episodes)
        if (e.episodeKey == null) e.id,
    ];
    final legacy = unkeyed.isEmpty
        ? const <PlaybackHistory>[]
        : await _isar.playbackHistorys.getAllByEpisodeId(unkeyed);
    // Projected onto every requested episode, not one per key: two
    // catalog rows can share a key (the same show subscribed through two
    // feed URLs), and each caller asked about its own id, as
    // [getByEpisodeId] answers it.
    return {
      for (final e in episodes)
        if (byKey[e.episodeKey] case final state?)
          e.id: historyFromState(state, e.id),
      for (final h in legacy.nonNulls) h.episodeId: h,
    };
  }
}
