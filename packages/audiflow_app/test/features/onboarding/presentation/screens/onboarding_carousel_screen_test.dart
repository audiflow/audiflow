import 'dart:async';

import 'package:audiflow_app/features/onboarding/presentation/controllers/onboarding_completion_controller.dart';
import 'package:audiflow_app/features/onboarding/presentation/controllers/sync_intro_store.dart';
import 'package:audiflow_app/features/onboarding/presentation/screens/onboarding_carousel_screen.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/routing/app_router.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/pump_app.dart';
import '../../../sync/presentation/sync_test_harness.dart';

/// Finishes onboarding only once [gate] completes.
class _GatedCompletion extends OnboardingCompletionController {
  _GatedCompletion(this.gate);

  final Future<void> gate;

  @override
  Future<void> markCompleted() async {
    await gate;
    await super.markCompleted();
  }
}

/// Cannot record that onboarding is done.
class _FailingCompletion extends OnboardingCompletionController {
  @override
  Future<void> markCompleted() async => throw StateError('write failed');
}

/// Cannot record that the sync page was seen.
class _FailingSyncIntroStore implements SyncIntroStore {
  @override
  bool get seen => false;

  @override
  Future<void> markSeen() async => throw StateError('seen write failed');
}

const _completedKey = 'onboarding.carousel_completed_v1';
const _seenKey = 'onboarding.sync_intro_seen_v1';

void main() {
  late SharedPreferences prefs;

  setUpAll(SyncHarness.initializeIsar);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  AppLocalizations l10nOf(WidgetTester tester) => AppLocalizations.of(
    tester.element(find.byType(OnboardingCarouselScreen)),
  );

  List<RouteBase> routes() => [
    GoRoute(path: '/', builder: (_, _) => const OnboardingCarouselScreen()),
    GoRoute(
      path: AppRoutes.settingsGettingStarted,
      builder: (_, _) => const Scaffold(body: Text('hub-route')),
    ),
    GoRoute(
      path: AppRoutes.settingsDeviceSyncJoin,
      builder: (_, _) => const Scaffold(body: Text('join-route')),
    ),
  ];

  // The controller writes to a real Isar: let its I/O finish, then run
  // the continuations queued in the test zone.
  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> pumpCarousel(WidgetTester tester, SyncHarness harness) async {
    await tester.pumpWidget(
      harness.app(
        '/',
        routes(),
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toLastPage(WidgetTester tester, {int nexts = 3}) async {
    for (var i = 0; i < nexts; i++) {
      await tester.tap(find.text(l10nOf(tester).onboardingCarouselNext));
      await tester.pumpAndSettle();
    }
  }

  Finder choice(AppLocalizations l10n) =>
      find.text(l10n.onboardingSyncStartTitle);

  // Whether the tappable (card or text button) holding [label] is enabled.
  bool isEnabled(WidgetTester tester, Finder label) {
    final tappable = find
        .ancestor(
          of: label,
          matching: find.byWidgetPredicate(
            (w) => w is InkWell || w is TextButton,
          ),
        )
        .first;
    final widget = tester.widget(tappable);
    return widget is InkWell
        ? widget.onTap != null
        : (widget as TextButton).onPressed != null;
  }

  // The page scrolls on short screens: bring the target into view first.
  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
  }

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(
      f,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  group('without a relay', () {
    testWidgets('the carousel has no sync page', (tester) async {
      await tester.pumpApp(
        const OnboardingCarouselScreen(),
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      await tester.pumpAndSettle();
      final l10n = l10nOf(tester);

      await toLastPage(tester, nexts: 2);

      check(
        find.text(l10n.onboardingCarouselGetStarted).evaluate(),
      ).isNotEmpty();
      check(find.text(l10n.onboardingPageSyncTitle).evaluate()).isEmpty();
    });
  });

  group('with sync off', () {
    late SyncHarness harness;
    setUp(() async => harness = await SyncHarness.open());
    tearDown(() => harness.close());

    testWidgets('shows the choices and no Skip on the sync page', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      final l10n = l10nOf(tester);
      check(
        find.text(l10n.onboardingCarouselSkip).hitTestable().evaluate(),
      ).isNotEmpty();

      check(prefs.getBool('onboarding.sync_intro_seen_v1')).isNull();

      await toLastPage(tester);

      check(prefs.getBool('onboarding.sync_intro_seen_v1')).equals(true);
      check(find.text(l10n.onboardingPageSyncTitle).evaluate()).isNotEmpty();
      check(find.text(l10n.onboardingSyncStations).evaluate()).isNotEmpty();
      check(find.text(l10n.onboardingSyncNotSynced).evaluate()).isNotEmpty();
      check(choice(l10n).evaluate()).isNotEmpty();
      check(find.text(l10n.onboardingSyncJoinTitle).evaluate()).isNotEmpty();
      check(find.text(l10n.onboardingSyncLater).evaluate()).isNotEmpty();
      check(find.text(l10n.onboardingCarouselGetStarted).evaluate()).isEmpty();
      check(
        find.text(l10n.onboardingCarouselSkip).hitTestable().evaluate(),
      ).isEmpty();
    });

    testWidgets('skip on the first page records the sync page as seen', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      final l10n = l10nOf(tester);

      await tester.tap(find.text(l10n.onboardingCarouselSkip));
      await settleIo(tester);

      check(prefs.getBool(_completedKey)).equals(true);
      check(prefs.getBool(_seenKey)).equals(true);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('skip records seen before onboarding is completed', (
      tester,
    ) async {
      // Completion is held: a crash at this point must not leave onboarding
      // completed with the sync page still due.
      final gate = Completer<void>();
      await tester.pumpWidget(
        harness.app(
          '/',
          routes(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            onboardingCompletionControllerProvider.overrideWith(
              () => _GatedCompletion(gate.future),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10nOf(tester).onboardingCarouselSkip));
      await tester.pump();

      check(prefs.getBool(_seenKey)).equals(true);
      check(prefs.getBool(_completedKey)).isNull();

      gate.complete();
      await settleIo(tester);
      check(prefs.getBool(_completedKey)).equals(true);
    });

    testWidgets('a failed seen write still lets skip finish', (tester) async {
      await tester.pumpWidget(
        harness.app(
          '/',
          routes(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncIntroStoreProvider.overrideWithValue(_FailingSyncIntroStore()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10nOf(tester).onboardingCarouselSkip));
      await settleIo(tester);

      check(tester.takeException()).isA<StateError>();
      check(prefs.getBool(_completedKey)).equals(true);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('first device turns sync on and finishes onboarding', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, choice(l10n));
      await settleIo(tester);

      check(harness.controller.isOn).isTrue();
      check(harness.store.synced.length).equals(1);
      check(prefs.getBool(_completedKey)).equals(true);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('first device never shows the on state before leaving', (
      tester,
    ) async {
      // Completion is held, so frames run between sync turning on and the
      // carousel ending.
      final gate = Completer<void>();
      await tester.pumpWidget(
        harness.app(
          '/',
          routes(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            onboardingCompletionControllerProvider.overrideWith(
              () => _GatedCompletion(gate.future),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, choice(l10n));
      for (var i = 0; i < 10; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pump();

      check(harness.controller.isOn).isTrue();
      check(find.text(l10n.onboardingSyncOnMessage).evaluate()).isEmpty();
      check(find.text('hub-route').evaluate()).isEmpty();

      gate.complete();
      await settleIo(tester);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('two taps in one frame start setup once', (tester) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);
      await tester.ensureVisible(choice(l10n));
      await tester.pumpAndSettle();

      await tester.tap(choice(l10n));
      await tester.tap(choice(l10n));
      await settleIo(tester);

      check(harness.store.writeCount).equals(1);
      check(find.text(l10n.syncActionFailed).evaluate()).isEmpty();
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('another device marks onboarding done and opens join', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, find.text(l10n.onboardingSyncJoinTitle));
      await settleIo(tester);

      check(harness.controller.isOn).isFalse();
      check(prefs.getBool(_completedKey)).equals(true);
      check(find.text('join-route').evaluate()).isNotEmpty();
    });

    testWidgets('later finishes without touching sync', (tester) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, find.text(l10n.onboardingSyncLater));
      await settleIo(tester);

      check(harness.controller.isOn).isFalse();
      check(harness.store.writeCount).equals(0);
      check(prefs.getBool(_completedKey)).equals(true);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    for (final (name, label) in <(String, String Function(AppLocalizations))>[
      ('start', (l) => l.onboardingSyncStartTitle),
      ('join', (l) => l.onboardingSyncJoinTitle),
      ('later', (l) => l.onboardingSyncLater),
    ]) {
      testWidgets('$name: a failed completion write leaves a way on', (
        tester,
      ) async {
        await tester.pumpWidget(
          harness.app(
            '/',
            routes(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              onboardingCompletionControllerProvider.overrideWith(
                _FailingCompletion.new,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await toLastPage(tester);
        final l10n = l10nOf(tester);

        await tapVisible(tester, find.text(label(l10n)));
        await settleIo(tester);

        check(tester.takeException()).isA<StateError>();
        if (name == 'start') {
          // Sync did turn on: the page says so and offers Get started.
          check(
            find.text(l10n.onboardingCarouselGetStarted).evaluate(),
          ).isNotEmpty();
        } else {
          check(isEnabled(tester, find.text(label(l10n)))).isTrue();
        }
      });
    }

    testWidgets('a failed turn on stays on the page and can be retried', (
      tester,
    ) async {
      harness.store.failWrites = true;
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, choice(l10n));
      await settleIo(tester);

      check(harness.controller.isOn).isFalse();
      check(prefs.getBool(_completedKey)).isNull();
      check(find.text('hub-route').evaluate()).isEmpty();
      check(choice(l10n).evaluate()).isNotEmpty();
      check(find.text(l10n.syncActionFailed).evaluate()).isNotEmpty();

      // The choices are enabled again for a retry.
      check(isEnabled(tester, choice(l10n))).isTrue();
      check(
        isEnabled(tester, find.text(l10n.onboardingSyncJoinTitle)),
      ).isTrue();
      check(isEnabled(tester, find.text(l10n.onboardingSyncLater))).isTrue();
    });

    testWidgets('a second tap while setup runs is ignored and all actions '
        'are disabled', (tester) async {
      final hold = harness.store.holdWrites = Completer<void>();
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      await tapVisible(tester, choice(l10n));
      // Let the setup reach the held key store write.
      for (var i = 0; i < 5; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tapVisible(tester, choice(l10n));
      await tapVisible(tester, find.text(l10n.onboardingSyncJoinTitle));
      await tapVisible(tester, find.text(l10n.onboardingSyncLater));
      await tester.pump();

      check(harness.store.writeCount).equals(1);
      check(find.text('join-route').evaluate()).isEmpty();
      check(prefs.getBool(_completedKey)).isNull();
      check(isEnabled(tester, choice(l10n))).isFalse();
      check(
        isEnabled(tester, find.text(l10n.onboardingSyncJoinTitle)),
      ).isFalse();
      check(isEnabled(tester, find.text(l10n.onboardingSyncLater))).isFalse();

      hold.complete();
      await settleIo(tester);
      check(harness.store.writeCount).equals(1);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });
  });

  group('auto-join during load', () {
    late SyncHarness harness;
    final existing = SyncCredentials.generate();
    setUp(() async {
      harness = await SyncHarness.open(existing: existing, load: false);
    });
    tearDown(() => harness.close());

    testWidgets('joins the existing account instead of creating one', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);
      check(choice(l10n).evaluate()).isNotEmpty();

      await tapVisible(tester, choice(l10n));
      await settleIo(tester);

      check(harness.controller.isOn).isTrue();
      check(harness.store.writeCount).equals(0);
      // Joining while loading is not a failure to report.
      check(find.text(l10n.syncActionFailed).evaluate()).isEmpty();
      check(
        harness.store.synced.keys.toList(),
      ).deepEquals([existing.accountIdText]);
      check(harness.store.device?.accountId).equals(existing.accountIdText);
      // The page now reports sync as on instead of leaving.
      check(find.text(l10n.onboardingSyncOnMessage).evaluate()).isNotEmpty();
      check(find.text('hub-route').evaluate()).isEmpty();
      check(
        find.text(l10n.onboardingCarouselGetStarted).evaluate(),
      ).isNotEmpty();
    });
  });

  group('with sync on', () {
    late SyncHarness harness;
    setUp(() async {
      harness = await SyncHarness.open();
      await harness.controller.turnOn();
    });
    tearDown(() => harness.close());

    testWidgets('says so, offers no choices, and Get started finishes', (
      tester,
    ) async {
      await pumpCarousel(tester, harness);
      await toLastPage(tester);
      final l10n = l10nOf(tester);

      check(find.text(l10n.onboardingSyncOnMessage).evaluate()).isNotEmpty();
      check(choice(l10n).evaluate()).isEmpty();
      check(find.text(l10n.onboardingSyncJoinTitle).evaluate()).isEmpty();
      check(find.text(l10n.onboardingSyncLater).evaluate()).isEmpty();

      await tester.tap(find.text(l10n.onboardingCarouselGetStarted));
      await settleIo(tester);
      check(prefs.getBool(_completedKey)).equals(true);
      check(find.text('hub-route').evaluate()).isNotEmpty();
    });

    testWidgets('on state fits 320x568 at 2x text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await pumpCarousel(tester, harness);
      await toLastPage(tester);

      check(tester.takeException()).isNull();
    });
  });

  group('layout', () {
    late SyncHarness harness;
    setUp(() async => harness = await SyncHarness.open());
    tearDown(() => harness.close());

    for (final locale in const [Locale('en'), Locale('ja')]) {
      testWidgets('sync page fits 320x568 at 2x text in $locale, '
          'actions reachable', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.localesTestValue = [locale];
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        await pumpCarousel(tester, harness);
        await toLastPage(tester);
        final l10n = l10nOf(tester);

        await scrollTo(tester, find.text(l10n.onboardingSyncLater));
        await scrollTo(tester, find.text(l10n.onboardingSyncJoinTitle));
        await scrollTo(tester, find.text(l10n.onboardingPageSyncTitle));
        check(tester.takeException()).isNull();
      });
    }
  });
}
