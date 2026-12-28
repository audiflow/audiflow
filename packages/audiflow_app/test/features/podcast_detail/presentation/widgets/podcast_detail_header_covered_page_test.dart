import 'package:audiflow_app/features/podcast_detail/presentation/widgets/podcast_detail_header.dart';
import 'package:audiflow_app/features/subscription/presentation/controllers/subscription_controller.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/routing/material_route.dart';
import 'package:audiflow_search/audiflow_search.dart';
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const podcast = Podcast(
    id: 'test-id',
    name: 'Test Podcast',
    artistName: 'Test Artist',
  );

  // A notification tap opens library -> podcast -> episode with one go().
  // When the library tab has no navigator yet, those pages are its initial
  // stack: nothing animates and the podcast page starts fully covered.
  testWidgets('selects text after starting under an opaque page', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/podcast/episode',
      routes: [
        materialRoute(
          path: '/podcast',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(
              child: PodcastDetailHeader(podcast: podcast),
            ),
          ),
          routes: [
            materialRoute(
              path: 'episode',
              builder: (_, _) => const Scaffold(body: Text('Episode')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionControllerProvider(
            podcast.id,
          ).overrideWith(_SubscribedController.new),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    check(tester.takeException()).isNull();
    check(find.text('Episode').evaluate()).length.equals(1);
    // Built, but offstage below the episode page.
    check(
      find.text('Test Podcast', skipOffstage: false).evaluate(),
    ).length.equals(1);

    router.pop();
    await tester.pumpAndSettle();

    // Copy goes through the platform clipboard; capturing it reads exactly
    // what the user would get, so a header part that is not selectable shows
    // up as missing text rather than passing on menu availability alone.
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final region = tester.state<SelectableRegionState>(
      find.byType(SelectableRegion),
    );
    region.selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
    region.contextMenuButtonItems
        .firstWhere((item) => item.type == ContextMenuButtonType.copy)
        .onPressed!();
    await tester.pumpAndSettle();

    check(tester.takeException()).isNull();
    check(copied).isNotNull()
      ..contains('Test Podcast')
      ..contains('Test Artist');
  });
}

class _SubscribedController extends SubscriptionController {
  @override
  Future<bool> build(String itunesId) async => true;
}
