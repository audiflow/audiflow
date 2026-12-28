import 'dart:async';

import 'package:audiflow_app/features/onboarding/presentation/screens/onboarding_carousel_screen.dart';
import 'package:audiflow_app/features/onboarding/presentation/screens/sync_intro_screen.dart';
import 'package:audiflow_app/features/onboarding/presentation/widgets/sync_intro_launcher.dart';
import 'package:audiflow_app/features/settings/presentation/controllers/opml_file_receiver_controller.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/routing/app_router.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../sync/presentation/sync_test_harness.dart';

const _completedKey = 'onboarding.carousel_completed_v1';
const _seenKey = 'onboarding.sync_intro_seen_v1';

class _FakeOpmlReceiver extends OpmlFileReceiverController {
  _FakeOpmlReceiver(this.initial);

  final OpmlFileReceiverState initial;

  @override
  OpmlFileReceiverState build() => initial;
}

void main() {
  late SharedPreferences prefs;
  late SyncHarness harness;
  late GoRouter router;

  setUpAll(SyncHarness.initializeIsar);

  GoRouter tabsRouter() => GoRouter(
    initialLocation: AppRoutes.library,
    routes: [
      // Tabs have their own navigators, as in the app.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => shell,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                builder: (_, _) => const Scaffold(body: Text('library-route')),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (_, _) =>
                        const Scaffold(body: Text('detail-route')),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.syncIntro,
        builder: (_, _) => const SyncIntroScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsDeviceSyncJoin,
        builder: (_, _) => const Scaffold(body: Text('join-route')),
      ),
    ],
  );

  Future<void> prepare({
    Map<String, Object> values = const {_completedKey: true},
    bool load = false,
    SyncCredentials? existing,
  }) async {
    SharedPreferences.setMockInitialValues(values);
    prefs = await SharedPreferences.getInstance();
    harness = await SyncHarness.open(load: load, existing: existing);
    router = tabsRouter();
  }

  tearDown(() async {
    router.dispose();
    await harness.close();
  });

  Future<void> lifecycle(WidgetTester tester, AppLifecycleState s) async {
    tester.binding.handleAppLifecycleStateChanged(s);
    await tester.pump();
  }

  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> openApp(
    WidgetTester tester, {
    bool relay = true,
    AppLifecycleState state = AppLifecycleState.resumed,
    OpmlFileReceiverState? file,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(state);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          syncRelayUrlProvider.overrideWithValue(
            relay ? Uri.parse('https://relay.example.com') : null,
          ),
          syncControllerProvider.overrideWithValue(harness.controller),
          opmlFileReceiverControllerProvider.overrideWith(
            () => _FakeOpmlReceiver(file ?? OpmlFileReceiverIdle()),
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) =>
              SyncIntroLauncher(router: router, child: child!),
        ),
      ),
    );
    await tester.pump();
  }

  Finder intro() => find.byType(SyncIntroScreen);
  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(intro()));

  // A cold start: a fresh provider scope and router over the same stored
  // preferences, as after the app is killed and opened again.
  Future<void> restart(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    router = tabsRouter();
    await openApp(tester);
  }

  void launcherTest(
    String name,
    Future<void> Function(WidgetTester) body, {
    Map<String, Object> values = const {_completedKey: true},
    SyncCredentials? existing,
  }) => testWidgets(name, (tester) async {
    await tester.runAsync(() => prepare(values: values, existing: existing));
    await body(tester);
  });

  launcherTest('an existing user with sync off sees the page', (tester) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isNotEmpty();
    check(prefs.getBool(_seenKey)).equals(true);
  });

  launcherTest('closing returns to the tab and it never comes back', (
    tester,
  ) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    await tester.tap(find.byTooltip(l10n(tester).syncIntroClose));
    await tester.pumpAndSettle();
    check(find.text('library-route').evaluate()).isNotEmpty();

    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.hidden);
    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.resumed);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
  });

  launcherTest('starting turns sync on and returns to the tab', (tester) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    final strings = l10n(tester);
    await tester.ensureVisible(find.text(strings.syncIntroStartTitle));
    await tester.tap(find.text(strings.syncIntroStartTitle));
    await settleIo(tester);
    check(harness.controller.isOn).isTrue();
    check(find.text('library-route').evaluate()).isNotEmpty();
    check(find.text(strings.syncIntroStarted).evaluate()).isNotEmpty();
  });

  launcherTest('a failed start keeps the page usable', (tester) async {
    harness.store.failWrites = true;
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    final strings = l10n(tester);
    await tester.ensureVisible(find.text(strings.syncIntroStartTitle));
    await tester.tap(find.text(strings.syncIntroStartTitle));
    await settleIo(tester);
    check(find.text(strings.syncActionFailed).evaluate()).isNotEmpty();
    await tester.tap(find.byTooltip(strings.syncIntroClose));
    await tester.pumpAndSettle();
    check(find.text('library-route').evaluate()).isNotEmpty();
  });

  launcherTest('joining opens the join screen', (tester) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    final strings = l10n(tester);
    await tester.ensureVisible(find.text(strings.syncIntroJoinTitle));
    await tester.tap(find.text(strings.syncIntroJoinTitle));
    await tester.pumpAndSettle();
    check(find.text('join-route').evaluate()).isNotEmpty();
    check(harness.controller.isOn).isFalse();
  });

  launcherTest('an existing user sees the page once, not after a restart', (
    tester,
  ) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isNotEmpty();
    await tester.tap(find.byTooltip(l10n(tester).syncIntroClose));
    await tester.pumpAndSettle();

    await restart(tester);
    await settleIo(tester);
    await settleIo(tester);
    check(harness.controller.isOn).isFalse();
    check(find.text('library-route').evaluate()).isNotEmpty();
    check(intro().evaluate()).isEmpty();
  });

  // A new user meets sync in the carousel, however they leave it; the
  // launcher must not show it again on the next start (#843).
  group('after the carousel', () {
    Future<void> runCarousel(
      WidgetTester tester,
      Future<void> Function(AppLocalizations) leave,
    ) async {
      await tester.pumpWidget(
        harness.app(
          '/',
          [
            GoRoute(
              path: '/',
              builder: (_, _) => const OnboardingCarouselScreen(),
            ),
            GoRoute(
              path: AppRoutes.settingsGettingStarted,
              builder: (_, _) => const Scaffold(body: Text('hub-route')),
            ),
            GoRoute(
              path: AppRoutes.settingsDeviceSyncJoin,
              builder: (_, _) => const Scaffold(body: Text('join-route')),
            ),
          ],
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        ),
      );
      await tester.pumpAndSettle();
      await leave(
        AppLocalizations.of(
          tester.element(find.byType(OnboardingCarouselScreen)),
        ),
      );
      await settleIo(tester);
      check(find.byType(OnboardingCarouselScreen).evaluate()).isEmpty();
      check(prefs.getBool(_completedKey)).equals(true);
      check(prefs.getBool(_seenKey)).equals(true);
    }

    Future<void> tapVisible(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
    }

    Future<void> toSyncPage(WidgetTester tester, AppLocalizations l) async {
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text(l.onboardingCarouselNext));
        await tester.pumpAndSettle();
      }
    }

    for (final (name, leave)
        in <(String, Future<void> Function(WidgetTester, AppLocalizations))>[
          // Skip on the first page never builds the sync page.
          ('skip', (t, l) => t.tap(find.text(l.onboardingCarouselSkip))),
          (
            'start here',
            (t, l) async {
              await toSyncPage(t, l);
              await tapVisible(t, find.text(l.onboardingSyncStartTitle));
            },
          ),
          (
            'join another device',
            (t, l) async {
              await toSyncPage(t, l);
              await tapVisible(t, find.text(l.onboardingSyncJoinTitle));
            },
          ),
          (
            'later',
            (t, l) async {
              await toSyncPage(t, l);
              await tapVisible(t, find.text(l.onboardingSyncLater));
            },
          ),
        ]) {
      launcherTest(
        '$name: the next start does not show the page',
        values: const {},
        (tester) async {
          await runCarousel(tester, (l) => leave(tester, l));

          await restart(tester);
          await settleIo(tester);
          await settleIo(tester);
          check(intro().evaluate()).isEmpty();
        },
      );
    }
  });

  launcherTest(
    'a user who saw the page is left alone',
    values: const {_completedKey: true, _seenKey: true},
    (tester) async {
      await openApp(tester);
      await settleIo(tester);
      await settleIo(tester);
      check(intro().evaluate()).isEmpty();
    },
  );

  launcherTest('a user still in onboarding is left alone', values: const {}, (
    tester,
  ) async {
    await openApp(tester);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
    check(prefs.getBool(_seenKey)).isNull();
  });

  launcherTest('a build without a relay is left alone', (tester) async {
    await openApp(tester, relay: false);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
  });

  launcherTest(
    'sync joined while loading is not introduced, now or later',
    existing: SyncCredentials.generate(),
    (tester) async {
      await openApp(tester);
      await settleIo(tester);
      await settleIo(tester);
      check(harness.controller.isOn).isTrue();
      check(intro().evaluate()).isEmpty();
      check(prefs.getBool(_seenKey)).equals(true);
    },
  );

  launcherTest('a background launch waits for the app to be opened', (
    tester,
  ) async {
    await openApp(tester, state: AppLifecycleState.hidden);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();

    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.resumed);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isNotEmpty();
  });

  launcherTest('an app not yet in front waits', (tester) async {
    // Inactive draws frames, unlike hidden.
    await openApp(tester, state: AppLifecycleState.inactive);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();

    await lifecycle(tester, AppLifecycleState.resumed);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isNotEmpty();
  });

  launcherTest('a launch leading to a screen tries again next time', (
    tester,
  ) async {
    await openApp(tester);
    unawaited(router.push<void>('/library/detail'));
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
    check(prefs.getBool(_seenKey)).isNull();

    // Closing it, or a system dialog, is not opening the app.
    router.pop();
    await tester.pumpAndSettle();
    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.resumed);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();

    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.hidden);
    await lifecycle(tester, AppLifecycleState.inactive);
    await lifecycle(tester, AppLifecycleState.resumed);
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isNotEmpty();
  });

  launcherTest('an open dialog is not covered', (tester) async {
    await openApp(tester);
    await tester.pump();
    unawaited(
      showDialog<void>(
        context: router.routerDelegate.navigatorKey.currentContext!,
        builder: (_) => const AlertDialog(title: Text('a-dialog')),
      ),
    );
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
  });

  launcherTest('a sheet in the tab is not covered', (tester) async {
    await openApp(tester);
    unawaited(
      showModalBottomSheet<void>(
        context: tester.element(find.text('library-route')),
        builder: (_) => const Text('a-sheet'),
      ),
    );
    await settleIo(tester);
    await settleIo(tester);
    check(find.text('a-sheet').evaluate()).isNotEmpty();
    check(intro().evaluate()).isEmpty();
  });

  launcherTest('a file being read is not interrupted', (tester) async {
    await openApp(tester, file: OpmlFileReceiverLoading());
    await settleIo(tester);
    await settleIo(tester);
    check(intro().evaluate()).isEmpty();
    check(prefs.getBool(_seenKey)).isNull();
  });

  for (final (name, values) in <(String, Map<String, Object>)>[
    ('an existing user', {_completedKey: true}),
    ('someone still in onboarding', {}),
  ]) {
    launcherTest(
      '$name turning sync on and off again is recorded',
      values: values,
      (tester) async {
        await openApp(tester);
        await tester.runAsync(harness.controller.turnOn);
        await settleIo(tester);
        await tester.runAsync(harness.controller.turnOff);
        await settleIo(tester);
        check(harness.controller.isOn).isFalse();
        check(prefs.getBool(_seenKey)).equals(true);
      },
    );
  }

  for (final locale in const [Locale('en'), Locale('ja')]) {
    launcherTest('fits 320x568 at 2x text in $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.localesTestValue = [locale];
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openApp(tester);
      await settleIo(tester);
      await settleIo(tester);
      check(intro().evaluate()).isNotEmpty();
      check(tester.takeException()).isNull();
    });
  }
}
