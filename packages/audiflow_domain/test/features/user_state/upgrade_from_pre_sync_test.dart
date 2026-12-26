import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/isar_test_helper.dart';

/// Installs that skip 2.4 and update straight from 2.3 or earlier have only
/// the pre-sync storage. Since M7 (#782) nothing writes it, so the copy
/// steps are the only way their user data reaches the user state the app
/// reads. These tests stand in for that launch: the migration steps, the
/// settings copy, and the first feed parse, which keys each podcast.
void main() {
  late Isar isar;
  late SharedPreferences prefs;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    isar = await openTestIsar(isarSchemas);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  final favoritedAt = DateTime.utc(2025, 6, 1);

  /// A database as 2.3 left it: no keys, no user state, no `SyncMeta`.
  Future<({Subscription sub, Episode played, Episode liked})> seed23() async {
    SharedPreferences.setMockInitialValues({
      SettingsKeys.playbackSpeed: 1.5,
      SettingsKeys.skipForwardSeconds: 45,
      SettingsKeys.themeMode: 'dark',
    });
    prefs = await SharedPreferences.getInstance();
    final sub = Subscription()
      ..itunesId = 'it-1'
      ..feedUrl = 'https://example.com/feed.xml'
      ..title = 'Show'
      ..artistName = 'Artist'
      ..subscribedAt = DateTime.utc(2025)
      ..autoDownload = true;
    final played = Episode()
      ..guid = 'g1'
      ..title = 'Played'
      ..audioUrl = 'https://example.com/1.mp3';
    final liked = Episode()
      ..guid = 'g2'
      ..title = 'Liked'
      ..audioUrl = 'https://example.com/2.mp3'
      ..isFavorited = true
      ..favoritedAt = favoritedAt;
    final station = Station()
      ..name = 'Morning'
      ..createdAt = DateTime.utc(2025)
      ..updatedAt = DateTime.utc(2025);
    await isar.writeTxn(() async {
      await isar.subscriptions.put(sub);
      played.podcastId = sub.id;
      liked.podcastId = sub.id;
      await isar.episodes.putAll([played, liked]);
      await isar.playbackHistorys.put(
        PlaybackHistory()
          ..episodeId = played.id
          ..positionMs = 9000
          ..durationMs = 60000
          ..playCount = 2
          ..lastPlayedAt = DateTime.utc(2025, 7),
      );
      await isar.podcastViewPreferences.put(
        PodcastViewPreference()
          ..podcastId = sub.id
          ..viewMode = 'seasons'
          ..autoPlayOrder = 'oldestFirst',
      );
      await isar.podcastAudioPreferences.put(
        PodcastAudioPreference()
          ..podcastId = sub.id
          ..speed = 1.25,
      );
      await isar.podcastParentalFlags.put(
        PodcastParentalFlags()
          ..itunesId = sub.id
          ..hideExplicitEpisodes = true,
      );
      await isar.smartPlaylistUserPreferences.put(
        SmartPlaylistUserPreference()
          ..podcastId = sub.id
          ..playlistId = 'pl'
          ..autoPlayOrder = 'newestFirst',
      );
      await isar.stations.put(station);
      await isar.stationPodcasts.put(
        StationPodcast()
          ..stationId = station.id
          ..podcastId = sub.id
          ..addedAt = DateTime.utc(2025, 2),
      );
    });
    return (sub: sub, played: played, liked: liked);
  }

  /// The launch steps that run before the first feed parse.
  Future<void> migrate() async {
    await DataMigrationRunner(isar, steps: dataMigrationSteps).run();
    await SyncedSettingsStore(
      SharedPreferencesDataSource(prefs),
      isar: isar,
    ).copyFromPreferences(prefs.getKeys());
  }

  /// What a launch of this version does with the database it finds.
  Future<void> launch(Subscription sub) async {
    await migrate();
    await SubscriptionLocalDatasource(isar).assignStableKeys(sub.id);
  }

  /// The user changes [changeAll] makes, through the app's own write paths.
  Future<void> changeAll({
    required Subscription sub,
    required Episode played,
    required Episode liked,
  }) async {
    final playback = PlaybackHistoryLocalDatasource(isar);
    await playback.updateProgress(episodeId: played.id, positionMs: 42000);
    await playback.markCompleted(liked.id);
    final favorites = EpisodeFavoriteRepositoryImpl(
      isar: isar,
      reconcilerService: StationReconcilerService(isar: isar),
    );
    await favorites.toggleFavorite(played.id);
    await favorites.toggleFavorite(liked.id);
    final playOrders = PlayOrderPreferenceLocalDatasource(isar);
    await playOrders.setPodcastPlayOrder(sub.id, 'newestFirst');
    await playOrders.setPlaylistPlayOrder(sub.id, 'pl', 'oldestFirst');
    await PodcastAudioPreferenceLocalDatasource(
      isar,
    ).upsert(sub.id, speed: 1.75, skipSilence: true, voiceBoost: false);
  }

  AppSettingsRepositoryImpl settings() =>
      AppSettingsRepositoryImpl(SharedPreferencesDataSource(prefs), isar: isar);

  test('an install from 2.3 keeps all its user data', () async {
    final (:sub, :played, :liked) = await seed23();

    await launch(sub);

    check(
      (await isar.syncMetas.get(SyncMeta.singletonId))?.schemaVersion,
    ).equals(dataMigrationSteps.last.version);

    // Listening and favorites.
    final episodes = EpisodeUserStateAccess(isar);
    final history = (await episodes.history(played.id))!;
    check(history.positionMs).equals(9000);
    check(history.playCount).equals(2);
    final keyedLiked = (await isar.episodes.get(liked.id))!;
    check(await episodes.isFavorited(keyedLiked)).isTrue();
    check(
      await episodes.isFavorited((await isar.episodes.get(played.id))!),
    ).isFalse();

    // Per-podcast preferences.
    final podcasts = PodcastUserStateAccess(isar);
    check((await podcasts.view(sub.id))?.viewMode).equals('seasons');
    check((await podcasts.view(sub.id))?.autoPlayOrder).equals('oldestFirst');
    check((await podcasts.audio(sub.id))?.speed).equals(1.25);
    check((await podcasts.parental(sub.id))?.hideExplicitEpisodes).equals(true);
    check(await podcasts.playOrder(sub.id, 'pl')).equals('newestFirst');

    // The subscription row keeps its own fields: the app lists from it.
    check((await isar.subscriptions.get(sub.id))?.autoDownload).equals(true);

    // Stations and their podcasts.
    final station = (await isar.stationStates.where().findAll()).single;
    check(station.name).equals('Morning');
    final podcastKey = (await isar.subscriptions.get(sub.id))!.podcastKey!;
    check(
      (await isar.stationMembers.where().findAll()).single.podcastKey,
    ).equals(podcastKey);

    // Synced settings move into Isar; device-scoped ones stay put.
    check(settings().getPlaybackSpeed()).equals(1.5);
    check(settings().getSkipForwardSeconds()).equals(45);
    check(
      (await isar.syncedSettings.getByKey(SettingsKeys.playbackSpeed))?.value,
    ).equals('1.5');
    check(await isar.syncedSettings.getByKey(SettingsKeys.themeMode)).isNull();
  });

  test('a 2.4 install keeps its user state on the next launch', () async {
    final (:sub, :played, :liked) = await seed23();
    await launch(sub);
    // Changes made on 2.4, which the pre-sync storage never saw.
    await PlaybackHistoryLocalDatasource(isar).upsert(
      (await EpisodeUserStateAccess(isar).history(played.id))!
        ..positionMs = 30000,
    );
    await settings().setPlaybackSpeed(2);
    final outbox = await isar.outboxOps.count();

    await launch(sub);

    check(
      (await EpisodeUserStateAccess(isar).history(played.id))?.positionMs,
    ).equals(30000);
    check(settings().getPlaybackSpeed()).equals(2.0);
    // The pre-sync copies are left as they were, for #838 to remove.
    check(
      (await isar.playbackHistorys.getByEpisodeId(played.id))?.positionMs,
    ).equals(9000);
    check(prefs.getDouble(SettingsKeys.playbackSpeed)).equals(1.5);
    // Nothing was redone, so nothing new waits to be sent.
    check(await isar.outboxOps.count()).equals(outbox);
    check(
      (await isar.syncMetas.get(SyncMeta.singletonId))?.schemaVersion,
    ).equals(dataMigrationSteps.last.version);
  });

  test('changes made before the first feed parse are kept', () async {
    final (:sub, :played, :liked) = await seed23();
    await migrate();
    final playback = PlaybackHistoryLocalDatasource(isar);
    final podcasts = PodcastUserStateAccess(isar);
    // Until a feed parse keys the podcast, the app shows what 2.3 recorded.
    check((await playback.getByEpisodeId(played.id))?.positionMs).equals(9000);
    check([
      for (final h in await playback.getInProgress()) h.episodeId,
    ]).deepEquals([played.id]);
    check((await podcasts.view(sub.id))?.viewMode).equals('seasons');

    await changeAll(sub: sub, played: played, liked: liked);

    // The changes show before keying, as on 2.4.
    final episodes = EpisodeUserStateAccess(isar);
    check((await playback.getByEpisodeId(played.id))?.positionMs).equals(42000);
    check(
      (await playback.getByEpisodeIds([liked.id]))[liked.id]?.completedAt,
    ).isNotNull();
    check(
      await episodes.isFavorited((await isar.episodes.get(played.id))!),
    ).isTrue();
    check(
      await episodes.isFavorited((await isar.episodes.get(liked.id))!),
    ).isFalse();
    check((await podcasts.view(sub.id))?.autoPlayOrder).equals('newestFirst');
    check((await podcasts.audio(sub.id))?.speed).equals(1.75);
    check(await podcasts.playOrder(sub.id, 'pl')).equals('oldestFirst');

    await SubscriptionLocalDatasource(isar).assignStableKeys(sub.id);

    // Keying copies them into the user state, which sync sends.
    Future<EpisodeUserState> stateOf(Episode e) async {
      final key = (await isar.episodes.get(e.id))!.episodeKey!;
      return (await isar.episodeUserStates.getByEpisodeKey(key))!;
    }

    final playedState = await stateOf(played);
    check(playedState.positionMs).equals(42000);
    check(playedState.favoritedAt).isNotNull();
    final likedState = await stateOf(liked);
    check(likedState.completedAt).isNotNull();
    check(likedState.favoritedAt).isNull();
    final podcastKey = (await isar.subscriptions.get(sub.id))!.podcastKey!;
    final podcastState = (await isar.podcastUserStates.getByPodcastKey(
      podcastKey,
    ))!;
    check(podcastState.viewMode).equals('seasons');
    check(podcastState.autoPlayOrder).equals('newestFirst');
    check(podcastState.speed).equals(1.75);
    check([
      for (final e in podcastState.playOrders)
        if (e.playlistId == 'pl' && e.groupId == null) e.order,
    ]).deepEquals(['oldestFirst']);
  });

  test('changes to keyed items leave the pre-sync storage alone', () async {
    final (:sub, :played, :liked) = await seed23();
    await launch(sub);

    await changeAll(sub: sub, played: played, liked: liked);

    check(
      (await isar.playbackHistorys.getByEpisodeId(played.id))?.positionMs,
    ).equals(9000);
    check(await isar.playbackHistorys.getByEpisodeId(liked.id)).isNull();
    check((await isar.episodes.get(played.id))?.isFavorited).equals(false);
    check((await isar.episodes.get(liked.id))?.isFavorited).equals(true);
    final view = await isar.podcastViewPreferences.getByPodcastId(sub.id);
    check(view?.autoPlayOrder).equals('oldestFirst');
    check(
      (await isar.podcastAudioPreferences.getByPodcastId(sub.id))?.speed,
    ).equals(1.25);
    check(
      (await isar.smartPlaylistUserPreferences.getByPodcastIdPlaylistId(
        sub.id,
        'pl',
      ))?.autoPlayOrder,
    ).equals('newestFirst');
    // The changes themselves are in the user state.
    check(
      (await PlaybackHistoryLocalDatasource(
        isar,
      ).getByEpisodeId(played.id))?.positionMs,
    ).equals(42000);
  });

  test('a device that stopped before the queue step moves past it', () async {
    await DataMigrationRunner(
      isar,
      steps: dataMigrationSteps.take(3).toList(),
    ).run();

    await DataMigrationRunner(isar, steps: dataMigrationSteps).run();

    check(
      (await isar.syncMetas.get(SyncMeta.singletonId))?.schemaVersion,
    ).equals(dataMigrationSteps.last.version);
    check([
      for (final step in dataMigrationSteps) step.version,
    ]).deepEquals([1, 2, 3, 4, 5, 6]);
  });
}
