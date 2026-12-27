import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/smart_playlist_episode_list_tile.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _audioUrl = 'https://example.com/episode.mp3';

/// Asks before replacing the queue, and records the queue it builds.
class _ConfirmingQueueService extends Fake implements QueueService {
  final adhocStarts = <int>[];

  @override
  Future<bool> shouldConfirmAdhocReplace() async => true;

  @override
  Future<void> createAdhocQueue({
    required int startingEpisodeId,
    required String sourceContext,
    List<int>? siblingEpisodeIds,
    AutoPlayOrder? effectiveOrder,
  }) async {
    adhocStarts.add(startingEpisodeId);
  }
}

class _RecordingAudioPlayerController extends AudioPlayerController {
  final played = <String>[];

  @override
  PlaybackState build() => const PlaybackState.idle();

  @override
  bool isLoaded(String url, {int? episodeId}) => false;

  @override
  Future<void> play(
    String url, {
    NowPlayingInfo? metadata,
    Duration? startAt,
  }) async {
    played.add(url);
  }
}

class _RecordingStationRepository extends Fake implements StationRepository {
  final played = <int>[];

  @override
  Future<void> markPlayed(int id, {required DateTime at}) async =>
      played.add(id);
}

class _RecordingAnalyticsService extends Fake implements AnalyticsService {
  final events = <AnalyticsEvent>[];

  @override
  Future<void> log(AnalyticsEvent event) async => events.add(event);
}

class _FakeInstallIdRepository extends Fake implements InstallIdRepository {
  @override
  Future<String> getOrCreate() async => 'install-1';
}

/// The replace-queue confirmation is a route above the list, so the row that
/// asked can leave the tree (dropped by a refresh) while it is open.
void main() {
  final l10n = AppLocalizationsEn();

  testWidgets('SmartPlaylistEpisodeListTile still plays from the station '
      'after its row is removed under the replace-queue dialog', (
    tester,
  ) async {
    final episode = Episode()
      ..id = 7
      ..podcastId = 1
      ..guid = 'guid-7'
      ..title = 'Episode 7'
      ..audioUrl = _audioUrl;
    final queue = _ConfirmingQueueService();
    final player = _RecordingAudioPlayerController();
    final stations = _RecordingStationRepository();
    final analytics = _RecordingAnalyticsService();
    final showTile = ValueNotifier(true);
    addTearDown(showTile.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          queueServiceProvider.overrideWithValue(queue),
          audioPlayerControllerProvider.overrideWith(() => player),
          stationRepositoryProvider.overrideWithValue(stations),
          analyticsServiceProvider.overrideWithValue(analytics),
          installIdRepositoryProvider.overrideWithValue(
            _FakeInstallIdRepository(),
          ),
          currentPlayingEpisodeUrlProvider.overrideWithValue(null),
          isEpisodePlayingProvider.overrideWith((ref, _) => false),
          isEpisodeLoadingProvider.overrideWith((ref, _) => false),
          episodeDownloadProvider.overrideWith((ref, _) => Stream.value(null)),
          episodeHasTranscriptProvider.overrideWith((ref, _) async => false),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: showTile,
              builder: (context, show, _) => show
                  ? SmartPlaylistEpisodeListTile(
                      episode: episode,
                      podcastTitle: 'Podcast',
                      showThumbnail: false,
                      stationName: 'Morning',
                      stationId: 3,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(EpisodePlayPill));
    await tester.pumpAndSettle();
    check(find.text(l10n.episodeReplaceQueueTitle).evaluate()).length.equals(1);

    showTile.value = false;
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.episodeReplace));
    await tester.pumpAndSettle();

    check(tester.takeException()).isNull();
    check(queue.adhocStarts).deepEquals([7]);
    check(player.played).deepEquals([_audioUrl]);
    check(stations.played).deepEquals([3]);
    check(analytics.events).length.equals(1);
    check(analytics.events.single).isA<StationPlayed>();
  });
}
