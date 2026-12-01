import 'dart:async';
import 'dart:typed_data';

import 'package:audiflow_app/features/sync/presentation/screens/sync_settings_screen.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/routing/app_router.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:go_router/go_router.dart';

/// A controller already connected to an account with two devices; only
/// what the settings screen reads is real.
class _ConnectedController implements SyncController {
  _ConnectedController(this.status);

  @override
  SyncStatus status;

  /// What [revokeDevice] does; records the call by default.
  Future<void> Function(String deviceId)? onRevoke;
  final revoked = <String>[];

  @override
  final List<SyncDevice> devices = [
    SyncDevice(
      deviceId: 'this-device',
      name: 'Test phone',
      platform: 'ios',
      publicKey: Uint8List(32),
    ),
    SyncDevice(
      deviceId: 'other-device',
      name: 'Old tablet',
      platform: 'android',
      publicKey: Uint8List(32),
    ),
  ];

  @override
  String? get deviceId => 'this-device';

  @override
  Stream<SyncStatus> get statusChanges => const Stream.empty();

  @override
  Stream<List<SyncDevice>> get deviceChanges => const Stream.empty();

  @override
  Future<void> revokeDevice(String deviceId) async {
    revoked.add(deviceId);
    await onRevoke?.call(deviceId);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _ConnectedController controller;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [syncControllerProvider.overrideWithValue(controller)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: AppRoutes.settingsDeviceSync,
            routes: [
              GoRoute(
                path: AppRoutes.settingsDeviceSync,
                builder: (_, _) => const SyncSettingsScreen(),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    controller = _ConnectedController(const SyncStatus(SyncPhase.connected));
  });

  testWidgets('says how to remove a device', (tester) async {
    await pump(tester);

    check(
      find.textContaining('Tap another device to remove it').evaluate(),
    ).isNotEmpty();
  });

  testWidgets('removing another device asks first, then says so', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Old tablet'));
    await tester.pumpAndSettle();
    check(find.text('Remove “Old tablet”?').evaluate()).isNotEmpty();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    check(controller.revoked).deepEquals(['other-device']);
    check(
      find
          .text('Removed “Old tablet”. The recovery code has changed.')
          .evaluate(),
    ).isNotEmpty();
  });

  testWidgets('cancelling removes nothing', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Old tablet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    check(controller.revoked).isEmpty();
  });

  testWidgets('this device is not offered for removal', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Test phone'));
    await tester.pumpAndSettle();

    check(find.byType(AlertDialog).evaluate()).isEmpty();
  });

  testWidgets('without a connection it says so instead of asking', (
    tester,
  ) async {
    controller.status = const SyncStatus(SyncPhase.retrying);
    await pump(tester);

    await tester.tap(find.text('Old tablet'));
    await tester.pumpAndSettle();

    check(find.byType(AlertDialog).evaluate()).isEmpty();
    check(
      find.textContaining('Removing a device needs a connection').evaluate(),
    ).isNotEmpty();
    check(controller.revoked).isEmpty();
  });

  testWidgets('a refusal is reported', (tester) async {
    controller.onRevoke = (_) async =>
        throw const SyncRevokeFailure(RevokeResult.devicesChanged);
    await pump(tester);

    await tester.tap(find.text('Old tablet'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    check(
      find.text("Couldn't remove the device. Try again.").evaluate(),
    ).isNotEmpty();
  });
}
