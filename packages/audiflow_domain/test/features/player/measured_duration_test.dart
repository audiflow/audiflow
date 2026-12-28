import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../helpers/isar_test_helper.dart';

/// The episode's real length, once the player measured it, is the length
/// the lists show (issue #842): the feed's itunes:duration is often off.
///
/// Exercised end to end through the history service, repository and Isar
/// store, then through a feed refresh and a restart.
void main() {
  const episodeId = 1;
  // The feed declares 9:43; the audio file is 11:24 long.
  const feedDuration = Duration(minutes: 9, seconds: 43);
  const realDuration = Duration(minutes: 11, seconds: 24);
  const schemas = <CollectionSchema<dynamic>>[PlaybackHistorySchema];

  late Isar isar;
  late DateTime now;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    isar = await openTestIsar(schemas);
    await putKeyedEpisodesForTest(isar, [episodeId]);
    await isar.writeTxn(() async {
      final episode = await isar.episodes.get(episodeId);
      await isar.episodes.put(
        episode!..durationMs = feedDuration.inMilliseconds,
      );
    });
    now = DateTime(2026, 12, 28, 9);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  PlaybackHistoryService serviceOver(Isar store) => PlaybackHistoryService(
    PlaybackHistoryRepositoryImpl(
      datasource: PlaybackHistoryLocalDatasource(store),
    ),
    getCompletionThreshold: () => 0.95,
    clock: () => now,
  );

  /// Reports a progress tick at [position] with the [duration] the player
  /// resolved for the file.
  Future<void> tick(
    PlaybackHistoryService service,
    Duration position, {
    Duration duration = realDuration,
  }) {
    now = now.add(const Duration(seconds: 30));
    return service.onProgressUpdate(
      episodeId,
      PlaybackProgress(
        position: position,
        duration: duration,
        bufferedPosition: position,
      ),
    );
  }

  /// What a list row reads for the episode.
  Future<EpisodeWithProgress> listRow(Isar store) async {
    final episode = await store.episodes.get(episodeId);
    final histories = await PlaybackHistoryRepositoryImpl(
      datasource: PlaybackHistoryLocalDatasource(store),
    ).getByEpisodeIds([episodeId]);
    return EpisodeWithProgress(
      episode: episode!,
      history: histories[episodeId],
    );
  }

  /// Plays the episode to 30 s, so the player has measured the file.
  Future<void> playBriefly() async {
    final service = serviceOver(isar);
    await service.onPlaybackStarted(episodeId, 0);
    await tick(service, const Duration(seconds: 30));
  }

  test('the list uses the duration the player measured', () async {
    await playBriefly();

    final row = await listRow(isar);
    check(row.duration).equals(realDuration);
    check(
      row.remainingDuration,
    ).equals(realDuration - const Duration(seconds: 30));
  });

  test('a feed refresh keeps the measured duration', () async {
    await playBriefly();

    final stored = await isar.episodes.get(episodeId);
    await EpisodeLocalDatasource(isar).upsertAll([
      Episode()
        ..podcastId = stored!.podcastId
        ..guid = stored.guid
        ..title = stored.title
        ..audioUrl = stored.audioUrl
        ..durationMs = feedDuration.inMilliseconds,
    ]);

    final row = await listRow(isar);
    check(row.episode.durationMs).equals(feedDuration.inMilliseconds);
    check(row.duration).equals(realDuration);
  });

  test('a restart keeps the measured duration', () async {
    await playBriefly();

    isar = await reopenTestIsar(isar, schemas);

    check((await listRow(isar)).duration).equals(realDuration);
  });

  test(
    'ignores a measured duration within two seconds of the stored one',
    () async {
      await playBriefly();
      final service = serviceOver(isar);

      await tick(
        service,
        const Duration(seconds: 60),
        duration: realDuration + const Duration(milliseconds: 1500),
      );

      check((await listRow(isar)).duration).equals(realDuration);
    },
  );

  test('stores a measured duration that differs by more', () async {
    await playBriefly();
    final service = serviceOver(isar);
    final longer = realDuration + const Duration(seconds: 5);

    await tick(service, const Duration(seconds: 60), duration: longer);

    check((await listRow(isar)).duration).equals(longer);
  });
}
