import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';

/// Series and playlist totals add up the same per-episode length the rows
/// show: the measured one once a play has measured it (#846).
void main() {
  SmartPlaylistEpisodeData data(
    int id, {
    Duration? feed,
    Duration? measured,
    bool withProgress = true,
  }) {
    final episode = Episode()
      ..id = id
      ..podcastId = 1
      ..guid = 'g$id'
      ..title = 'Episode $id'
      ..audioUrl = 'https://example.com/$id.mp3'
      ..durationMs = feed?.inMilliseconds;
    return SmartPlaylistEpisodeData(
      episode: episode,
      progress: withProgress
          ? EpisodeWithProgress(
              episode: episode,
              history: measured == null
                  ? null
                  : (PlaybackHistory()
                      ..episodeId = id
                      ..durationMs = measured.inMilliseconds),
            )
          : null,
    );
  }

  group('SmartPlaylistEpisodeData.duration', () {
    test('is the measured length once known', () {
      check(
        data(
          1,
          feed: const Duration(minutes: 10),
          measured: const Duration(minutes: 12),
        ).duration,
      ).equals(const Duration(minutes: 12));
    });

    test('is the feed length before a play measured one', () {
      check(
        data(1, feed: const Duration(minutes: 10)).duration,
      ).equals(const Duration(minutes: 10));
    });

    test('is the feed length when no progress was loaded', () {
      check(
        data(
          1,
          feed: const Duration(minutes: 10),
          withProgress: false,
        ).duration,
      ).equals(const Duration(minutes: 10));
    });
  });

  group('totalDurationMsOf', () {
    test('adds measured lengths where known and feed lengths elsewhere', () {
      final total = totalDurationMsOf([
        data(
          1,
          feed: const Duration(minutes: 10),
          measured: const Duration(minutes: 12),
        ),
        data(2, feed: const Duration(minutes: 20)),
        data(3),
      ]);

      check(total).equals(const Duration(minutes: 32).inMilliseconds);
    });

    test('is null when no episode has a known length', () {
      check(totalDurationMsOf([data(1), data(2)])).isNull();
      check(totalDurationMsOf(const [])).isNull();
    });
  });
}
