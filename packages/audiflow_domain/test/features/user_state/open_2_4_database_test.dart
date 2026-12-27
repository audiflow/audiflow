import 'dart:io';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:isar_community/isar.dart';

import '../../helpers/pre_m7_schemas/pre_m7_schemas.dart' as v24;

/// The schemas 2.4 opened with: today's, with the queue and bookkeeping
/// collections as they were before M7 part 1 dropped `QueueEntry`,
/// `QueueItem.entryId`, and `SyncMeta.queueProjectionPending` (#782).
final List<CollectionSchema<dynamic>> _schemas24 = [
  for (final schema in isarSchemas)
    if (schema.name != 'QueueItem' && schema.name != 'SyncMeta') schema,
  v24.QueueItemSchema,
  v24.QueueEntrySchema,
  v24.SyncMetaSchema,
];

/// An update from 2.4 opens the database written with those schemas.
/// `openAppDatabase` deletes the whole database when Isar reports a schema
/// mismatch, so these tests check the open succeeds and keeps the data.
void main() {
  late Directory directory;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('audiflow_open_24_');
  });

  tearDown(() async {
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  Future<void> write24({required int schemaVersion}) async {
    final isar = await Isar.open(
      _schemas24,
      directory: directory.path,
      name: isarInstanceName,
    );
    // Typed collections, not the generated getters: the 2.4 copies define
    // the same getter names on Isar as today's models.
    await isar.writeTxn(() async {
      await isar.collection<v24.SyncMeta>().put(
        v24.SyncMeta()
          ..historyId = 'history-1'
          ..deviceId = 'device-1'
          ..hlc = 42
          ..schemaVersion = schemaVersion
          ..queueProjectionPending = true,
      );
      await isar.collection<v24.QueueItem>().putAll([
        v24.QueueItem()
          ..episodeId = 7
          ..position = 0
          ..entryId = 'entry-7'
          ..addedAt = DateTime.utc(2026),
        v24.QueueItem()
          ..episodeId = 8
          ..position = 1
          ..isAdhoc = true
          ..addedAt = DateTime.utc(2026),
      ]);
      await isar.collection<v24.QueueEntry>().put(
        v24.QueueEntry()
          ..entryId = 'entry-7'
          ..episodeKey = 'ek-7'
          ..rank = 'a',
      );
      await isar.episodeUserStates.put(
        EpisodeUserState()
          ..episodeKey = 'ek-7'
          ..podcastKey = 'pk'
          ..hasPlayback = true
          ..hasPlaybackHlc = 1
          ..positionMs = 1234,
      );
    });
    await isar.close();
  }

  for (final schemaVersion in [3, 6]) {
    test('a 2.4 database opens with its data '
        '(migrated to step $schemaVersion)', () async {
      await write24(schemaVersion: schemaVersion);

      final isar = await openAppDatabase(directory: directory.path);
      addTearDown(() async {
        if (isar.isOpen) await isar.close();
      });

      final meta = await isar.collection<SyncMeta>().get(SyncMeta.singletonId);
      // Null when the open wiped the database.
      check(meta).isNotNull();
      check(meta!.historyId).equals('history-1');
      check(meta.deviceId).equals('device-1');
      // The clock only moves forward from what 2.4 stored.
      check(42 <= meta.hlc).isTrue();
      check(meta.schemaVersion).equals(dataMigrationSteps.last.version);
      final queue = await isar
          .collection<QueueItem>()
          .where()
          .sortByPosition()
          .findAll();
      check([for (final q in queue) q.episodeId]).deepEquals([7, 8]);
      check([for (final q in queue) q.isAdhoc]).deepEquals([false, true]);
      check(
        (await isar.episodeUserStates.getByEpisodeKey('ek-7'))?.positionMs,
      ).equals(1234);
      await isar.close();

      // The open dropped the collection and fields M7 removed: opened
      // with the 2.4 schemas again, they are empty.
      final again = await Isar.open(
        _schemas24,
        directory: directory.path,
        name: isarInstanceName,
      );
      addTearDown(again.close);
      check(await again.collection<v24.QueueEntry>().count()).equals(0);
      final items = await again.collection<v24.QueueItem>().where().findAll();
      check([for (final q in items) q.entryId]).deepEquals([null, null]);
    });
  }
}
