import 'package:freezed_annotation/freezed_annotation.dart';

import '../../feed/models/episode.dart';
import '../models/playback_history.dart';

part 'episode_with_progress.freezed.dart';

/// Episode combined with its playback progress.
///
/// Used for displaying episodes with progress indicators.
@freezed
sealed class EpisodeWithProgress with _$EpisodeWithProgress {
  const EpisodeWithProgress._();

  const factory EpisodeWithProgress({
    required Episode episode,
    PlaybackHistory? history,
  }) = _EpisodeWithProgress;

  /// Returns true if the episode is played, including while it is being
  /// replayed.
  bool get isCompleted => history?.isPlayed ?? false;

  /// Returns true if the current listen has a resumable position. A replay
  /// of a played episode is both [isCompleted] and in progress.
  bool get isInProgress => history?.isInProgress ?? false;

  /// The episode's length: the one the player measured once it has played
  /// the episode, else the feed's, so rows agree with the player screen
  /// (issue #842). Null when neither is known.
  Duration? get duration {
    final measured = history?.measuredDuration;
    if (measured != null) return measured;
    final feedMs = episode.durationMs;
    return feedMs == null ? null : Duration(milliseconds: feedMs);
  }

  /// Returns the progress percentage (0.0 to 1.0).
  double? get progressPercent {
    if (history == null) return null;
    final duration = history!.durationMs;
    if (duration == null || duration == 0) return null;
    return history!.positionMs / duration;
  }

  /// Returns the remaining duration in milliseconds.
  int? get remainingMs {
    if (history == null) return null;
    final duration = history!.durationMs;
    if (duration == null) return null;
    return duration - history!.positionMs;
  }

  /// Returns the remaining duration as a [Duration].
  ///
  /// Null when there is no history or no recorded total duration.
  Duration? get remainingDuration {
    final ms = remainingMs;
    if (ms == null) return null;
    return Duration(milliseconds: ms);
  }

  /// Returns formatted remaining time (e.g., "18 min left").
  String? get remainingTimeFormatted {
    final remaining = remainingMs;
    if (remaining == null) return null;

    final minutes = (remaining / 60000).round();
    if (60 <= minutes) {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return mins == 0 ? '$hours hr left' : '$hours hr $mins min left';
    }
    return '$minutes min left';
  }
}
