import 'dart:async';
import 'dart:io';

import 'package:audiflow_app/features/parental_control/domain/gate_guard.dart';
import 'package:audiflow_app/features/parental_control/providers/gate_guard_provider.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_community/isar.dart';
import 'package:logger/logger.dart';

class FakeGateGuard implements GateGuard {
  bool allow = true;
  final reasons = <GateReason>[];

  @override
  Future<bool> requireUnlock(
    BuildContext context, {
    required GateReason reason,
  }) async {
    reasons.add(reason);
    return allow;
  }
}

class MemorySyncKeyStore implements SyncKeyStore {
  final synced = <String, SyncCredentials>{};
  StoredSyncDevice? device;
  bool optedOut = false;

  /// Makes `writeCredentials` throw, as a broken key store would.
  bool failWrites = false;

  /// Holds `writeCredentials` until completed, to keep a setup in flight.
  Completer<void>? holdWrites;

  /// How many times `writeCredentials` was called.
  int writeCount = 0;

  @override
  Future<SyncCredentials?> readCredentials(String accountId) async =>
      synced[accountId];

  @override
  Future<SyncCredentials?> readLatestCredentials() async =>
      synced.values.lastOrNull;

  @override
  Future<void> writeCredentials(SyncCredentials c) async {
    writeCount++;
    await holdWrites?.future;
    if (failWrites) throw StateError('key store unavailable');
    synced[c.accountIdText] = c;
  }

  @override
  Future<StoredSyncDevice?> readDevice() async => device;

  @override
  Future<void> writeDevice(StoredSyncDevice d) async => device = d;

  @override
  Future<void> deleteDevice() async => device = null;

  @override
  Future<bool> readOptedOut() async => optedOut;

  @override
  Future<void> writeOptedOut({required bool optedOut}) async =>
      this.optedOut = optedOut;
}

/// A controller that never connects: the app stays inactive, so screens
/// see `off` or `idle` only.
class SyncHarness {
  SyncHarness._(this.isar, this.store, this.controller, this._dir);

  /// Fetches the Isar core library. Call from `setUpAll`: widget tests
  /// replace the HTTP client with one that answers 400 to everything.
  static Future<void> initializeIsar() => HttpOverrides.runWithHttpOverrides(
    () => Isar.initializeIsarCore(download: true),
    _RealHttp(),
  );

  /// [existing] is an account another of the user's devices set up: the
  /// store already holds its credentials, so loading joins it. With
  /// [load] false the controller is left unloaded, as at app start.
  static Future<SyncHarness> open({
    SyncCredentials? existing,
    bool load = true,
  }) async {
    final dir = await Directory.systemTemp.createTemp('sync_ui_');
    final isar = await Isar.open(
      isarSchemas,
      directory: dir.path,
      name: 'sync_ui_${DateTime.now().microsecondsSinceEpoch}',
    );
    final store = MemorySyncKeyStore();
    if (existing != null) store.synced[existing.accountIdText] = existing;
    final controller = SyncController(
      isar: isar,
      store: store,
      relayUrl: Uri.parse('https://relay.example.com'),
      deviceId: () async => 'this-device',
      deviceName: 'Test phone',
      platform: 'ios',
      appVersion: () => '1.0.0',
      syncFeeds: (_) async {},
      logger: Logger(level: Level.off),
      openTransport: (_, _) => Completer<SyncTransport>().future,
    );
    if (load) await controller.load();
    return SyncHarness._(isar, store, controller, dir);
  }

  final Isar isar;
  final MemorySyncKeyStore store;
  final gate = FakeGateGuard();
  final SyncController controller;
  final Directory _dir;

  Future<void> close() async {
    await controller.dispose();
    await isar.close(deleteFromDisk: true);
    await _dir.delete(recursive: true);
  }

  Widget app(
    String initial,
    List<RouteBase> routes, {
    // flutter_riverpod does not export the `Override` type, so the element
    // type is erased and cast back, as pumpApp does.
    List<dynamic> overrides = const [],
  }) => ProviderScope(
    overrides: [
      ...overrides.cast(),
      syncRelayUrlProvider.overrideWithValue(
        Uri.parse('https://relay.example.com'),
      ),
      syncControllerProvider.overrideWithValue(controller),
      gateGuardProvider.overrideWithValue(gate),
    ],
    child: MaterialApp.router(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(initialLocation: initial, routes: routes),
    ),
  );
}

class _RealHttp extends HttpOverrides {}
