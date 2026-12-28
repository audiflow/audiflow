import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/screens/episode_detail_screen.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/episode_list_tile.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/widgets/smart_playlist_episode_list_tile.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_app/routing/app_router.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _audioUrl = 'https://example.com/episode.mp3';
const _itunesId = '42';
const _shareUrl = 'https://audiflow.app/episodes/42/guid-7';
const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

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

class _FakeDownloadService extends Fake implements DownloadService {
  final downloaded = <int>[];
  final kept = <int>[];
  final deleted = <int>[];

  @override
  Future<DownloadTask?> downloadEpisode(int episodeId, {bool? wifiOnly}) async {
    downloaded.add(episodeId);
    return null;
  }

  @override
  Future<bool> keep(int taskId) async {
    kept.add(taskId);
    return true;
  }

  @override
  Future<void> delete(int taskId) async {
    deleted.add(taskId);
  }
}

class _FakeShareLinkBuilder extends Fake implements ShareLinkBuilder {
  @override
  Future<String?> buildEpisodeLink({
    required String itunesId,
    required String episodeGuid,
    Duration? startAt,
  }) async => _shareUrl;
}

class _IdleAudioPlayerController extends AudioPlayerController {
  @override
  PlaybackState build() => const PlaybackState.idle();
}

/// What a test can observe after removing the row under an open menu.
class _Harness {
  _Harness(this.queue, this.downloads, this.shares);

  final _FakeQueueService queue;
  final _FakeDownloadService downloads;
  final List<MethodCall> shares;
}

/// The row menu is a route above the list, so it stays open while the row
/// that opened it leaves the tree (scrolled away, or dropped by a refresh).
void main() {
  final l10n = AppLocalizationsEn();

  final episode = Episode()
    ..id = 7
    ..podcastId = 1
    ..guid = 'guid-7'
    ..title = 'Episode 7'
    ..audioUrl = _audioUrl;

  // An auto download that retention may remove, so the menu offers both
  // Keep download and Remove download.
  DownloadTask completedAutoDownload() => DownloadTask()
    ..id = 70
    ..episodeId = 7
    ..audioUrl = _audioUrl
    ..status = 3
    ..origin = DownloadOrigin.auto.dbValue
    ..createdAt = DateTime(2026);

  final tiles = <String, Widget Function()>{
    'EpisodeListTile': () => EpisodeListTile(
      episode: PodcastItem(
        parsedAt: DateTime(2026),
        sourceUrl: 'https://example.com/feed.xml',
        title: 'Episode 7',
        description: '',
        enclosureUrl: _audioUrl,
        guid: 'guid-7',
      ),
      podcastTitle: 'Podcast',
      showThumbnail: false,
      progress: EpisodeWithProgress(episode: episode),
      itunesId: _itunesId,
    ),
    'SmartPlaylistEpisodeListTile': () => SmartPlaylistEpisodeListTile(
      episode: episode,
      podcastTitle: 'Podcast',
      showThumbnail: false,
      itunesId: _itunesId,
    ),
  };

  for (final MapEntry(key: name, value: buildTile) in tiles.entries) {
    group('$name row menu after its row is unmounted', () {
      /// Opens the menu, then removes the row from under it.
      Future<_Harness> openMenuAndRemoveRow(
        WidgetTester tester, {
        DownloadTask? download,
      }) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final queue = _FakeQueueService();
        final downloads = _FakeDownloadService();
        final shares = <MethodCall>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          _shareChannel,
          (call) async {
            shares.add(call);
            return 'dev.fluttercommunity.plus/share/unavailable';
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            _shareChannel,
            null,
          ),
        );
        final showTile = ValueNotifier(true);
        addTearDown(showTile.dispose);

        // The app reaches these rows through go_router, and "Go to episode"
        // on an EpisodeListTile pushes a route relative to the current one.
        final router = GoRouter(
          initialLocation: '/podcast',
          routes: [
            GoRoute(
              path: '/podcast',
              builder: (context, _) => Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showTile,
                  builder: (context, show, _) =>
                      show ? buildTile() : const SizedBox.shrink(),
                ),
              ),
              routes: [
                GoRoute(
                  path: AppRoutes.episodeDetail,
                  builder: (context, state) =>
                      Text('detail ${state.pathParameters['episodeGuid']}'),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              queueServiceProvider.overrideWithValue(queue),
              downloadServiceProvider.overrideWithValue(downloads),
              shareLinkBuilderProvider.overrideWithValue(
                _FakeShareLinkBuilder(),
              ),
              audioPlayerControllerProvider.overrideWith(
                _IdleAudioPlayerController.new,
              ),
              currentPlayingEpisodeUrlProvider.overrideWithValue(null),
              isEpisodePlayingProvider.overrideWith((ref, _) => false),
              isEpisodeLoadingProvider.overrideWith((ref, _) => false),
              episodeDownloadProvider.overrideWith(
                (ref, _) => Stream.value(download),
              ),
              episodeHasTranscriptProvider.overrideWith(
                (ref, _) async => false,
              ),
              episodeProgressProvider.overrideWith((ref, _) async => null),
              episodePlaybackHistoryProvider.overrideWith(
                (ref, _) => Stream.value(null),
              ),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Episode 7').first);
        await tester.pumpAndSettle();
        check(find.text('Play next').evaluate()).length.equals(1);

        showTile.value = false;
        await tester.pumpAndSettle();
        return _Harness(queue, downloads, shares);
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
        final harness = await openMenuAndRemoveRow(tester);

        await tester.tap(find.text('Play next'));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(harness.queue.playedNext).deepEquals([7]);
        check(find.text(l10n.queuePlayingNext).evaluate()).length.equals(1);
      });

      testWidgets('still keeps the download and confirms it', (tester) async {
        final harness = await openMenuAndRemoveRow(
          tester,
          download: completedAutoDownload(),
        );

        await tester.tap(find.text(l10n.downloadKeep));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(harness.downloads.kept).deepEquals([70]);
        check(find.text(l10n.downloadKept).evaluate()).length.equals(1);
      });

      testWidgets('still starts the download', (tester) async {
        final harness = await openMenuAndRemoveRow(tester);

        await tester.tap(find.text(l10n.downloadEpisode));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(harness.downloads.downloaded).deepEquals([7]);
      });

      testWidgets('still removes the download after confirming', (
        tester,
      ) async {
        final harness = await openMenuAndRemoveRow(
          tester,
          download: completedAutoDownload(),
        );

        await tester.tap(find.text(l10n.removeDownload));
        await tester.pumpAndSettle();
        check(tester.takeException()).isNull();
        check(find.text(l10n.downloadDeleteTitle).evaluate()).length.equals(1);

        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(harness.downloads.deleted).deepEquals([70]);
        check(find.text(l10n.downloadDeleted).evaluate()).length.equals(1);
      });

      testWidgets('still shares the episode', (tester) async {
        final harness = await openMenuAndRemoveRow(tester);

        await tester.tap(find.text(l10n.shareEpisode));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        check(harness.shares).length.equals(1);
        final arguments =
            harness.shares.single.arguments as Map<Object?, Object?>;
        check(arguments['uri']).equals(_shareUrl);
      });

      testWidgets('still goes to the episode', (tester) async {
        await openMenuAndRemoveRow(tester);

        await tester.tap(find.text(l10n.goToEpisode));
        await tester.pumpAndSettle();

        check(tester.takeException()).isNull();
        final opened = name == 'EpisodeListTile'
            ? find.text('detail guid-7')
            : find.byType(EpisodeDetailScreen);
        check(opened.evaluate()).length.equals(1);
      });
    });
  }
}
