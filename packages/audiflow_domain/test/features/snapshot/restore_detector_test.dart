import 'dart:io';
import 'dart:typed_data';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:isar_community/isar.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;

import '../../helpers/isar_test_helper.dart';

void main() {
  late Isar source;
  late Isar isar;
  late Directory dir;
  late List<String> log;
  late BackupRestoreService restoreService;
  final now = DateTime.utc(2026, 11, 17);

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    source = await openTestIsar(isarSchemas);
    isar = await openTestIsar(isarSchemas);
    dir = await Directory.systemTemp.createTemp('audiflow_detect_');
    log = [];
    restoreService = BackupRestoreService(
      isar: isar,
      stopPlayback: () async => log.add('stop'),
      cancelBackgroundTasks: () async {},
      writers: const [],
      syncFeeds: (urls) async => log.add('sync'),
      onStationChanged: (_) async {},
      logger: Logger(level: Level.off),
      nowMillis: () => now.millisecondsSinceEpoch,
    );
  });

  tearDown(() async {
    // A restore leaves its feed fetch and key join running.
    await restoreService.idle;
    await source.close(deleteFromDisk: true);
    await isar.close(deleteFromDisk: true);
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  File snapshot() => File(p.join(dir.path, continuitySnapshotFileName));

  RestoreDetector detector() => RestoreDetector(
    isar: isar,
    resolveSnapshotPath: () async => snapshot().path,
    restoreService: restoreService,
    logger: Logger(level: Level.off),
  );

  Future<void> writeSnapshotOfOnePodcast() async {
    const hlc = 1 << 20;
    await source.writeTxn(() async {
      await source.syncMetas.put(SyncMeta()..historyId = 'old-device');
      await source.podcastUserStates.put(
        PodcastUserState()
          ..podcastKey = 'pk'
          ..subscribed = true
          ..subscribedHlc = hlc
          ..feedUrl = 'https://example.com/feed.xml'
          ..feedUrlHlc = hlc,
      );
    });
    final backup = await buildBackupFile(
      source,
      now: now,
      appVersion: '2.3.0',
      platform: 'ios',
    );
    await snapshot().writeAsBytes(backup.bytes);
  }

  Future<void> seedLaunchState() async {
    // Launch always creates SyncMeta and copies synced settings out of
    // preferences, which the OS restores, so neither counts as user data.
    await isar.writeTxn(() async {
      await isar.syncMetas.put(SyncMeta()..historyId = 'new-device');
      await isar.syncedSettings.put(
        SyncedSetting()
          ..key = 'playback_speed'
          ..value = '1.5',
      );
    });
  }

  test('restores the snapshot into an empty database', () async {
    await seedLaunchState();
    await writeSnapshotOfOnePodcast();

    final restored = await detector().restoreIfEmpty();

    check(restored).isTrue();
    check(await isar.podcastUserStates.count()).equals(1);
    final meta = await isar.syncMetas.get(SyncMeta.singletonId);
    check(meta!.historyId).equals('old-device');
    check(log.first).equals('stop');
  });

  test('does nothing when the database holds user data', () async {
    await writeSnapshotOfOnePodcast();
    await isar.writeTxn(
      () => isar.episodeUserStates.put(
        EpisodeUserState()
          ..episodeKey = 'ek'
          ..podcastKey = 'pk',
      ),
    );

    check(await detector().restoreIfEmpty()).isFalse();
    check(await isar.podcastUserStates.count()).equals(0);
    check(log).isEmpty();
  });

  test('a subscription not yet keyed counts as user data', () async {
    // Subscribed from search, feed not parsed yet: no PodcastUserState.
    await writeSnapshotOfOnePodcast();
    await isar.writeTxn(
      () => isar.subscriptions.put(
        Subscription()
          ..itunesId = '1'
          ..feedUrl = 'https://example.com/other.xml'
          ..title = 'Other'
          ..artistName = 'Artist'
          ..subscribedAt = now,
      ),
    );

    check(await detector().restoreIfEmpty()).isFalse();
    check(await isar.podcastUserStates.count()).equals(0);
  });

  test('a cached podcast does not count as user data', () async {
    await writeSnapshotOfOnePodcast();
    await isar.writeTxn(
      () => isar.subscriptions.put(
        Subscription()
          ..itunesId = '1'
          ..feedUrl = 'https://example.com/browsed.xml'
          ..title = 'Browsed'
          ..artistName = 'Artist'
          ..subscribedAt = now
          ..isCached = true,
      ),
    );

    check(await detector().restoreIfEmpty()).isTrue();
  });

  File retained() => File(p.join(dir.path, retainedSnapshotFileName));

  test('moves a damaged file aside instead of deleting it', () async {
    await seedLaunchState();
    await snapshot().writeAsString('not a snapshot');

    check(await detector().restoreIfEmpty()).isFalse();
    // The next snapshot the scheduler writes cannot replace it there.
    check(await snapshot().exists()).isFalse();
    check(await retained().readAsString()).equals('not a snapshot');
    check(log).isEmpty();
  });

  test('keeps the first file moved aside', () async {
    await seedLaunchState();
    await retained().writeAsString('first');
    await snapshot().writeAsString('second');

    check(await detector().restoreIfEmpty()).isFalse();
    check(await retained().readAsString()).equals('first');
  });

  test('merges a file moved aside once it reads, into data', () async {
    await writeSnapshotOfOnePodcast();
    await snapshot().rename(retained().path);
    await isar.writeTxn(() async {
      await isar.syncMetas.put(SyncMeta()..historyId = 'new-device');
      await isar.episodeUserStates.put(
        EpisodeUserState()
          ..episodeKey = 'ek'
          ..podcastKey = 'other',
      );
    });

    check(await detector().restoreIfEmpty()).isTrue();
    check(await isar.podcastUserStates.count()).equals(1);
    check(await isar.episodeUserStates.count()).equals(1);
    check(await retained().exists()).isFalse();
  });

  test('restores the current snapshot after a file moved aside', () async {
    // Both files came over with the device move into an empty database.
    await writeSnapshotOfOnePodcast();
    await snapshot().rename(retained().path);
    await source.writeTxn(
      () => source.stationStates.put(
        StationState()
          ..stationId = '0190a0b0-0000-7000-8000-000000000001'
          ..name = 'Mix'
          ..nameHlc = 1 << 21,
      ),
    );
    final current = await buildBackupFile(
      source,
      now: now,
      appVersion: '2.3.0',
      platform: 'ios',
    );
    await snapshot().writeAsBytes(current.bytes);
    await seedLaunchState();

    check(await detector().restoreIfEmpty()).isTrue();
    check(await isar.podcastUserStates.count()).equals(1);
    check(await isar.stationStates.count()).equals(1);
    check(await retained().exists()).isFalse();
  });

  test('a file moved aside that still fails to read stays', () async {
    await seedLaunchState();
    await retained().writeAsString('not a snapshot');

    check(await detector().restoreIfEmpty()).isFalse();
    check(await retained().exists()).isTrue();
  });

  test('finishes a launch restore a crash cut short', () async {
    // The merge committed, then the app died before the library rebuilt:
    // the data no longer looks empty, but the mark is still set.
    await writeSnapshotOfOnePodcast();
    await isar.writeTxn(() async {
      await isar.syncMetas.put(
        SyncMeta()
          ..historyId = 'old-device'
          ..continuityRestorePending = true,
      );
      await isar.episodeUserStates.put(
        EpisodeUserState()
          ..episodeKey = 'ek'
          ..podcastKey = 'pk',
      );
    });

    check(await detector().restoreIfEmpty()).isTrue();
    check(await isar.subscriptions.count()).equals(1);
    final meta = await isar.syncMetas.get(SyncMeta.singletonId);
    check(meta!.continuityRestorePending).isFalse();
  });

  test('clears the mark once the restore finished', () async {
    await seedLaunchState();
    await writeSnapshotOfOnePodcast();

    check(await detector().restoreIfEmpty()).isTrue();
    final meta = await isar.syncMetas.get(SyncMeta.singletonId);
    check(meta!.continuityRestorePending).isFalse();
  });

  test('clears a stale mark when the snapshot is gone', () async {
    await isar.writeTxn(
      () => isar.syncMetas.put(
        SyncMeta()
          ..historyId = 'h'
          ..continuityRestorePending = true,
      ),
    );

    check(await detector().restoreIfEmpty()).isFalse();
    final meta = await isar.syncMetas.get(SyncMeta.singletonId);
    check(meta!.continuityRestorePending).isFalse();
  });

  test('does nothing without a snapshot file', () async {
    await seedLaunchState();

    check(await detector().restoreIfEmpty()).isFalse();
    check(log).isEmpty();
  });

  test('skips a snapshot that holds nothing to carry over', () async {
    await source.writeTxn(
      () => source.syncMetas.put(SyncMeta()..historyId = 'old-device'),
    );
    final backup = await buildBackupFile(
      source,
      now: now,
      appVersion: '2.3.0',
      platform: 'ios',
    );
    await snapshot().writeAsBytes(backup.bytes);

    check(await detector().restoreIfEmpty()).isFalse();
    check(log).isEmpty();
  });

  test('skips a snapshot that holds only a queue', () async {
    // Apps from before the queue stayed on the device wrote it into
    // snapshots; a restore drops it, so it is nothing to carry over.
    await seedLaunchState();
    await snapshot().writeAsBytes(
      encodeSnapshotFile(
        body: SnapshotBody({
          'queueEntry': [SnapshotRow('entry-1', Uint8List(0))],
        }),
        createdAt: now,
        historyId: 'old-device',
        appVersion: '2.4.0',
        platform: 'ios',
        counts: const SnapshotCounts(
          podcasts: 0,
          episodes: 0,
          queue: 1,
          stations: 0,
        ),
      ),
    );

    check(await detector().restoreIfEmpty()).isFalse();
    check(await detector().restoreIfEmpty()).isFalse();
    check(log).isEmpty();
    final meta = await isar.syncMetas.get(SyncMeta.singletonId);
    check(meta!.historyId).equals('new-device');
    check(meta.continuityRestorePending).isFalse();
  });

  test('never throws when the path cannot be resolved', () async {
    final failing = RestoreDetector(
      isar: isar,
      resolveSnapshotPath: () async =>
          throw const FileSystemException('no support dir'),
      restoreService: detector().restoreService,
      logger: Logger(level: Level.off),
    );

    check(await failing.restoreIfEmpty()).isFalse();
  });

  group('ContinuityRestoreNotice', () {
    test('is shown once', () {
      final notice = ContinuityRestoreNotice();
      check(notice.consume()).isFalse();

      notice.raise();

      check(notice.consume()).isTrue();
      check(notice.consume()).isFalse();
    });
  });
}
