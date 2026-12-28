import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/podcast_refresh_failed_notice.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _feedUrl = 'https://example.com/feed.xml';

void main() {
  final l10n = AppLocalizationsEn();
  final notice = find.text(l10n.podcastDetailRefreshFailed);
  final retry = find.text(l10n.commonRetry);

  /// How many open pages show the feed; each is one notice widget.
  late ValueNotifier<int> pages;
  late int fetches;

  setUp(() {
    pages = ValueNotifier(1);
    fetches = 0;
  });
  tearDown(() => pages.dispose());

  /// Every fetch fails and falls back to the stored episodes, with a
  /// failure of its own.
  Future<void> pumpPages(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          podcastDetailProvider.overrideWith((ref, feedUrl) async {
            fetches++;
            return StoredParsedFeed(
              podcast: PodcastFeed(
                parsedAt: DateTime(2026),
                sourceUrl: feedUrl,
                title: 'Stored Show',
                description: '',
              ),
              episodes: const [],
              refreshError: Exception('offline $fetches'),
            );
          }),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: pages,
              builder: (context, count, _) => Column(
                children: [
                  for (var i = 0; i < count; i++)
                    PodcastRefreshFailedNotice(
                      feedUrl: _feedUrl,
                      child: Text('page $i'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void dismissNotice(WidgetTester tester) => tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();

  testWidgets('shows the notice once the stored feed settles', (tester) async {
    await pumpPages(tester);

    check(notice.evaluate()).length.equals(1);
  });

  testWidgets('retry refetches and reports the new failure', (tester) async {
    await pumpPages(tester);

    await tester.tap(retry);
    await tester.pumpAndSettle();

    check(fetches).equals(2);
    check(notice.evaluate()).length.equals(1);
  });

  testWidgets('a rebuild does not show the same failure again', (tester) async {
    await pumpPages(tester);
    dismissNotice(tester);
    await tester.pumpAndSettle();

    // Rebuilds the open page with the same settled feed.
    pages.value = 2;
    await tester.pumpAndSettle();
    dismissNotice(tester);
    await tester.pumpAndSettle();
    pages.value = 1;
    await tester.pumpAndSettle();

    check(notice.evaluate()).isEmpty();
  });

  testWidgets('a second page for the same feed shows the notice too', (
    tester,
  ) async {
    await pumpPages(tester);
    dismissNotice(tester);
    await tester.pumpAndSettle();

    // The first page keeps the settled feed alive, so the second one
    // reads it without a new fetch.
    pages.value = 2;
    await tester.pumpAndSettle();

    check(fetches).equals(1);
    check(notice.evaluate()).length.equals(1);
  });

  testWidgets('closing the page takes its notice away', (tester) async {
    await pumpPages(tester);

    pages.value = 0;
    await tester.pumpAndSettle();

    check(notice.evaluate()).isEmpty();
  });

  testWidgets('retry tapped as the page closes does nothing', (tester) async {
    await pumpPages(tester);

    pages.value = 0;
    await tester.pump();
    // The notice is still on screen, sliding out.
    await tester.tap(retry, warnIfMissed: false);
    await tester.pumpAndSettle();

    check(tester.takeException()).isNull();
    check(fetches).equals(1);
  });
}
