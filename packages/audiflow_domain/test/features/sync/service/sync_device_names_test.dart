import 'dart:async';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:isar_community/isar.dart';

import '../../../helpers/isar_test_helper.dart';

void main() {
  late Isar isar;
  late SyncDeviceNames names;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    isar = await openTestIsar(isarSchemas);
    names = SyncDeviceNames(isar);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  Future<List<OutboxOp>> ops() => isar.outboxOps.where().findAll();

  test(
    'a device without a name gets the fallback, as a synced setting',
    () async {
      await names.ensure('phone-a', 'Pixel 8');

      check(await names.load()).deepEquals({'phone-a': 'Pixel 8'});
      final sent = await ops();
      check(sent).isNotEmpty();
      check(sent).every(
        (op) => op
          ..has(
            (o) => o.entity,
            'entity',
          ).equals(UserStateEntities.setting.name)
          ..has((o) => o.key, 'key').equals(SyncDeviceNames.keyFor('phone-a')),
      );
    },
  );

  test('a name already chosen is kept', () async {
    await names.rename('phone-a', 'Kitchen phone');
    final before = (await ops()).length;

    await names.ensure('phone-a', 'Pixel 8');

    check(await names.load()).deepEquals({'phone-a': 'Kitchen phone'});
    check((await ops()).length).equals(before);
  });

  test('a blank fallback writes nothing', () async {
    await names.ensure('phone-a', '  ');

    check(await names.load()).isEmpty();
    check(await ops()).isEmpty();
  });

  test('renaming trims the name and replaces the old one', () async {
    await names.ensure('phone-a', 'Pixel 8');

    await names.rename('phone-a', '  Work phone ');

    check(await names.load()).deepEquals({'phone-a': 'Work phone'});
  });

  test('a blank new name leaves the old one', () async {
    await names.rename('phone-a', 'Work phone');

    await names.rename('phone-a', '   ');

    check(await names.load()).deepEquals({'phone-a': 'Work phone'});
  });

  test('a name longer than the limit is cut to it', () async {
    await names.rename('phone-a', 'x' * (SyncDeviceNames.maxLength + 10));

    check(
      (await names.load())['phone-a']!.length,
    ).equals(SyncDeviceNames.maxLength);
  });

  test('the cut keeps an accent and an emoji whole', () async {
    final head = 'x' * (SyncDeviceNames.maxLength - 2);
    const accented = 'e\u0301';
    const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';

    await names.rename('phone-a', '$head$accented$family!');

    check((await names.load())['phone-a']).equals('$head$accented$family');
  });

  test('each device keeps its own name', () async {
    await names.ensure('phone-a', 'Pixel 8');
    await names.ensure('phone-b', 'iPhone 15 Pro');

    check(
      await names.load(),
    ).deepEquals({'phone-a': 'Pixel 8', 'phone-b': 'iPhone 15 Pro'});
  });

  test('other settings and unreadable names are left out', () async {
    await isar.writeTxn(() async {
      await isar.syncedSettings.putAll([
        SyncedSetting()
          ..key = 'playbackSpeed'
          ..value = '1.5',
        // As another device might send them.
        SyncedSetting()
          ..key = SyncDeviceNames.keyFor('number')
          ..value = '42',
        SyncedSetting()
          ..key = SyncDeviceNames.keyFor('broken')
          ..value = '{not json',
        SyncedSetting()
          ..key = SyncDeviceNames.keyFor('removed')
          ..value = '"Old phone"'
          ..present = false,
        SyncedSetting()
          ..key = SyncDeviceNames.keyFor('long')
          ..value = '"${'y' * 200}"',
      ]);
    });

    final loaded = await names.load();

    check(loaded.keys).unorderedEquals(['long']);
    check(loaded['long']!.length).equals(SyncDeviceNames.maxLength);
  });

  group('naming on connect', () {
    late StreamController<SyncStatus> statuses;
    String? deviceId;
    final errors = <Object>[];

    setUp(() {
      statuses = StreamController<SyncStatus>();
      deviceId = 'phone-a';
      errors.clear();
    });

    tearDown(() => statuses.close());

    void listen(Future<String?> Function() fallback) {
      final subscription = names.nameOnConnect(
        statusChanges: statuses.stream,
        deviceId: () => deviceId,
        fallback: fallback,
        onError: (e, _) => errors.add(e),
      );
      addTearDown(subscription.cancel);
    }

    Future<void> emit(SyncPhase phase) async {
      statuses.add(SyncStatus(phase));
      // The write is a real Isar transaction, not a microtask.
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    test('names the device once it is connected', () async {
      listen(() async => 'Pixel 8');

      await emit(SyncPhase.connecting);
      check(await names.load()).isEmpty();

      await emit(SyncPhase.connected);
      check(await names.load()).deepEquals({'phone-a': 'Pixel 8'});
    });

    test('writes nothing when sync went off during the lookup', () async {
      listen(() async {
        deviceId = null;
        return 'Pixel 8';
      });

      await emit(SyncPhase.connected);

      check(await names.load()).isEmpty();
    });

    test('keeps a name that arrived while catching up', () async {
      await names.rename('phone-a', 'Work phone');
      listen(() async => 'Pixel 8');

      await emit(SyncPhase.connected);

      check(await names.load()).deepEquals({'phone-a': 'Work phone'});
    });

    test('writes nothing without a model name or while sync is off', () async {
      listen(() async => null);
      await emit(SyncPhase.connected);
      check(await names.load()).isEmpty();

      deviceId = null;
      await emit(SyncPhase.connected);
      check(await names.load()).isEmpty();
    });

    test('reports a failed lookup and keeps listening', () async {
      var fail = true;
      listen(() async => fail ? throw StateError('no platform') : 'Pixel 8');

      await emit(SyncPhase.connected);
      check(errors).length.equals(1);

      fail = false;
      await emit(SyncPhase.connected);
      check(await names.load()).deepEquals({'phone-a': 'Pixel 8'});
    });
  });

  test('watching reports the names again after a change', () async {
    final seen = <Map<String, String>>[];
    final subscription = names.watch().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await names.rename('phone-a', 'Work phone');
    await pumpEventQueue();

    check(seen).deepEquals([
      <String, String>{},
      {'phone-a': 'Work phone'},
    ]);
  });
}
