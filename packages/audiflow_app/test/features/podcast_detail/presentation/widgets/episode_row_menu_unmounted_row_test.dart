import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_list_tile.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/smart_playlist_episode_list_tile.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _audioUrl = 'https://example.com/episode.mp3';

class _FakeQueueService extends Fake implements QueueService {
  final playedNext = <int>[];

  @override
  Future<PlaybackQueue> getQueue() async => const PlaybackQueue();

  @override
  Stream<PlaybackQueue> watchQueue() => const Stream.empty();

  @override
  Future<QueueItem> playNext(int episodeId) async {
    playedNext.add(episodeId);
    return QueueItem()..episodeId = episodeId;
  }
}

/// The row menu is a route above the list, so it stays open while the row
/// that opened it leaves the tree (scrolled away, or dropped by a refresh).
void main() {
  final episode = Episode()
    ..id = 7
    ..podcastId = 1
    ..guid = 'guid-7'
    ..title = 'Episode 7'
    ..audioUrl = _audioUrl;

  final tiles = <String, Widget Function()>{
    'EpisodeListTile': () => EpisodeListTile(
      episode: PodcastItem(
        parsedAt: DateTime(2026),
        sourceUrl: 'https://example.com/feed.xml',
        title: 'Episode 7',
        description: '',
        enclosureUrl: _audioUrl,
      ),
      podcastTitle: 'Podcast',
      showThumbnail: false,
      progress: EpisodeWithProgress(episode: episode),
    ),
    'SmartPlaylistEpisodeListTile': () => SmartPlaylistEpisodeListTile(
      episode: episode,
      podcastTitle: 'Podcast',
      showThumbnail: false,
    ),
  };

  for (final MapEntry(key: name, value: buildTile) in tiles.entries) {
    group('$name row menu after its row is unmounted', () {
      /// Opens the menu, then removes the row from under it.
      Future<_FakeQueueService> openMenuAndRemoveRow(
        WidgetTester tester,
      ) async {
        final queue = _FakeQueueService();
        final showTile = ValueNotifier(true);
        addTearDown(showTile.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              queueServiceProvider.overrideWithValue(queue),
              currentPlayingEpisodeUrlProvider.overrideWithValue(null),
              isEpisodePlayingProvider.overrideWith((ref, _) => false),
              isEpisodeLoadingProvider.overrideWith((ref, _) => false),
              episodeDownloadProvider.overrideWith(
                (ref, _) => Stream.value(null),
              ),
              episodeHasTranscriptProvider.overrideWith(
                (ref, _) async => false,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showTile,
                  builder: (context, show, _) =>
                      show ? buildTile() : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Episode 7').first);
        await tester.pumpAndSettle();
        check(find.text('Play next').evaluate()).length.equals(1);

        showTile.value = false;
        await tester.pumpAndSettle();
        return queue;
      }

      testWidgets('rebuilds the sheet without touching the row', (
        tester,
      ) async {
        await openMenuAndRemoveRow(tester);

        // A window resize (rotation, split screen) rebuilds the open sheet.
        addTearDown(tester.view.reset);
        tester.view.physicalSize = tester.view.physicalSize * 0.8;
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(find.text('Play next').evaluate()).length.equals(1);
      });

      testWidgets('still queues the episode and confirms it', (tester) async {
        final queue = await openMenuAndRemoveRow(tester);

        await tester.tap(find.text('Play next'));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(queue.playedNext).deepEquals([7]);
        check(find.text('Playing next').evaluate()).length.equals(1);
      });
    });
  }
}
