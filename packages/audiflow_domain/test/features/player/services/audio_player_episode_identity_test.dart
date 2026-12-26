import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod/riverpod.dart';

import '../../../helpers/fake_app_settings_repository.dart';

const _url = 'https://cdn.example.com/today.mp3';

/// The same show subscribed twice stores today's episode as two rows with
/// one audio URL. The URL lookup finds [_lookedUpId]; the listener tapped
/// [_tappedId].
const _lookedUpId = 7;
const _tappedId = 9;

Episode _episode(int id, {String audioUrl = _url}) => Episode()
  ..id = id
  ..podcastId = id
  ..guid = 'guid-$id'
  ..title = 'Today'
  ..audioUrl = audioUrl;

/// Loads instantly instead of playing audio.
class _SilentAudioPlayer extends AudioPlayer {
  _SilentAudioPlayer() : super(handleInterruptions: false);

  @override
  Future<Duration?> setUrl(
    String url, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async => const Duration(minutes: 10);

  @override
  Future<void> play() async {}

  @override
  Future<void> stop() async {}
}

class _TwinEpisodeRepository implements EpisodeRepository {
  @override
  Future<Episode?> getByAudioUrl(String audioUrl) async =>
      audioUrl == _url ? _episode(_lookedUpId) : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoDownloadService implements DownloadService {
  @override
  Future<String?> getLocalPath(int episodeId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _EmptyHistoryRepository implements PlaybackHistoryRepository {
  @override
  Future<PlaybackHistory?> getByEpisodeId(int episodeId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Records which episode each started listen is recorded under.
class _RecordingHistoryService implements PlaybackHistoryService {
  final List<int> started = [];
  final List<int> stopped = [];

  @override
  Future<void> onPlaybackStarted(int episodeId, int positionMs) async {
    started.add(episodeId);
  }

  @override
  Future<void> onPlaybackStopped(
    int episodeId,
    PlaybackProgress progress, {
    double speed = 1.0,
  }) async {
    stopped.add(episodeId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late _RecordingHistoryService historyService;
  late ProviderContainer container;

  setUp(() {
    final player = _SilentAudioPlayer();
    historyService = _RecordingHistoryService();
    container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(
          FakeAppSettingsRepository(),
        ),
        analyticsServiceProvider.overrideWithValue(FakeAnalyticsService()),
        episodeRepositoryProvider.overrideWithValue(_TwinEpisodeRepository()),
        downloadServiceProvider.overrideWithValue(_NoDownloadService()),
        playbackHistoryRepositoryProvider.overrideWithValue(
          _EmptyHistoryRepository(),
        ),
        playbackHistoryServiceProvider.overrideWithValue(historyService),
        playbackProgressProvider.overrideWithValue(
          const PlaybackProgress(
            position: Duration(minutes: 3),
            duration: Duration(minutes: 10),
            bufferedPosition: Duration(minutes: 4),
          ),
        ),
        audioPlayerProvider.overrideWith((ref) {
          ref.onDispose(player.dispose);
          return player;
        }),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> play({Episode? episode}) => container
      .read(audioPlayerControllerProvider.notifier)
      .play(
        _url,
        metadata: NowPlayingInfo(
          episodeUrl: _url,
          episodeTitle: 'Today',
          podcastTitle: 'News',
          feedUrl: 'https://example.com/feed.xml',
          episode: episode,
        ),
      );

  NowPlayingInfo? nowPlaying() => container.read(nowPlayingControllerProvider);

  test('records the listen under the episode the listener chose', () async {
    await play(episode: _episode(_tappedId));

    check(historyService.started).deepEquals([_tappedId]);
    check(nowPlaying()?.episode?.id).equals(_tappedId);
  });

  test('finds the episode by URL when the caller names none', () async {
    await play();

    check(historyService.started).deepEquals([_lookedUpId]);
    check(nowPlaying()?.episode?.id).equals(_lookedUpId);
  });

  test('ignores a given episode for a different URL', () async {
    await play(
      episode: _episode(_tappedId, audioUrl: 'https://cdn.example.com/old.mp3'),
    );

    check(historyService.started).deepEquals([_lookedUpId]);
    check(nowPlaying()?.episode?.id).equals(_lookedUpId);
  });

  test('saves the first row before switching to its twin', () async {
    await play(episode: _episode(_tappedId));
    await play(episode: _episode(_lookedUpId));

    check(historyService.stopped).deepEquals([_tappedId]);
    check(historyService.started).deepEquals([_tappedId, _lookedUpId]);
  });

  test('playing the same row again saves nothing first', () async {
    await play(episode: _episode(_tappedId));
    await play(episode: _episode(_tappedId));

    check(historyService.stopped).isEmpty();
  });

  test('a loaded row is not its twin', () async {
    await play(episode: _episode(_tappedId));
    final controller = container.read(audioPlayerControllerProvider.notifier);

    check(controller.isLoaded(_url)).isTrue();
    check(controller.isLoaded(_url, episodeId: _tappedId)).isTrue();
    check(controller.isLoaded(_url, episodeId: _lookedUpId)).isFalse();
  });
}
