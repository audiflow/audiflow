import 'dart:async';

import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/screens/episode_detail_screen.dart';
import 'package:audiflow_app/features/queue/presentation/widgets/queue_list_tile.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_app/l10n/app_localizations_en.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _audioUrl = 'https://example.com/episode.mp3';
const _itunesId = '42';
const _shareUrl = 'https://audiflow.app/episodes/42/guid-7';
const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

class _FakeDownloadService extends Fake implements DownloadService {
  final downloaded = <int>[];
  final kept = <int>[];
  final deleted = <int>[];
  final cancelled = <int>[];

  @override
  Future<DownloadTask?> downloadEpisode(int episodeId, {bool? wifiOnly}) async {
    downloaded.add(episodeId);
    return DownloadTask()
      ..id = 71
      ..episodeId = episodeId
      ..audioUrl = _audioUrl
      ..createdAt = DateTime(2026);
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

  @override
  Future<void> cancel(int taskId) async {
    cancelled.add(taskId);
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

class _FakeSubscriptionRepository extends Fake
    implements SubscriptionRepository {
  @override
  Future<Subscription?> getById(int id) async => null;
}

class _IdleAudioPlayerController extends AudioPlayerController {
  @override
  PlaybackState build() => const PlaybackState.idle();
}

/// What a test can observe after removing the row under an open menu.
class _Harness {
  _Harness(this.downloads, this.shares);

  final _FakeDownloadService downloads;
  final List<MethodCall> shares;
}

/// The queue row menu is a route above the list, so it stays open while the
/// row that opened it leaves the tree (playback advanced past it, or the
/// queue changed on another screen or device).
void main() {
  final l10n = AppLocalizationsEn();

  final item = QueueItemWithEpisode(
    queueItem: QueueItem()
      ..id = 5
      ..episodeId = 7
      ..position = 0
      ..addedAt = DateTime(2026),
    episode: Episode()
      ..id = 7
      ..podcastId = 1
      ..guid = 'guid-7'
      ..title = 'Episode 7'
      ..audioUrl = _audioUrl,
    itunesId: _itunesId,
  );

  // An auto download that retention may remove, so the menu offers both
  // Keep download and Delete download.
  DownloadTask completedAutoDownload() => DownloadTask()
    ..id = 70
    ..episodeId = 7
    ..audioUrl = _audioUrl
    ..status = 3
    ..origin = DownloadOrigin.auto.dbValue
    ..createdAt = DateTime(2026);

  /// Opens the menu, then removes the row from under it.
  Future<_Harness> openMenuAndRemoveRow(
    WidgetTester tester, {
    DownloadTask? download,
    Stream<DownloadTask?>? downloadUpdates,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          downloadServiceProvider.overrideWithValue(downloads),
          shareLinkBuilderProvider.overrideWithValue(_FakeShareLinkBuilder()),
          subscriptionRepositoryProvider.overrideWithValue(
            _FakeSubscriptionRepository(),
          ),
          audioPlayerControllerProvider.overrideWith(
            _IdleAudioPlayerController.new,
          ),
          currentPlayingEpisodeUrlProvider.overrideWithValue(null),
          isEpisodePlayingProvider.overrideWith((ref, _) => false),
          isEpisodeLoadingProvider.overrideWith((ref, _) => false),
          episodeDownloadProvider.overrideWith(
            (ref, _) => downloadUpdates ?? Stream.value(download),
          ),
          episodeHasTranscriptProvider.overrideWith((ref, _) async => false),
          episodeProgressProvider.overrideWith((ref, _) async => null),
          episodePlaybackHistoryProvider.overrideWith(
            (ref, _) => Stream.value(null),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: showTile,
              builder: (context, show, _) => show
                  ? CustomScrollView(
                      slivers: [
                        SliverReorderableList(
                          itemCount: 1,
                          onReorderItem: (_, _) {},
                          itemBuilder: (_, index) => QueueListTile(
                            key: const ValueKey(5),
                            item: item,
                            index: index,
                            onRemove: () {},
                            onTap: () {},
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Episode 7'));
    await tester.pumpAndSettle();
    check(find.text(l10n.goToEpisode).evaluate()).length.equals(1);

    showTile.value = false;
    await tester.pumpAndSettle();
    return _Harness(downloads, shares);
  }

  group('QueueListTile row menu after its row is unmounted', () {
    testWidgets('rebuilds the sheet without touching the row', (tester) async {
      await openMenuAndRemoveRow(tester);

      // A window resize (rotation, split screen) rebuilds the open sheet.
      addTearDown(tester.view.reset);
      tester.view.physicalSize = tester.view.physicalSize * 0.8;
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(find.text(l10n.goToEpisode).evaluate()).length.equals(1);
    });

    testWidgets('still goes to the episode', (tester) async {
      await openMenuAndRemoveRow(tester);

      await tester.tap(find.text(l10n.goToEpisode));
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(find.byType(EpisodeDetailScreen).evaluate()).length.equals(1);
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

    testWidgets('still starts the download and confirms it', (tester) async {
      final harness = await openMenuAndRemoveRow(tester);

      await tester.tap(find.text(l10n.queueMenuDownload));
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(harness.downloads.downloaded).deepEquals([7]);
      check(find.text(l10n.downloadStarted).evaluate()).length.equals(1);
    });

    testWidgets('still deletes the download after confirming', (tester) async {
      final harness = await openMenuAndRemoveRow(
        tester,
        download: completedAutoDownload(),
      );

      await tester.tap(find.text(l10n.queueMenuDeleteDownload));
      await tester.pumpAndSettle();
      check(tester.takeException()).isNull();
      check(find.text(l10n.downloadDeleteTitle).evaluate()).length.equals(1);

      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(harness.downloads.deleted).deepEquals([70]);
      check(find.text(l10n.downloadDeleted).evaluate()).length.equals(1);
    });

    testWidgets('follows the download and does what its label says', (
      tester,
    ) async {
      final updates = StreamController<DownloadTask?>();
      // Not awaited: close() waits for a listener to take the done event,
      // and the provider may have stopped listening by teardown.
      addTearDown(() => unawaited(updates.close()));
      updates.add(null);
      final harness = await openMenuAndRemoveRow(
        tester,
        downloadUpdates: updates.stream,
      );
      check(find.text(l10n.queueMenuDownload).evaluate()).length.equals(1);

      // A download for the episode is queued while the menu is open.
      updates.add(
        DownloadTask()
          ..id = 72
          ..episodeId = 7
          ..audioUrl = _audioUrl
          ..status = 0
          ..createdAt = DateTime(2026),
      );
      await tester.pumpAndSettle();
      check(find.text(l10n.queueMenuDownload).evaluate()).isEmpty();

      await tester.tap(find.text(l10n.queueMenuCancelDownload));
      await tester.pumpAndSettle();

      check(tester.takeException()).isNull();
      check(harness.downloads.cancelled).deepEquals([72]);
      check(harness.downloads.downloaded).isEmpty();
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
  });
}
