import 'dart:async';

import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [refreshPlayedStateViews] each time it is refreshed.
final _refresher = Provider.autoDispose<void>(refreshPlayedStateViews);

/// Emits merged episodeKeys on demand; nothing else of the controller is
/// read.
class _MergingController implements SyncController {
  final merges = StreamController<Set<String>>.broadcast();

  @override
  Stream<Set<String>> get episodesMerged => merges.stream;

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('syncedPlayedStateRefresh', () {
    const audioUrl = 'https://example.com/episode.mp3';

    Future<(ProviderContainer, _MergingController, int Function())> setUp({
      required Uri? relayUrl,
    }) async {
      var fetches = 0;
      final controller = _MergingController();
      addTearDown(controller.merges.close);
      final container = ProviderContainer(
        overrides: [
          syncRelayUrlProvider.overrideWithValue(relayUrl),
          syncControllerProvider.overrideWithValue(controller),
          episodeProgressProvider.overrideWith((ref, url) async {
            fetches++;
            return null;
          }),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        episodeProgressProvider(audioUrl),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(episodeProgressProvider(audioUrl).future);
      container.read(syncedPlayedStateRefreshProvider);
      return (container, controller, () => fetches);
    }

    test(
      'refetches played state when another device changes an episode',
      () async {
        final (container, controller, fetches) = await setUp(
          relayUrl: Uri.parse('https://relay.example.com'),
        );
        check(fetches()).equals(1);

        controller.merges.add({'episode-key'});
        await pumpEventQueue();
        await container.read(episodeProgressProvider(audioUrl).future);

        check(fetches()).equals(2);
      },
    );

    test('does nothing in a build without a relay', () async {
      final (container, controller, fetches) = await setUp(relayUrl: null);

      controller.merges.add({'episode-key'});
      await pumpEventQueue();
      await container.read(episodeProgressProvider(audioUrl).future);

      check(fetches()).equals(1);
    });
  });

  group('refreshPlayedStateViews', () {
    test('refetches the episode detail progress', () async {
      const audioUrl = 'https://example.com/episode.mp3';
      var fetches = 0;
      final container = ProviderContainer(
        overrides: [
          episodeProgressProvider.overrideWith((ref, url) async {
            fetches++;
            return null;
          }),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        episodeProgressProvider(audioUrl),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(episodeProgressProvider(audioUrl).future);
      check(fetches).equals(1);

      container.read(_refresher);
      await container.read(episodeProgressProvider(audioUrl).future);

      check(fetches).equals(2);
    });
  });
}
