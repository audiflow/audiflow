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

import 'sync_test_harness.dart';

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
  late FakeSyncDeviceNames names;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncControllerProvider.overrideWithValue(controller),
          syncDeviceNamesProvider.overrideWithValue(names),
        ],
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
    names = FakeSyncDeviceNames();
  });

  testWidgets('says how to rename this device and remove another', (
    tester,
  ) async {
    await pump(tester);

    check(
      find.textContaining('Tap this device to rename it').evaluate(),
    ).isNotEmpty();
    check(
      find.textContaining('Tap another device to remove it').evaluate(),
    ).isNotEmpty();
  });

  group('device names', () {
    testWidgets('a device without one shows the name it enrolled with', (
      tester,
    ) async {
      await pump(tester);

      check(find.text('Test phone').evaluate()).isNotEmpty();
      check(find.text('Old tablet').evaluate()).isNotEmpty();
    });

    testWidgets('a named device shows its name, also once it arrives', (
      tester,
    ) async {
      names.names['this-device'] = 'iPhone 16 Pro';
      await pump(tester);
      check(find.text('iPhone 16 Pro').evaluate()).isNotEmpty();
      check(find.text('Test phone').evaluate()).isEmpty();

      names.arrive('other-device', 'Pixel 8');
      await tester.pumpAndSettle();

      check(find.text('Pixel 8').evaluate()).isNotEmpty();
      check(find.text('Old tablet').evaluate()).isEmpty();
    });

    testWidgets('removing asks about the device by the name shown', (
      tester,
    ) async {
      names.names['other-device'] = 'Pixel 8';
      await pump(tester);

      await tester.tap(find.text('Pixel 8'));
      await tester.pumpAndSettle();

      check(find.text('Remove “Pixel 8”?').evaluate()).isNotEmpty();
    });

    testWidgets('tapping this device renames it', (tester) async {
      names.names['this-device'] = 'iPhone 16 Pro';
      await pump(tester);

      await tester.tap(find.text('iPhone 16 Pro'));
      await tester.pumpAndSettle();
      check(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
      ).equals('iPhone 16 Pro');
      await tester.enterText(find.byType(TextField), '  Work phone ');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      check(names.names['this-device']).equals('Work phone');
      check(find.byType(AlertDialog).evaluate()).isEmpty();
      check(find.text('Work phone').evaluate()).isNotEmpty();
    });

    testWidgets('a blank name cannot be saved', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Test phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();

      check(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
      ).isNull();
    });

    testWidgets('cancelling keeps the name', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Test phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Work phone');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      check(names.names).isEmpty();
    });

    testWidgets('a failed rename is reported', (tester) async {
      names.failWrites = true;
      await pump(tester);

      await tester.tap(find.text('Test phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Work phone');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      check(
        find.text("Couldn't rename the device. Try again.").evaluate(),
      ).isNotEmpty();
    });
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

    check(find.widgetWithText(FilledButton, 'Remove').evaluate()).isEmpty();
    check(controller.revoked).isEmpty();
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
