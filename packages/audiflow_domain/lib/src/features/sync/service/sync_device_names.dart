import 'dart:async';
import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:isar_community/isar.dart';

import '../../user_state/models/synced_setting.dart';
import '../../user_state/services/user_state_store.dart';
import '../../user_state/services/watch_query.dart';
import '../../user_state/sync/user_state_fields.dart';
import 'sync_status.dart';

/// The names the user's devices go by in the device list.
///
/// Each name is a synced setting keyed by device id, so it travels sealed
/// like the rest of the user's state: the relay only ever holds the fixed
/// name a device enrolled with. A version that does not know these keys
/// stores them untouched and lists the enrolled name instead.
class SyncDeviceNames {
  SyncDeviceNames(this._isar);

  final Isar _isar;

  late final _store = UserStateStore(_isar);

  static const _keyPrefix = 'sync.deviceName.';

  /// Longest name kept, in user-visible characters; a longer one is cut.
  static const maxLength = 64;

  /// The settings key holding the name of [deviceId].
  static String keyFor(String deviceId) => '$_keyPrefix$deviceId';

  /// The names known here, by device id.
  Future<Map<String, String>> load() async {
    final rows = await _isar.syncedSettings
        .filter()
        .keyStartsWith(_keyPrefix)
        .findAll();
    return {
      for (final row in rows)
        row.key.substring(_keyPrefix.length): ?_nameOf(row),
    };
  }

  /// [load], again after every change to the settings, local or merged.
  Stream<Map<String, String>> watch() => watchQuery(
    triggers: [_isar.syncedSettings.watchLazy()],
    load: load,
    same: _sameNames,
  );

  /// Names [deviceId] [fallback] unless it has a name already, so a name
  /// the user chose is never replaced.
  Future<void> ensure(String deviceId, String fallback) =>
      _write(deviceId, fallback, keepExisting: true);

  /// Gives this device [fallback] as its name each time sync connects,
  /// unless it has one.
  ///
  /// On connecting rather than on enrolling: by then the device has caught
  /// up, so a name it was given elsewhere is here and is kept. It also
  /// names a device enrolled by a version that had no names. A failure
  /// goes to [onError]; the list then shows the enrolled name.
  StreamSubscription<SyncStatus> nameOnConnect({
    required Stream<SyncStatus> statusChanges,
    required String? Function() deviceId,
    required Future<String?> Function() fallback,
    required void Function(Object error, StackTrace stack) onError,
  }) => statusChanges.listen((status) async {
    final id = deviceId();
    if (status.phase != SyncPhase.connected || id == null) return;
    try {
      final name = await fallback();
      // Sync may have been turned off, or the data reset, during the
      // lookup; a write then would bring the old device's name back.
      if (name == null || deviceId() != id) return;
      await ensure(id, name);
    } on Object catch (e, stack) {
      onError(e, stack);
    }
  });

  /// Renames [deviceId]; a blank [name] changes nothing.
  Future<void> rename(String deviceId, String name) =>
      _write(deviceId, name, keepExisting: false);

  Future<void> _write(
    String deviceId,
    String name, {
    required bool keepExisting,
  }) async {
    final clean = _clean(name);
    if (clean == null) return;
    final key = keyFor(deviceId);
    final encoded = jsonEncode(clean);
    await _store.write((txn) async {
      // Read inside the transaction: a name merged meanwhile must be seen.
      final row =
          await _isar.syncedSettings.getByKey(key) ??
          (SyncedSetting()
            ..key = key
            ..present = false);
      final current = _nameOf(row);
      if (current == clean || (keepExisting && current != null)) return;
      await _isar.syncedSettings.put(
        row
          ..value = encoded
          ..present = true
          ..hlc = txn.stamp.packed,
      );
      txn.touch(UserStateEntities.setting, row);
    });
  }

  /// The name [row] holds, or null when it holds none this version can
  /// show: removed, or not a string (another device may send anything).
  static String? _nameOf(SyncedSetting row) {
    if (!row.present) return null;
    try {
      final value = jsonDecode(row.value);
      return value is String ? _clean(value) : null;
    } on FormatException {
      return null;
    }
  }

  static String? _clean(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    // Counted as the rename field counts: in characters the user sees, so
    // a cut never splits an emoji or drops a combining accent.
    final characters = trimmed.characters;
    if (characters.length <= maxLength) return trimmed;
    return characters.take(maxLength).toString().trimRight();
  }

  static bool _sameNames(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      if (b[key] != value) return false;
    }
    return true;
  }
}
