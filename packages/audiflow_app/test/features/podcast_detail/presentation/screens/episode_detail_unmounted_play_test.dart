import 'dart:async';

import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/screens/episode_detail_screen.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _audioUrl = 'https://example.com/episode.mp3';

/// Holds each seek until the test releases it, and records what the play
/// button asked of the player.
class _GatedAudioPlayerController extends AudioPlayerController {
  _GatedAudioPlayerController({required this.loaded});

  final bool loaded;
  final calls = <String>[];
  final seekGate = Completer<void>();

  @override
  PlaybackState build() => const PlaybackState.idle();

  @override
  bool isLoaded(String url, {int? episodeId}) => loaded;

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek ${position.inSeconds}');
    await seekGate.future;
  }

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> play(
    String url, {
    NowPlayingInfo? metadata,
    Duration? startAt,
  }) async => calls.add('play $url');
}

/// Holds the queue clear until the test releases it.
class _GatedQueueService extends Fake implements QueueService {
  final clearGate = Completer<void>();

  @override
  Future<bool> shouldConfirmAdhocReplace() async => false;

  @override
  Future<void> clearQueue() => clearGate.future;
}

class _RecordingStationRepository extends Fake implements StationRepository {
  final played = <int>[];

  @override
  Future<void> markPlayed(int id, {required DateTime at}) async =>
      played.add(id);
}

/// The play button awaits the player (a seek) or the queue (a clear) before
/// it records the station play and starts playback; the screen can be
/// popped meanwhile, and the play must still go through.
void main() {
  final l10n = AppLocalizationsEn();

  final episode = PodcastItem(
    parsedAt: DateTime(2026),
    sourceUrl: 'https://example.com/feed.xml',
    title: 'Episode',
    description: 'Description',
    enclosureUrl: _audioUrl,
    guid: 'guid-1',
    duration: const Duration(minutes: 30),
  );

  EpisodeWithProgress progress({required bool completed}) =>
      EpisodeWithProgress(
        episode: Episode()
          ..id = 1
          ..podcastId = 100
          ..guid = 'guid-1'
          ..title = 'Episode'
          ..audioUrl = _audioUrl
          ..durationMs = 1800000,
        history: completed
            ? (PlaybackHistory()
                ..id = 1
                ..episodeId = 1
                ..positionMs = 1800000
                ..durationMs = 1800000
                ..completedAt = DateTime(2026, 3, 20))
            : null,
      );

  /// Shows the screen opened from station 3 until [showScreen] turns false.
  Future<void> pumpScreen(
    WidgetTester tester, {
    required ValueNotifier<bool> showScreen,
    required _GatedAudioPlayerController player,
    required _RecordingStationRepository stations,
    required EpisodeWithProgress progress,
    QueueService? queue,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          if (queue != null) queueServiceProvider.overrideWithValue(queue),
          stationRepositoryProvider.overrideWithValue(stations),
          audioPlayerControllerProvider.overrideWith(() => player),
          episodeProgressProvider.overrideWith((ref, url) async => progress),
          episodePlaybackHistoryProvider.overrideWith(
            (ref, episodeId) => Stream.value(progress.history),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ValueListenableBuilder<bool>(
            valueListenable: showScreen,
            builder: (context, show, _) => show
                ? EpisodeDetailScreen(
                    episode: episode,
                    podcastTitle: 'Podcast',
                    progress: progress,
                    stationId: 3,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('EpisodeDetailScreen play after the screen is gone', () {
    testWidgets('a play again still resumes and records the station play', (
      tester,
    ) async {
      final showScreen = ValueNotifier(true);
      addTearDown(showScreen.dispose);
      final player = _GatedAudioPlayerController(loaded: true);
      final stations = _RecordingStationRepository();
      await pumpScreen(
        tester,
        showScreen: showScreen,
        player: player,
        stations: stations,
        progress: progress(completed: true),
      );

      await tester.tap(find.text(l10n.episodeDetailPlayAgain));
      await tester.pump();
      check(player.calls).deepEquals(['seek 0']);

      showScreen.value = false;
      await tester.pumpAndSettle();
      player.seekGate.complete();
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(player.calls).deepEquals(['seek 0', 'resume']);
      check(stations.played).deepEquals([3]);
    });

    testWidgets('a fresh play still starts and records the station play', (
      tester,
    ) async {
      final showScreen = ValueNotifier(true);
      addTearDown(showScreen.dispose);
      final player = _GatedAudioPlayerController(loaded: false);
      final stations = _RecordingStationRepository();
      final queue = _GatedQueueService();
      await pumpScreen(
        tester,
        showScreen: showScreen,
        player: player,
        stations: stations,
        progress: progress(completed: false),
        queue: queue,
      );

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();

      showScreen.value = false;
      await tester.pumpAndSettle();
      queue.clearGate.complete();
      await tester.pumpAndSettle();
      // Let the bounded wait for playback to start time out.
      await tester.pump(const Duration(seconds: 31));

      check(tester.takeException()).isNull();
      check(player.calls).deepEquals(['play $_audioUrl']);
      check(stations.played).deepEquals([3]);
    });
  });
}
