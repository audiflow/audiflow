import 'dart:async';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod/riverpod.dart';

import '../../../helpers/fake_app_settings_repository.dart';

const _url = 'https://cdn.example.com/episode.mp3';
const _otherUrl = 'https://cdn.example.com/other.mp3';
const _episodeId = 3;
const _otherEpisodeId = 4;
const _feedDuration = Duration(minutes: 9, seconds: 43);
const _realDuration = Duration(minutes: 11, seconds: 24);

final _episode = Episode()
  ..id = _episodeId
  ..podcastId = 1
  ..guid = 'guid-3'
  ..title = 'Episode'
  ..audioUrl = _url
  ..durationMs = _feedDuration.inMilliseconds;

final _otherEpisode = Episode()
  ..id = _otherEpisodeId
  ..podcastId = 1
  ..guid = 'guid-4'
  ..title = 'Other episode'
  ..audioUrl = _otherUrl
  ..durationMs = _feedDuration.inMilliseconds;

/// Loads instantly instead of playing audio, recording what it loads.
class _SilentAudioPlayer extends AudioPlayer {
  _SilentAudioPlayer() : super(handleInterruptions: false);

  final List<String> loadedUrls = [];

  @override
  Future<Duration?> setUrl(
    String url, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    loadedUrls.add(url);
    return _realDuration;
  }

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
  _HistoryRepository(this.read);

  final Future<PlaybackHistory?> Function(int episodeId) read;

  @override
  Future<PlaybackHistory?> getByEpisodeId(int episodeId) => read(episodeId);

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
  late _SilentAudioPlayer player;

  ProviderContainer containerReading(
    Future<PlaybackHistory?> Function(int episodeId) read,
  ) {
    player = _SilentAudioPlayer();
    final container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(
          FakeAppSettingsRepository(),
        ),
        analyticsServiceProvider.overrideWithValue(FakeAnalyticsService()),
        downloadServiceProvider.overrideWithValue(_NoDownloadService()),
        playbackHistoryRepositoryProvider.overrideWithValue(
          _HistoryRepository(read),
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

  ProviderContainer containerWith(PlaybackHistory? history) => containerReading(
    (episodeId) async => episodeId == _episodeId ? history : null,
  );

  Future<void> start(ProviderContainer container, Episode episode) => container
      .read(audioPlayerControllerProvider.notifier)
      .play(
        episode.audioUrl,
        metadata: NowPlayingInfo(
          episodeUrl: episode.audioUrl,
          episodeTitle: episode.title,
          podcastTitle: 'Podcast',
          totalDuration: _feedDuration,
          episode: episode,
          feedUrl: 'https://example.com/feed.xml',
        ),
      );

  Future<NowPlayingInfo?> play(ProviderContainer container) async {
    await start(container, _episode);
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

  group('a play superseded during the measured-length read', () {
    // The read of the episode's history is held open, so the stop or the
    // other play lands while the first play still waits on it.
    late Completer<PlaybackHistory?> heldRead;
    late ProviderContainer container;

    setUp(() {
      heldRead = Completer<PlaybackHistory?>();
      container = containerReading(
        (episodeId) =>
            episodeId == _episodeId ? heldRead.future : Future.value(null),
      );
    });

    test('does not bring a stopped episode back', () async {
      final first = start(container, _episode);
      await pumpEventQueue();
      await container.read(audioPlayerControllerProvider.notifier).stop();
      heldRead.complete(
        PlaybackHistory()
          ..episodeId = _episodeId
          ..durationMs = _realDuration.inMilliseconds,
      );
      await first;

      check(container.read(nowPlayingControllerProvider)).isNull();
      check(player.loadedUrls).isEmpty();
      check(container.read(audioPlayerControllerProvider)).isA<PlaybackIdle>();
    });

    test('does not overwrite the episode started after it', () async {
      final first = start(container, _episode);
      await pumpEventQueue();
      await start(container, _otherEpisode);
      heldRead.complete(
        PlaybackHistory()
          ..episodeId = _episodeId
          ..durationMs = _realDuration.inMilliseconds,
      );
      await first;

      check(
        container.read(nowPlayingControllerProvider)?.episodeUrl,
      ).equals(_otherUrl);
      check(player.loadedUrls).deepEquals([_otherUrl]);
    });
  });
}
