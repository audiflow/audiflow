import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod/riverpod.dart';

import '../../../helpers/fake_app_settings_repository.dart';

const _url = 'https://cdn.example.com/episode.mp3';
const _episodeId = 3;
const _feedDuration = Duration(minutes: 9, seconds: 43);
const _realDuration = Duration(minutes: 11, seconds: 24);

final _episode = Episode()
  ..id = _episodeId
  ..podcastId = 1
  ..guid = 'guid-3'
  ..title = 'Episode'
  ..audioUrl = _url
  ..durationMs = _feedDuration.inMilliseconds;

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
  }) async => _realDuration;

  @override
  Future<void> play() async {}

  @override
  Future<void> stop() async {}
}

class _NoDownloadService implements DownloadService {
  @override
  Future<String?> getLocalPath(int episodeId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _HistoryRepository implements PlaybackHistoryRepository {
  _HistoryRepository(this.history);

  final PlaybackHistory? history;

  @override
  Future<PlaybackHistory?> getByEpisodeId(int episodeId) async =>
      episodeId == _episodeId ? history : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _QuietHistoryService implements PlaybackHistoryService {
  @override
  Future<void> onPlaybackStarted(int episodeId, int positionMs) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// The player screen shows the now-playing total until the audio loads,
/// so an episode played before must not show the feed's length first and
/// then jump to the real one (issue #842).
void main() {
  ProviderContainer containerWith(PlaybackHistory? history) {
    final player = _SilentAudioPlayer();
    final container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(
          FakeAppSettingsRepository(),
        ),
        analyticsServiceProvider.overrideWithValue(FakeAnalyticsService()),
        downloadServiceProvider.overrideWithValue(_NoDownloadService()),
        playbackHistoryRepositoryProvider.overrideWithValue(
          _HistoryRepository(history),
        ),
        playbackHistoryServiceProvider.overrideWithValue(
          _QuietHistoryService(),
        ),
        audioPlayerProvider.overrideWith((ref) {
          ref.onDispose(player.dispose);
          return player;
        }),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<NowPlayingInfo?> play(ProviderContainer container) async {
    await container
        .read(audioPlayerControllerProvider.notifier)
        .play(
          _url,
          metadata: NowPlayingInfo(
            episodeUrl: _url,
            episodeTitle: 'Episode',
            podcastTitle: 'Podcast',
            totalDuration: _feedDuration,
            episode: _episode,
            feedUrl: 'https://example.com/feed.xml',
          ),
        );
    return container.read(nowPlayingControllerProvider);
  }

  test('shows the duration measured on an earlier play', () async {
    final container = containerWith(
      PlaybackHistory()
        ..episodeId = _episodeId
        ..durationMs = _realDuration.inMilliseconds,
    );

    check((await play(container))?.totalDuration).equals(_realDuration);
  });

  test('shows the feed duration before any play measured one', () async {
    final container = containerWith(null);

    check((await play(container))?.totalDuration).equals(_feedDuration);
  });
}
