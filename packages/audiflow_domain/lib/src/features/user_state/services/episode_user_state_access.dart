import 'package:isar_community/isar.dart';

import '../../feed/models/episode.dart';
import '../../player/models/playback_history.dart';
import '../../subscription/models/subscriptions.dart';
import '../models/episode_user_state.dart';
import '../sync/user_state_fields.dart';
import 'user_state_store.dart';

/// Reads and writes [EpisodeUserState] in the shape of the models callers
/// already use (`PlaybackHistory` by local episode id, favorites).
///
/// A keyed episode keeps playback state and favorites only in its row. An
/// episode without a stable key (its podcast not parsed since keys were
/// introduced, as right after updating straight from 2.3) has no row yet,
/// so it still reads and writes the pre-sync storage (`PlaybackHistory`,
/// `Episode.isFavorited`) as 2.4 did; the feed parse that keys it copies
/// that storage into its row ([copyLegacy]), so nothing done before then
/// is lost. #838 removes this path with the storage.
class EpisodeUserStateAccess {
  EpisodeUserStateAccess(this._isar);

  final Isar _isar;

  /// The playback history of [episodeId], or null before the first play.
  Future<PlaybackHistory?> history(int episodeId) async {
    final slot = await loadSlot(episodeId);
    return slot.history;
  }

  /// Whether [episode] is a favorite.
  Future<bool> isFavorited(Episode episode) async {
    final key = episode.episodeKey;
    // Pre-sync storage until the episode is keyed (#838).
    if (key == null) return episode.isFavorited;
    final state = await _isar.episodeUserStates.getByEpisodeKey(key);
    return state?.favoritedAt != null;
  }

  /// Reads everything a playback write needs about [episodeId].
  Future<PlaybackSlot> loadSlot(int episodeId) async {
    final episode = await _isar.episodes.get(episodeId);
    final key = episode?.episodeKey;
    if (key == null) {
      // Pre-sync storage until the episode is keyed (#838).
      final legacy = await _isar.playbackHistorys.getByEpisodeId(episodeId);
      return PlaybackSlot._(
        episodeId: episodeId,
        episode: episode,
        state: null,
        legacyId: legacy?.id,
        history: legacy,
      );
    }
    final state = await _isar.episodeUserStates.getByEpisodeKey(key);
    return PlaybackSlot._(
      episodeId: episodeId,
      episode: episode,
      state: state,
      legacyId: null,
      history: state != null && state.hasPlayback
          ? historyFromState(state, episodeId)
          : null,
    );
  }

  /// Writes [history] as the playback state of [slot]'s episode: to its
  /// row, or to the pre-sync storage while it has no stable key.
  ///
  /// Must run inside [UserStateStore.write].
  Future<void> saveHistory(
    PlaybackSlot slot,
    PlaybackHistory history,
    UserStateTxn txn,
  ) async {
    history.episodeId = slot.episodeId;
    if (slot.episode?.episodeKey == null) {
      // Kept for the copy at keying time, so a change made before the
      // first feed parse is not lost (#838).
      history.id = slot.legacyId ?? Isar.autoIncrement;
      await _isar.playbackHistorys.put(history);
      return;
    }
    final state = slot.state ?? await _newState(slot.episode);
    if (state == null) return;
    applyHistory(state, history, txn);
    await _putState(state, txn);
  }

  /// Writes the favorite of [episode]: [favoritedAt] is when it was
  /// favorited, or null when it is not. Writes the pre-sync fields of
  /// [episode] while it has no stable key. Returns false, writing nothing,
  /// only when a keyed episode's podcast row is gone. Must run inside
  /// [UserStateStore.write].
  Future<bool> saveFavorite(
    Episode episode,
    DateTime? favoritedAt,
    UserStateTxn txn,
  ) async {
    final key = episode.episodeKey;
    if (key == null) {
      // Kept for the copy at keying time, so a change made before the
      // first feed parse is not lost (#838).
      episode
        ..isFavorited = favoritedAt != null
        ..favoritedAt = favoritedAt;
      await _isar.episodes.put(episode);
      return true;
    }
    final state =
        await _isar.episodeUserStates.getByEpisodeKey(key) ??
        await _newState(episode);
    if (state == null) return false;
    applyFavorite(state, favoritedAt, txn);
    await _putState(state, txn);
    return true;
  }

  /// Copies the pre-sync user state of [episode] (`PlaybackHistory`,
  /// `Episode.isFavorited`) into its new row unless that row already has
  /// it. Idempotent; must run inside [UserStateStore.write].
  ///
  /// Runs for existing data at launch (the backfill migration) and for an
  /// episode the moment it gets its key, so an install that skipped 2.4
  /// keeps its history, including changes made before that first feed
  /// parse. Goes with the storage in #838.
  Future<void> copyLegacy(Episode episode, UserStateTxn txn) async {
    final key = episode.episodeKey;
    if (key == null) return;
    final legacy = await _isar.playbackHistorys.getByEpisodeId(episode.id);
    final wantsFavorite = episode.isFavorited;
    if (legacy == null && !wantsFavorite) return;
    var state = await _isar.episodeUserStates.getByEpisodeKey(key);
    final needsHistory = legacy != null && !(state?.hasPlayback ?? false);
    final needsFavorite = wantsFavorite && (state?.favoritedAtHlc ?? 0) == 0;
    if (!needsHistory && !needsFavorite) return;
    state ??= await _newState(episode);
    if (state == null) return;
    if (needsHistory) applyHistory(state, legacy, txn);
    if (needsFavorite) {
      applyFavorite(state, episode.favoritedAt ?? DateTime.now(), txn);
    }
    await _putState(state, txn);
  }

  /// Resolves [states] to their catalog episodes, in the order given.
  ///
  /// Rows whose episode is not in the catalog are left out: the state is
  /// kept for when the episode arrives, but there is no local id to report
  /// it under. Callers read [states] and this resolution in one read
  /// transaction, so both see the same snapshot.
  Future<List<PlaybackHistory>> resolve(List<EpisodeUserState> states) async {
    final result = <PlaybackHistory>[];
    final covered = <int>{};
    final byKey = await _episodesByKey(states.map((s) => s.episodeKey));
    for (final state in states) {
      final episode = byKey[state.episodeKey];
      if (episode == null || !covered.add(episode.id)) continue;
      result.add(historyFromState(state, episode.id));
    }
    return result;
  }

  /// The pre-sync rows of catalog episodes without a stable key: the
  /// state such an episode still reads (#838).
  ///
  /// Starts from the unkeyed episodes rather than the rows: rows of keyed
  /// episodes stay until #838 but were copied into state rows when keyed,
  /// and once every podcast is keyed this is one empty index lookup.
  Future<List<PlaybackHistory>> unkeyedLegacy() async {
    final ids = await _isar.episodes
        .where()
        .episodeKeyIsNull()
        .idProperty()
        .findAll();
    if (ids.isEmpty) return const [];
    return [...(await _isar.playbackHistorys.getAllByEpisodeId(ids)).nonNulls];
  }

  Future<Map<String, Episode>> _episodesByKey(Iterable<String> keys) async {
    final unique = keys.toSet().toList();
    if (unique.isEmpty) return {};
    final episodes = await _isar.episodes
        .where()
        .anyOf(unique, (q, key) => q.episodeKeyEqualTo(key))
        .findAll();
    return {for (final e in episodes) ?e.episodeKey: e};
  }

  Future<EpisodeUserState?> _newState(Episode? episode) async {
    final key = episode?.episodeKey;
    if (episode == null || key == null) return null;
    final podcast = await _isar.subscriptions.get(episode.podcastId);
    final podcastKey = podcast?.podcastKey;
    // An episode is keyed only after its podcast, so this holds unless the
    // podcast row was deleted underneath; then there is nothing to key by.
    if (podcastKey == null) return null;
    return EpisodeUserState()
      ..episodeKey = key
      ..podcastKey = podcastKey
      ..locatorGuid = episode.guid
      ..locatorAudioUrl = episode.audioUrl
      ..locatorPublishedAt = episode.publishedAt;
  }

  /// Puts [state] and reports it, with this device's counters, for ops.
  Future<void> _putState(EpisodeUserState state, UserStateTxn txn) async {
    // A row made before its catalog episode (merged from another device)
    // or before M6f has none; this write sends it.
    if (state.locatorGuid == null) {
      final episode = await _isar.episodes
          .where()
          .episodeKeyEqualTo(state.episodeKey)
          .findFirst();
      if (episode != null) {
        state
          ..locatorGuid = episode.guid
          ..locatorAudioUrl = episode.audioUrl
          ..locatorPublishedAt = episode.publishedAt;
      }
    }
    await _isar.episodeUserStates.put(state);
    txn.touch(UserStateEntities.episode, state);
    for (final counters in state.counters) {
      if (counters.deviceId != txn.deviceId) continue;
      txn.touch(UserStateEntities.episodeCounter, (
        episodeKey: state.episodeKey,
        counters: counters,
      ));
    }
  }
}

/// What [EpisodeUserStateAccess.loadSlot] found for one episode.
class PlaybackSlot {
  const PlaybackSlot._({
    required this.episodeId,
    required this.episode,
    required this.state,
    required this.legacyId,
    required this.history,
  });

  final int episodeId;
  final Episode? episode;
  final EpisodeUserState? state;

  /// The pre-sync row of an episode without a stable key, rewritten in
  /// place (#838).
  final int? legacyId;

  /// The current playback history, or null before the first play.
  final PlaybackHistory? history;
}

/// The playback history [state] describes, for the episode [episodeId].
PlaybackHistory historyFromState(EpisodeUserState state, int episodeId) {
  var playCount = 0;
  var completedCount = 0;
  var listenedMs = 0;
  var realtimeMs = 0;
  for (final c in state.counters) {
    playCount += c.playCount;
    completedCount += c.completedCount;
    listenedMs += c.listenedMs;
    realtimeMs += c.realtimeMs;
  }
  return PlaybackHistory()
    ..episodeId = episodeId
    ..positionMs = state.positionMs
    ..durationMs = state.durationMs
    ..completedAt = state.completedAt
    ..isReplaying = state.isReplaying
    ..isReplayFromStart = state.isReplayFromStart
    ..firstPlayedAt = state.firstPlayedAt
    ..lastPlayedAt = state.lastPlayedAt
    ..playCount = playCount
    ..completedCount = completedCount
    ..totalListenedMs = listenedMs
    ..totalRealtimeMs = realtimeMs;
}

/// Records [history] on [state], stamping each field that changed.
///
/// Totals become growth of this device's counters: the amount [history]
/// adds over the current sum. A total that went down is ignored, since
/// counters only grow.
void applyHistory(
  EpisodeUserState state,
  PlaybackHistory history,
  UserStateTxn txn,
) {
  final stamp = txn.stamp.packed;
  if (!state.hasPlayback) {
    state
      ..hasPlayback = true
      ..hasPlaybackHlc = stamp;
  }
  if (state.positionMs != history.positionMs) {
    state
      ..positionMs = history.positionMs
      ..positionHlc = stamp;
  }
  if (state.durationMs != history.durationMs) {
    state
      ..durationMs = history.durationMs
      ..durationHlc = stamp;
  }
  if (state.completedAt != history.completedAt) {
    state
      ..completedAt = history.completedAt
      ..completedAtHlc = stamp;
  }
  if (state.isReplaying != history.isReplaying ||
      state.isReplayFromStart != history.isReplayFromStart) {
    state
      ..isReplaying = history.isReplaying
      ..isReplayFromStart = history.isReplayFromStart
      ..replayHlc = stamp;
  }
  if (state.firstPlayedAt != history.firstPlayedAt) {
    state
      ..firstPlayedAt = history.firstPlayedAt
      ..firstPlayedAtHlc = stamp;
  }
  if (state.lastPlayedAt != history.lastPlayedAt) {
    state
      ..lastPlayedAt = history.lastPlayedAt
      ..lastPlayedAtHlc = stamp;
  }

  final current = historyFromState(state, history.episodeId);
  final playDelta = history.playCount - current.playCount;
  final completedDelta = history.completedCount - current.completedCount;
  final listenedDelta = history.totalListenedMs - current.totalListenedMs;
  final realtimeDelta = history.totalRealtimeMs - current.totalRealtimeMs;
  if (playDelta <= 0 &&
      completedDelta <= 0 &&
      listenedDelta <= 0 &&
      realtimeDelta <= 0) {
    return;
  }
  // Isar hands back a fixed-length list, so the counters are rebuilt.
  final counters = [...state.counters];
  var own = counters.where((c) => c.deviceId == txn.deviceId).firstOrNull;
  if (own == null) {
    own = EpisodePlayCounters()..deviceId = txn.deviceId;
    counters.add(own);
  }
  if (0 < playDelta) own.playCount += playDelta;
  if (0 < completedDelta) own.completedCount += completedDelta;
  if (0 < listenedDelta) own.listenedMs += listenedDelta;
  if (0 < realtimeDelta) own.realtimeMs += realtimeDelta;
  state.counters = counters;
}

/// Records whether the episode is a favorite: [favoritedAt] is when it was
/// favorited, or null when it is not.
void applyFavorite(
  EpisodeUserState state,
  DateTime? favoritedAt,
  UserStateTxn txn,
) {
  if (state.favoritedAtHlc != 0 && state.favoritedAt == favoritedAt) return;
  state
    ..favoritedAt = favoritedAt
    ..favoritedAtHlc = txn.stamp.packed;
}

/// Whether two histories hold the same values, ignoring their row ids.
bool sameHistory(PlaybackHistory a, PlaybackHistory b) =>
    a.episodeId == b.episodeId &&
    a.positionMs == b.positionMs &&
    a.durationMs == b.durationMs &&
    a.completedAt == b.completedAt &&
    a.isReplaying == b.isReplaying &&
    a.isReplayFromStart == b.isReplayFromStart &&
    a.firstPlayedAt == b.firstPlayedAt &&
    a.lastPlayedAt == b.lastPlayedAt &&
    a.playCount == b.playCount &&
    a.completedCount == b.completedCount &&
    a.totalListenedMs == b.totalListenedMs &&
    a.totalRealtimeMs == b.totalRealtimeMs;
