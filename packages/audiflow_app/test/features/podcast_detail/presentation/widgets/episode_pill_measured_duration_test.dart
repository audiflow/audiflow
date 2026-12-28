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
// The feed declares 9:43; the player measured the file as 11:24.
const _feedDuration = Duration(minutes: 9, seconds: 43);
const _realDuration = Duration(minutes: 11, seconds: 24);

class _FakeQueueService extends Fake implements QueueService {
  @override
  Future<PlaybackQueue> getQueue() async => const PlaybackQueue();

  @override
  Stream<PlaybackQueue> watchQueue() => const Stream.empty();
}

/// Episode rows show the length the player measured once it is known, so
/// a row agrees with the player screen (issue #842).
void main() {
  final episode = Episode()
    ..id = 7
    ..podcastId = 1
    ..guid = 'guid-7'
    ..title = 'Episode 7'
    ..audioUrl = _audioUrl
    ..durationMs = _feedDuration.inMilliseconds;

  // Played earlier and taken back to the start, so the row is idle and
  // shows the total rather than the time left.
  PlaybackHistory measuredHistory() => PlaybackHistory()
    ..episodeId = 7
    ..durationMs = _realDuration.inMilliseconds;

  final tiles = <String, Widget Function(EpisodeWithProgress progress)>{
    'EpisodeListTile': (progress) => EpisodeListTile(
      episode: PodcastItem(
        parsedAt: DateTime(2026),
        sourceUrl: 'https://example.com/feed.xml',
        title: 'Episode 7',
        description: '',
        enclosureUrl: _audioUrl,
        guid: 'guid-7',
        duration: _feedDuration,
      ),
      podcastTitle: 'Podcast',
      showThumbnail: false,
      progress: progress,
    ),
    'SmartPlaylistEpisodeListTile': (progress) => SmartPlaylistEpisodeListTile(
      episode: episode,
      podcastTitle: 'Podcast',
      showThumbnail: false,
      progress: progress,
    ),
  };

  for (final MapEntry(key: name, value: buildTile) in tiles.entries) {
    group(name, () {
      Future<void> pumpTile(WidgetTester tester, PlaybackHistory? history) =>
          tester.pumpWidget(
            ProviderScope(
              overrides: [
                queueServiceProvider.overrideWithValue(_FakeQueueService()),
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
                  body: buildTile(
                    EpisodeWithProgress(episode: episode, history: history),
                  ),
                ),
              ),
            ),
          );

      testWidgets('shows the duration the player measured', (tester) async {
        await pumpTile(tester, measuredHistory());
        await tester.pumpAndSettle();

        check(find.text('11m').evaluate()).isNotEmpty();
        check(find.text('9m').evaluate()).isEmpty();
      });

      testWidgets('shows the feed duration before a play measured one', (
        tester,
      ) async {
        await pumpTile(tester, null);
        await tester.pumpAndSettle();

        check(find.text('9m').evaluate()).isNotEmpty();
      });
    });
  }
}
