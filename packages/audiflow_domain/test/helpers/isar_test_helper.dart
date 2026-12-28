import 'dart:io';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:isar_community/isar.dart';

/// Opens an Isar instance in a system temp directory to avoid
/// leftover `.isar-lck` files in the project root.
///
/// The collections the user state path touches are always included:
/// `UserStateStore` keeps its clock in [SyncMeta], and user state readers
/// resolve episodes and podcasts, and the data migrations read the
/// pre-sync rows.
Future<Isar> openTestIsar(List<CollectionSchema<dynamic>> schemas) async {
  final dir = await Directory.systemTemp.createTemp('audiflow_isar_test_');
  return _openTestIsarAt(
    schemas,
    directory: dir.path,
    name: 'test_${DateTime.now().microsecondsSinceEpoch}',
  );
}

/// Closes [isar] and opens its store again, as an app restart does, so a
/// test can check what survives on disk rather than in memory.
Future<Isar> reopenTestIsar(
  Isar isar,
  List<CollectionSchema<dynamic>> schemas,
) async {
  final directory = isar.directory;
  if (directory == null) throw StateError('test Isar has no directory');
  final name = isar.name;
  await isar.close();
  return _openTestIsarAt(schemas, directory: directory, name: name);
}

Future<Isar> _openTestIsarAt(
  List<CollectionSchema<dynamic>> schemas, {
  required String directory,
  required String name,
}) {
  return Isar.open(
    {
      ...schemas,
      SyncMetaSchema,
      EpisodeUserStateSchema,
      EpisodeSchema,
      SubscriptionSchema,
      PlaybackHistorySchema,
      PodcastUserStateSchema,
      StationStateSchema,
      StationMemberSchema,
      SyncedSettingSchema,
      OutboxOpSchema,
      OpaqueFieldSchema,
      SyncKeyAliasSchema,
      StationSchema,
      StationPodcastSchema,
      QueueItemSchema,
      PodcastViewPreferenceSchema,
      PodcastAudioPreferenceSchema,
      PodcastParentalFlagsSchema,
      SmartPlaylistUserPreferenceSchema,
      SmartPlaylistGroupUserPreferenceSchema,
    }.toList(),
    directory: directory,
    name: name,
  );
}

/// Gives every subscription and episode without a stable key one, as a
/// feed parse does. User state is kept only for keyed podcasts and
/// episodes, so tests that write it key their catalog first.
Future<void> keyCatalogForTest(Isar isar) async {
  await isar.writeTxn(() async {
    final subs = await isar.subscriptions.where().findAll();
    final keys = <int, String>{};
    for (final sub in subs) {
      final key = sub.podcastKey ??= podcastKeyFor(feedUrl: sub.feedUrl);
      keys[sub.id] = key;
    }
    await isar.subscriptions.putAll(subs);
    final episodes = await isar.episodes.filter().episodeKeyIsNull().findAll();
    for (final episode in episodes) {
      final podcastKey = keys[episode.podcastId];
      if (podcastKey == null) continue;
      episode.episodeKey = episodeKeyFor(podcastKey, episode.guid);
    }
    await isar.episodes.putAll(episodes);
  });
}

/// Records [history] for its episode the way the app does, in keyed state,
/// keying the episode first (with a podcast row when it has none).
Future<void> putPlaybackForTest(Isar isar, PlaybackHistory history) async {
  await _keyEpisodeForTest(isar, history.episodeId);
  await PlaybackHistoryLocalDatasource(isar).upsert(history);
}

/// Sets whether [episodeId] is a favorite the way the app does, in keyed
/// state, keying the episode first (with a podcast row when it has none).
Future<void> setFavoriteForTest(
  Isar isar,
  int episodeId, {
  bool favorited = true,
}) async {
  await _keyEpisodeForTest(isar, episodeId);
  await UserStateStore(isar).write((txn) async {
    final episode = await isar.episodes.get(episodeId);
    await EpisodeUserStateAccess(
      isar,
    ).saveFavorite(episode!, favorited ? DateTime(2026) : null, txn);
  });
}

Future<void> _keyEpisodeForTest(Isar isar, int episodeId) async {
  await isar.writeTxn(() async {
    final episode = await isar.episodes.get(episodeId);
    if (episode == null) throw StateError('no episode $episodeId');
    final podcastId = episode.podcastId;
    if (await isar.subscriptions.get(podcastId) != null) return;
    await isar.subscriptions.put(
      Subscription()
        ..id = podcastId
        ..itunesId = 'podcast-$podcastId'
        ..feedUrl = 'https://example.com/podcast-$podcastId.xml'
        ..title = 'Podcast $podcastId'
        ..artistName = 'Artist'
        ..subscribedAt = DateTime(2026),
    );
  });
  await keyCatalogForTest(isar);
}

/// Puts a keyed podcast under each of [podcastIds], for tests that address
/// per-podcast preferences by podcast id alone.
Future<void> putKeyedPodcastsForTest(Isar isar, List<int> podcastIds) async {
  await isar.writeTxn(
    () => isar.subscriptions.putAll([
      for (final id in podcastIds)
        Subscription()
          ..id = id
          ..itunesId = 'podcast-$id'
          ..feedUrl = 'https://example.com/podcast-$id.xml'
          ..title = 'Podcast $id'
          ..artistName = 'Artist'
          ..subscribedAt = DateTime(2026),
    ]),
  );
  await keyCatalogForTest(isar);
}

/// Puts one keyed podcast with a keyed episode under each of [episodeIds],
/// for tests that address playback state by episode id alone.
Future<void> putKeyedEpisodesForTest(Isar isar, List<int> episodeIds) async {
  await isar.writeTxn(() async {
    final podcastId = await isar.subscriptions.put(
      Subscription()
        ..itunesId = 'keyed-podcast'
        ..feedUrl = 'https://example.com/keyed.xml'
        ..title = 'Keyed Podcast'
        ..artistName = 'Artist'
        ..subscribedAt = DateTime(2026),
    );
    await isar.episodes.putAll([
      for (final id in episodeIds)
        Episode()
          ..id = id
          ..podcastId = podcastId
          ..guid = 'keyed-ep-$id'
          ..title = 'Episode $id'
          ..audioUrl = 'https://example.com/keyed-$id.mp3',
    ]);
  });
  await keyCatalogForTest(isar);
}
