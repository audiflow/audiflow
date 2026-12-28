import 'dart:async';

import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/screens/episode_detail_screen.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_description_card.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/detail_hero_layout.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_detail_actions.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_detail_hero.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_pill_duration_label.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_playback_record.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Use l10n keys instead of hardcoded English strings so tests survive
  // copy changes without silent breakage.
  final l10n = AppLocalizationsEn();
  const testAudioUrl = 'https://example.com/episode.mp3';
  const testPodcastTitle = 'Test Podcast';

  final testEpisode = PodcastItem(
    parsedAt: DateTime(2026),
    sourceUrl: 'https://example.com/feed.xml',
    title: 'Test Episode Title',
    description: 'Test description',
    enclosureUrl: testAudioUrl,
    guid: 'test-guid-123',
    link: 'https://example.com/episode',
    duration: const Duration(minutes: 30),
    publishDate: DateTime(2026, 3, 15),
  );

  final testEpisodeWithProgress = EpisodeWithProgress(
    episode: Episode()
      ..id = 1
      ..podcastId = 100
      ..guid = 'test-guid-123'
      ..title = 'Test Episode Title'
      ..audioUrl = testAudioUrl
      ..durationMs = 1800000,
  );

  final testCompletedProgress = EpisodeWithProgress(
    episode: Episode()
      ..id = 1
      ..podcastId = 100
      ..guid = 'test-guid-123'
      ..title = 'Test Episode Title'
      ..audioUrl = testAudioUrl
      ..durationMs = 1800000,
    history: PlaybackHistory()
      ..id = 1
      ..episodeId = 1
      ..positionMs = 1800000
      ..durationMs = 1800000
      ..completedAt = DateTime(2026, 3, 20),
  );

  final testInProgressProgress = EpisodeWithProgress(
    episode: Episode()
      ..id = 1
      ..podcastId = 100
      ..guid = 'test-guid-123'
      ..title = 'Test Episode Title'
      ..audioUrl = testAudioUrl
      ..durationMs = 1800000,
    history: PlaybackHistory()
      ..id = 1
      ..episodeId = 1
      ..positionMs = 600000
      ..durationMs = 1800000,
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget buildTestWidget({
    PodcastItem? episode,
    EpisodeWithProgress? progress,
    String? itunesId,
    int? stationId,
    StationRepository? stations,
    bool loaded = false,
    QueueService? queue,
    DownloadTask? download,
    DownloadService? downloads,
    Stream<PlaybackHistory?>? histories,
    PlaybackState? playbackState,
    Stream<PlaybackProgress>? playback,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (download != null)
          episodeDownloadProvider.overrideWith(
            (ref, episodeId) => Stream.value(download),
          ),
        if (downloads != null)
          downloadServiceProvider.overrideWithValue(downloads),
        if (queue != null) queueServiceProvider.overrideWithValue(queue),
        if (stations != null)
          stationRepositoryProvider.overrideWithValue(stations),
        audioPlayerControllerProvider.overrideWith(
          () => playbackState != null
              ? _FixedStateAudioPlayerController(playbackState)
              : loaded
              ? _LoadedAudioPlayerController()
              : _FakeAudioPlayerController(),
        ),
        if (playback != null)
          playbackProgressStreamProvider.overrideWith((ref) => playback),
        episodeProgressProvider.overrideWith((ref, url) async => progress),
        episodePlaybackHistoryProvider.overrideWith(
          (ref, episodeId) => histories ?? Stream.value(progress?.history),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EpisodeDetailScreen(
          episode: episode ?? testEpisode,
          podcastTitle: testPodcastTitle,
          progress: progress,
          itunesId: itunesId,
          stationId: stationId,
        ),
      ),
    );
  }

  // The default 800x600 test view is tablet sized (shortest side 600), so
  // the shared cases run on a phone view, the layout most listeners get;
  // the tablet layout has its own group below.
  Future<void> pumpOnPhone(WidgetTester tester, Widget widget) {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(widget);
  }

  group('EpisodeDetailScreen', () {
    testWidgets('cancelling the queue clear records no station play', (
      tester,
    ) async {
      final stations = _RecordingStationRepository();
      await pumpOnPhone(
        tester,
        buildTestWidget(
          progress: testEpisodeWithProgress,
          stationId: 3,
          stations: stations,
          queue: _ConfirmingQueueService(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      check(stations.played).isEmpty();
    });

    testWidgets('a fresh play clears the queue without queuing others', (
      tester,
    ) async {
      final queue = _RecordingQueueService();
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress, queue: queue),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      // Let the bounded wait for playback to start time out.
      await tester.pump(const Duration(seconds: 31));

      check(queue.calls).deepEquals(['clearQueue']);
    });

    testWidgets('a fresh play without a progress snapshot clears the queue', (
      tester,
    ) async {
      final queue = _RecordingQueueService();
      await pumpOnPhone(tester, buildTestWidget(queue: queue));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 31));

      check(queue.calls).deepEquals(['clearQueue']);
    });

    testWidgets('play again restarts a loaded played episode', (tester) async {
      _LoadedAudioPlayerController.calls.clear();
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testCompletedProgress, loaded: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.episodeDetailPlayAgain));
      await tester.pumpAndSettle();

      check(
        _LoadedAudioPlayerController.calls,
      ).deepEquals(['seek 0', 'resume']);
    });

    testWidgets('resume keeps the position of an unfinished episode', (
      tester,
    ) async {
      _LoadedAudioPlayerController.calls.clear();
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testInProgressProgress, loaded: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.episodeDetailResume));
      await tester.pumpAndSettle();

      check(_LoadedAudioPlayerController.calls).deepEquals(['resume']);
    });

    testWidgets('playing an episode opened from a station records it', (
      tester,
    ) async {
      final stations = _RecordingStationRepository();
      await tester.pumpWidget(
        // Already loaded: a tap resumes, without the fresh-play timers.
        buildTestWidget(stationId: 3, stations: stations, loaded: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();

      check(stations.played).deepEquals([3]);
    });

    testWidgets('renders the full title once, selectable', (tester) async {
      await pumpOnPhone(tester, buildTestWidget());
      await tester.pumpAndSettle();

      final titles = tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .where((w) => w.data == 'Test Episode Title');
      check(titles.length).equals(1);
    });

    testWidgets('renders the podcast name and metadata line', (tester) async {
      await pumpOnPhone(tester, buildTestWidget());
      await tester.pumpAndSettle();

      check(find.text(testPodcastTitle).evaluate()).length.equals(1);
      check(find.text('Mar 15, 2026 · 30m').evaluate()).length.equals(1);
    });

    testWidgets('floating navigation carries share and more', (tester) async {
      await pumpOnPhone(tester, buildTestWidget(itunesId: '12345'));
      await tester.pumpAndSettle();

      check(find.byTooltip(l10n.shareEpisode).evaluate()).length.equals(1);
      check(
        find.byTooltip(l10n.episodeMoreActions).evaluate(),
      ).length.equals(1);
    });

    testWidgets('hides share when nothing can be shared', (tester) async {
      final unshareable = PodcastItem(
        parsedAt: DateTime(2026),
        sourceUrl: 'https://example.com/feed.xml',
        title: 'Test Episode Title',
        description: 'Test description',
        enclosureUrl: testAudioUrl,
      );
      await pumpOnPhone(tester, buildTestWidget(episode: unshareable));
      await tester.pumpAndSettle();

      check(find.byTooltip(l10n.shareEpisode).evaluate()).isEmpty();
    });
  });

  group('EpisodeDetailScreen hero length', () {
    testWidgets('shows the length a play measured next to the date', (
      tester,
    ) async {
      // The feed says 30 min; an earlier play measured the audio as 34,
      // the length the "left" label counts from.
      final measured = EpisodeWithProgress(
        episode: testEpisodeWithProgress.episode,
        history: PlaybackHistory()
          ..id = 1
          ..episodeId = 1
          ..positionMs = 600000
          ..durationMs = 34 * 60000,
      );
      await pumpOnPhone(tester, buildTestWidget(progress: measured));
      await tester.pumpAndSettle();

      check(find.text('Mar 15, 2026 · 34m').evaluate()).length.equals(1);
      check(find.text('Mar 15, 2026 · 30m').evaluate()).isEmpty();
    });

    testWidgets('shows the feed length before a play measured one', (
      tester,
    ) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(find.text('Mar 15, 2026 · 30m').evaluate()).length.equals(1);
    });
  });

  group('EpisodeDetailScreen primary pill', () {
    testWidgets('unplayed reads play with the duration', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(find.text('Play · 30m').evaluate()).length.equals(1);
    });

    testWidgets('in progress reads resume', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testInProgressProgress),
      );
      await tester.pumpAndSettle();

      check(find.text(l10n.episodeDetailResume).evaluate()).length.equals(1);
    });

    testWidgets('played reads play again', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testCompletedProgress),
      );
      await tester.pumpAndSettle();

      check(find.text(l10n.episodeDetailPlayAgain).evaluate()).length.equals(1);
    });
  });

  group('EpisodeDetailScreen progress line', () {
    Color lineFill(WidgetTester tester) =>
        tester.widget<ColoredBox>(find.byKey(ProgressLine.fillKey)).color;

    testWidgets('shows the played mark when completed', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testCompletedProgress),
      );
      await tester.pumpAndSettle();

      check(find.byType(EpisodeProgressStatus).evaluate()).length.equals(1);
      check(find.text(l10n.episodePillCompleted).evaluate()).length.equals(1);
      check(lineFill(tester)).equals(AppColors.light.inkTertiary);
    });

    testWidgets('shows the remaining time when in progress', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testInProgressProgress),
      );
      await tester.pumpAndSettle();

      check(find.byType(EpisodeProgressStatus).evaluate()).length.equals(1);
      check(find.text('20m left').evaluate()).length.equals(1);
      check(lineFill(tester)).equals(AppColors.light.accent);
    });

    testWidgets('is hidden while unplayed', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(find.byType(EpisodeProgressStatus).evaluate()).isEmpty();
    });
  });

  group('EpisodeDetailScreen live progress', () {
    late StreamController<PlaybackProgress> playback;

    setUp(() {
      playback = StreamController<PlaybackProgress>.broadcast();
      // Not awaited: closing waits on listeners the screen only drops later.
      addTearDown(() => unawaited(playback.close()));
    });

    PlaybackProgress tick(int seconds, {int durationSeconds = 1800}) =>
        PlaybackProgress(
          position: Duration(seconds: seconds),
          duration: Duration(seconds: durationSeconds),
          bufferedPosition: Duration.zero,
        );

    Future<void> pumpScreen(
      WidgetTester tester, {
      required PlaybackState state,
      EpisodeWithProgress? progress,
    }) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(
          progress: progress ?? testInProgressProgress,
          playbackState: state,
          playback: playback.stream,
        ),
      );
      // Not pumpAndSettle: the loading pill's spinner never settles.
      await tester.pump();
      await tester.pump();
    }

    Future<void> send(WidgetTester tester, PlaybackProgress value) async {
      playback.add(value);
      await tester.pump();
      await tester.pump();
    }

    double lineFraction(WidgetTester tester) => tester
        .widget<EpisodeProgressStatus>(find.byType(EpisodeProgressStatus))
        .fraction;

    Duration? lineRemaining(WidgetTester tester) => tester
        .widget<EpisodeProgressStatus>(find.byType(EpisodeProgressStatus))
        .remaining;

    testWidgets('follows the position while this episode plays', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
      );

      final first = tick(900);
      await send(tester, first);
      check(lineFraction(tester)).equals(first.knownFraction!);
      check(lineRemaining(tester)).equals(first.remaining);

      final second = tick(1200);
      await send(tester, second);
      check(lineFraction(tester)).equals(second.knownFraction!);
      check(
        find
            .text(
              l10n.episodePillRemaining(
                episodePillDurationLabel(second.remaining!, l10n),
              ),
            )
            .evaluate(),
      ).length.equals(1);
    });

    testWidgets('shows the line once a first play starts moving', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
        progress: testEpisodeWithProgress,
      );
      check(find.byType(EpisodeProgressStatus).evaluate()).isEmpty();

      final value = tick(60);
      await send(tester, value);

      check(lineFraction(tester)).equals(value.knownFraction!);
    });

    testWidgets('keeps the live position while paused', (tester) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.paused(episodeUrl: testAudioUrl),
      );

      final value = tick(1200);
      await send(tester, value);

      check(lineFraction(tester)).equals(value.knownFraction!);
    });

    testWidgets('ignores the position of another episode', (tester) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(
          episodeUrl: 'https://example.com/other.mp3',
        ),
      );

      await send(tester, tick(1200));

      check(
        lineFraction(tester),
      ).equals(testInProgressProgress.progressPercent!);
    });

    testWidgets('ignores the previous position while this episode loads', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.loading(episodeUrl: testAudioUrl),
      );

      await send(tester, tick(1200));

      check(
        lineFraction(tester),
      ).equals(testInProgressProgress.progressPercent!);
    });

    testWidgets('keeps the last position while this episode buffers', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
      );
      final value = tick(1200);
      await send(tester, value);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(EpisodeDetailScreen)),
      );
      (container.read(audioPlayerControllerProvider.notifier)
              as _FixedStateAudioPlayerController)
          .set(const PlaybackState.loading(episodeUrl: testAudioUrl));
      await tester.pump();

      check(lineFraction(tester)).equals(value.knownFraction!);
      check(lineRemaining(tester)).equals(value.remaining);
    });

    testWidgets('keeps the saved position until the start seek lands', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
      );

      await send(tester, tick(0));

      check(
        lineFraction(tester),
      ).equals(testInProgressProgress.progressPercent!);
      check(
        lineRemaining(tester),
      ).equals(testInProgressProgress.remainingDuration);
    });

    testWidgets('a rewind to the start while paused moves the line', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.paused(episodeUrl: testAudioUrl),
      );
      await send(tester, tick(1200));

      await send(tester, tick(0));

      check(find.byType(EpisodeProgressStatus).evaluate()).isEmpty();
    });

    testWidgets('falls back to the saved position until a duration is known', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
      );

      await send(tester, tick(5, durationSeconds: 0));

      check(
        lineFraction(tester),
      ).equals(testInProgressProgress.progressPercent!);
      check(
        lineRemaining(tester),
      ).equals(testInProgressProgress.remainingDuration);
    });

    testWidgets('a paused finished listen keeps the played mark', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: const PlaybackState.paused(episodeUrl: testAudioUrl),
        progress: testCompletedProgress,
      );

      await send(tester, tick(600));

      check(find.text(l10n.episodePillCompleted).evaluate()).length.equals(1);
    });

    testWidgets('a position tick rebuilds the line, not the screen', (
      tester,
    ) async {
      var screenBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is EpisodeDetailScreen) screenBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      await pumpScreen(
        tester,
        state: const PlaybackState.playing(episodeUrl: testAudioUrl),
      );
      final builds = screenBuilds;

      final value = tick(1200);
      await send(tester, value);

      check(lineFraction(tester)).equals(value.knownFraction!);
      check(screenBuilds).equals(builds);
    });
  });

  group('EpisodeDetailScreen action row', () {
    testWidgets('shows queue and download buttons for a saved episode', (
      tester,
    ) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(find.byTooltip(l10n.addToQueue).evaluate()).length.equals(1);
      check(find.byTooltip(l10n.downloadEpisode).evaluate()).length.equals(1);
      check(find.byTooltip(l10n.playNext).evaluate()).isEmpty();
    });

    testWidgets('the queue button offers play next or add to end', (
      tester,
    ) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(l10n.addToQueue));
      await tester.pumpAndSettle();

      check(find.text(l10n.playNext).evaluate()).length.equals(1);
      check(find.text(l10n.episodeDetailAddToEnd).evaluate()).length.equals(1);
    });

    testWidgets('leaves only the play pill for an unsaved episode', (
      tester,
    ) async {
      await pumpOnPhone(tester, buildTestWidget());
      await tester.pumpAndSettle();

      check(find.byType(EpisodeActionCircle).evaluate()).isEmpty();
      check(find.byType(EpisodePrimaryPill).evaluate()).length.equals(1);
    });
  });

  group('EpisodeDetailScreen more menu', () {
    Future<void> openMenu(
      WidgetTester tester,
      EpisodeWithProgress progress,
    ) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: progress, itunesId: '12345'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.episodeMoreActions));
      await tester.pumpAndSettle();
    }

    testWidgets('offers mark as played and open podcast', (tester) async {
      await openMenu(tester, testEpisodeWithProgress);

      check(find.byType(ActionMenu).evaluate()).length.equals(1);
      check(find.text(l10n.markAsPlayed).evaluate()).length.equals(1);
      check(
        find.text(l10n.episodeDetailOpenPodcast).evaluate(),
      ).length.equals(1);
    });

    testWidgets('a replay keeps mark as unplayed and offers resume', (
      tester,
    ) async {
      final replaying = EpisodeWithProgress(
        episode: testCompletedProgress.episode,
        history: PlaybackHistory()
          ..id = 1
          ..episodeId = 1
          ..positionMs = 600000
          ..durationMs = 1800000
          ..completedAt = DateTime(2026, 3, 20)
          ..isReplaying = true,
      );
      await openMenu(tester, replaying);

      check(find.text(l10n.markAsUnplayed).evaluate()).length.equals(1);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      check(find.text(l10n.episodeDetailResume).evaluate()).length.equals(1);
    });

    testWidgets('offers mark as unplayed for a played episode', (tester) async {
      await openMenu(tester, testCompletedProgress);

      check(find.text(l10n.markAsUnplayed).evaluate()).length.equals(1);
    });

    testWidgets('does not repeat the on-screen actions', (tester) async {
      await openMenu(tester, testEpisodeWithProgress);

      final menu = find.byType(ActionMenu);
      for (final label in [
        l10n.playNext,
        l10n.addToQueue,
        l10n.downloadEpisode,
        l10n.shareEpisode,
        l10n.removeDownload,
      ]) {
        check(
          find.descendant(of: menu, matching: find.text(label)).evaluate(),
        ).isEmpty();
      }
    });
  });

  group('EpisodeDetailScreen keep download', () {
    DownloadTask downloadTask(DownloadStatus status, DownloadOrigin origin) {
      return DownloadTask()
        ..id = 9
        ..episodeId = 1
        ..audioUrl = testAudioUrl
        ..status = status.toDbValue()
        ..origin = origin.dbValue
        ..createdAt = DateTime(2026);
    }

    Future<_KeepRecordingDownloadService> openMenu(
      WidgetTester tester,
      DownloadTask task,
    ) async {
      final downloads = _KeepRecordingDownloadService();
      await pumpOnPhone(
        tester,
        buildTestWidget(
          progress: testEpisodeWithProgress,
          download: task,
          downloads: downloads,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.episodeMoreActions));
      await tester.pumpAndSettle();
      return downloads;
    }

    Finder inMenu(String label) => find.descendant(
      of: find.byType(ActionMenu),
      matching: find.text(label),
    );

    testWidgets('keeps a completed auto download and confirms', (tester) async {
      final downloads = await openMenu(
        tester,
        downloadTask(const DownloadStatus.completed(), DownloadOrigin.auto),
      );

      check(inMenu(l10n.removeDownload).evaluate()).length.equals(1);
      await tester.tap(inMenu(l10n.downloadKeep));
      await tester.pumpAndSettle();

      check(downloads.keptIds).deepEquals([9]);
      check(find.text(l10n.downloadKept).evaluate()).length.equals(1);
    });

    testWidgets('offers keep for a pending auto download', (tester) async {
      await openMenu(
        tester,
        downloadTask(const DownloadStatus.pending(), DownloadOrigin.auto),
      );

      check(inMenu(l10n.downloadKeep).evaluate()).length.equals(1);
    });

    testWidgets('does not offer keep for a manual download', (tester) async {
      await openMenu(
        tester,
        downloadTask(const DownloadStatus.completed(), DownloadOrigin.manual),
      );

      check(inMenu(l10n.removeDownload).evaluate()).length.equals(1);
      check(inMenu(l10n.downloadKeep).evaluate()).isEmpty();
    });

    testWidgets('does not offer keep for a failed auto download', (
      tester,
    ) async {
      await openMenu(
        tester,
        downloadTask(const DownloadStatus.failed(), DownloadOrigin.auto),
      );

      check(inMenu(l10n.downloadKeep).evaluate()).isEmpty();
    });
  });

  group('EpisodeDetailScreen sections', () {
    testWidgets('shows the show notes card', (tester) async {
      await pumpOnPhone(tester, buildTestWidget());
      await tester.pumpAndSettle();

      check(find.byType(EpisodeDescriptionCard).evaluate()).length.equals(1);
      check(find.text(l10n.episodeDetailAbout).evaluate()).length.equals(1);
    });

    testWidgets('playback record shows placeholders before a play', (
      tester,
    ) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(
        find.text(l10n.episodeDetailPlaybackRecord).evaluate(),
      ).length.equals(1);
      check(
        find.text(EpisodePlaybackRecord.noValue).evaluate(),
      ).length.equals(4);
      check(find.text(l10n.statsNever).evaluate()).length.equals(2);
    });

    testWidgets('playback record shows the history values', (tester) async {
      await pumpOnPhone(
        tester,
        buildTestWidget(progress: testCompletedProgress),
      );
      await tester.pumpAndSettle();

      check(find.text(EpisodePlaybackRecord.noValue).evaluate()).isEmpty();
      // completedCount and playCount both default to 0.
      check(find.text('0 times').evaluate()).length.equals(2);
    });

    testWidgets('a history write updates the record, not the screen', (
      tester,
    ) async {
      final histories = StreamController<PlaybackHistory?>.broadcast();
      addTearDown(histories.close);
      var screenBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is EpisodeDetailScreen) screenBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      await tester.pumpWidget(
        buildTestWidget(
          progress: testInProgressProgress,
          histories: histories.stream,
        ),
      );
      await tester.pumpAndSettle();
      final builds = screenBuilds;

      histories.add(
        PlaybackHistory()
          ..episodeId = 1
          ..playCount = 4
          ..totalListenedMs = 120000,
      );
      await tester.pumpAndSettle();

      check(find.text(l10n.episodeDetailTimes(4)).evaluate()).length.equals(1);
      check(screenBuilds).equals(builds);
    });
  });

  group('EpisodeDetailScreen tablet layout', () {
    void useViewSize(WidgetTester tester, Size size) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Rect artworkRect(WidgetTester tester) =>
        tester.getRect(find.byKey(EpisodeDetailHero.artworkKey));
    Rect titleRect(WidgetTester tester) =>
        tester.getRect(find.byType(SelectableText));
    Finder pillInHero() => find.descendant(
      of: find.byType(EpisodeDetailHero),
      matching: find.byType(EpisodePrimaryPill),
    );

    testWidgets('a tablet puts the artwork left of the title', (tester) async {
      useViewSize(tester, const Size(820, 1180));
      await tester.pumpWidget(
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(artworkRect(tester).right).isLessThan(titleRect(tester).left);
      check(artworkRect(tester).size).equals(const Size(200, 200));
      // Square column: top inset 8 + artwork 200 + gap 24.
      check(
        tester.getSize(find.byKey(DetailHeroLayout.artworkColumnKey)),
      ).equals(const Size(232, 232));
      // The action row joins the right-hand column.
      check(pillInHero().evaluate()).length.equals(1);
    });

    testWidgets('a phone keeps the artwork above the title', (tester) async {
      useViewSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(artworkRect(tester).bottom).isLessThan(titleRect(tester).top);
      check(find.byKey(DetailHeroLayout.artworkColumnKey).evaluate()).isEmpty();
      check(pillInHero().evaluate()).isEmpty();
    });

    testWidgets('the play pill stops at its max width on a tablet', (
      tester,
    ) async {
      useViewSize(tester, const Size(1180, 820));
      await tester.pumpWidget(
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      check(
        tester.getSize(find.byType(EpisodePrimaryPill)).width,
      ).equals(EpisodePrimaryPill.maxWidth);
    });

    testWidgets('centers the pill and trails the buttons on a tablet', (
      tester,
    ) async {
      useViewSize(tester, const Size(1180, 820));
      await tester.pumpWidget(
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      final pill = tester.getRect(find.byType(EpisodePrimaryPill));
      final queue = tester.getRect(find.byType(EpisodeQueueCircle));
      final download = tester.getRect(find.byType(EpisodeDownloadCircle));
      final row = tester.getRect(
        find
            .ancestor(
              of: find.byType(EpisodeQueueCircle),
              matching: find.byType(Row),
            )
            .first,
      );

      // Centered under the title and description, with the circles flush
      // with the row's end and clear of the pill.
      check(pill.center.dx).equals(row.center.dx);
      check(download.right).equals(row.right);
      check(queue.left - pill.right).isGreaterThan(Spacing.xl);
    });

    testWidgets('the play pill keeps its phone width beside the buttons', (
      tester,
    ) async {
      useViewSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestWidget(progress: testEpisodeWithProgress),
      );
      await tester.pumpAndSettle();

      // 390 - 2 * 20 gutter - 2 * (50 circle + 10 gap).
      check(tester.getSize(find.byType(EpisodePrimaryPill)).width).equals(230);
    });
  });
}

/// Minimal fake for AudioPlayerController that returns idle state.
class _FakeAudioPlayerController extends AudioPlayerController {
  @override
  PlaybackState build() => const PlaybackState.idle();

  @override
  Future<void> play(
    String url, {
    NowPlayingInfo? metadata,
    Duration? startAt,
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}

  @override
  bool isLoaded(String url, {int? episodeId}) => false;
}

class _RecordingStationRepository extends Fake implements StationRepository {
  final played = <int>[];

  @override
  Future<void> markPlayed(int id, {required DateTime at}) async =>
      played.add(id);
}

class _FixedStateAudioPlayerController extends _FakeAudioPlayerController {
  _FixedStateAudioPlayerController(this._state);

  final PlaybackState _state;

  @override
  PlaybackState build() => _state;

  void set(PlaybackState next) => state = next;
}

class _LoadedAudioPlayerController extends _FakeAudioPlayerController {
  /// Seek and resume calls in order, shared across instances of a test.
  static final calls = <String>[];

  @override
  bool isLoaded(String url, {int? episodeId}) => true;

  @override
  Future<void> seek(Duration position) async =>
      calls.add('seek ${position.inSeconds}');

  @override
  Future<void> resume() async => calls.add('resume');
}

/// Asks to confirm clearing the queue, so the test can cancel.
class _ConfirmingQueueService extends Fake implements QueueService {
  @override
  Future<bool> shouldConfirmAdhocReplace() async => true;
}

/// Records queue mutations so a test can check what a play changed.
class _RecordingQueueService extends Fake implements QueueService {
  final calls = <String>[];

  @override
  Future<bool> shouldConfirmAdhocReplace() async => false;

  @override
  Future<void> clearQueue() async => calls.add('clearQueue');

  @override
  Future<void> createAdhocQueue({
    required int startingEpisodeId,
    required String sourceContext,
    List<int>? siblingEpisodeIds,
    AutoPlayOrder? effectiveOrder,
  }) async => calls.add('createAdhocQueue');
}

class _KeepRecordingDownloadService implements DownloadService {
  final List<int> keptIds = [];

  @override
  Future<bool> keep(int taskId) async {
    keptIds.add(taskId);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
