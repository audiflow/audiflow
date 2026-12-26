import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../../helpers/isar_test_helper.dart';

/// A listen finishing in the player must take the episode out of a station
/// that hides played episodes, exercised through the history service, the
/// reconciler service, and Isar.
void main() {
  const duration = Duration(minutes: 5);

  late Isar isar;
  late PlaybackHistoryService service;
  late DateTime now;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    isar = await openTestIsar([StationEpisodeSchema, DownloadTaskSchema]);
    now = DateTime(2026, 12, 9, 10);
    service = PlaybackHistoryService(
      PlaybackHistoryRepositoryImpl(
        datasource: PlaybackHistoryLocalDatasource(isar),
      ),
      getCompletionThreshold: () => 0.95,
      reconcilerService: StationReconcilerService(isar: isar),
      clock: () => now,
    );
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  Future<int> putPodcast(String name, {bool keyed = true}) async {
    final sub = Subscription()
      ..itunesId = 'it-$name'
      ..feedUrl = 'https://example.com/$name'
      ..title = name
      ..artistName = 'Artist'
      ..subscribedAt = DateTime(2026)
      ..podcastKey = keyed ? 'pk-$name' : null;
    await isar.writeTxn(() => isar.subscriptions.put(sub));
    return sub.id;
  }

  Future<int> putEpisode(
    int podcastId,
    String guid, {
    String? audioUrl,
    String? episodeKey,
    int day = 1,
  }) async {
    final episode = Episode()
      ..podcastId = podcastId
      ..guid = guid
      ..title = guid
      ..audioUrl = audioUrl ?? 'https://example.com/$guid.mp3'
      ..episodeKey = episodeKey
      ..publishedAt = DateTime(2026, 12, day);
    await isar.writeTxn(() => isar.episodes.put(episode));
    return episode.id;
  }

  Future<int> putStation(List<int> podcastIds) async {
    final station = Station()
      ..name = 'daily'
      ..hideCompleted = true
      ..defaultEpisodeLimit = 3
      ..createdAt = DateTime(2026)
      ..updatedAt = DateTime(2026);
    await isar.writeTxn(() async {
      await isar.stations.put(station);
      for (final podcastId in podcastIds) {
        await isar.stationPodcasts.put(
          StationPodcast()
            ..stationId = station.id
            ..podcastId = podcastId
            ..addedAt = DateTime(2026),
        );
      }
    });
    await StationReconcilerService(
      isar: isar,
    ).onStationConfigChanged(station.id);
    return station.id;
  }

  Future<List<int>> stationEpisodeIds(int stationId) async {
    final entries = await isar.stationEpisodes
        .filter()
        .stationIdEqualTo(stationId)
        .findAll();
    return entries.map((e) => e.episodeId).toList()..sort();
  }

  PlaybackProgress progressAt(Duration position) => PlaybackProgress(
    position: position,
    duration: duration,
    bufferedPosition: position,
  );

  /// Plays episode [id] to the end, reporting progress the way the player
  /// does.
  Future<void> playToEnd(int id) async {
    await service.onPlaybackStarted(id, 0);
    for (final seconds in [60, 120, 180, 240, 290]) {
      now = now.add(const Duration(minutes: 1));
      await service.onProgressUpdate(
        id,
        progressAt(Duration(seconds: seconds)),
      );
    }
    await service.onPlaybackStopped(id, progressAt(duration));
  }

  for (final keyed in [true, false]) {
    // An unkeyed episode keeps no playback state until a feed parse keys
    // it, so its listen is not recorded and it stays.
    test('finished listen leaves the station only when keyed '
        '(keyed: $keyed)', () async {
      final podcastId = await putPodcast('news', keyed: keyed);
      final played = await putEpisode(
        podcastId,
        'a',
        episodeKey: keyed ? 'ek-a' : null,
      );
      final other = await putEpisode(
        podcastId,
        'b',
        episodeKey: keyed ? 'ek-b' : null,
        day: 2,
      );
      final stationId = await putStation([podcastId]);
      check(await stationEpisodeIds(stationId)).deepEquals([played, other]);

      await playToEnd(played);

      check(
        await stationEpisodeIds(stationId),
      ).deepEquals(keyed ? [other] : [played, other]);
    });
  }
}
