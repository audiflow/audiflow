import '../../feed/models/episode.dart';

/// The length every view of an episode shows (issues #842, #846).
extension EpisodeLength on Episode {
  /// [measured], the length the player measured from the audio once a play
  /// has, else the feed's declared length (`itunes:duration`). Feeds often
  /// declare a length that differs from the file, so the measured one wins
  /// wherever it is known. Null when neither is known.
  Duration? lengthWith(Duration? measured) {
    if (measured != null) return measured;
    final feedMs = durationMs;
    return feedMs == null ? null : Duration(milliseconds: feedMs);
  }
}
