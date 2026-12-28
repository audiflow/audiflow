import 'package:audiflow_domain/audiflow_domain.dart'
    show
        EffectiveThumbnails,
        PlaybackLoading,
        SmartPlaylistEpisodeData,
        SmartPlaylistGroup,
        audioPlayerControllerProvider,
        playbackProgressProvider,
        presetByFeedUrlProvider,
        totalDurationMsOf;
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../controllers/podcast_detail_controller.dart';

/// [group]'s total length in ms as its rows show it: the episodes the
/// player measured count by that length (issue #846). Falls back to the
/// group's cached total, which holds the feed lengths, unless every one of
/// its episodes is in [episodeMap].
int? groupTotalDurationMs(
  SmartPlaylistGroup group,
  Map<int, SmartPlaylistEpisodeData> episodeMap,
) {
  final loaded = [for (final id in group.episodeIds) ?episodeMap[id]];
  // A map holding only part of the group (a fallback list of some of its
  // episodes) would sum less than the group; the cached total is closer.
  if (loaded.isEmpty || loaded.length < group.episodeIds.length) {
    return group.totalDurationMs;
  }
  return totalDurationMsOf(loaded);
}

/// Formats duration in ms using localized strings.
String? formatGroupDuration(int? totalMs, AppLocalizations l10n) {
  if (totalMs == null || totalMs == 0) return null;
  final minutes = totalMs ~/ 60000;
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  if (0 < hours) {
    return l10n.groupDurationHoursMinutes(hours, remainingMinutes);
  }
  return l10n.groupDurationMinutes(minutes);
}

/// Played state of a series row: how many episodes are finished and the
/// overall progress (finished episodes count 1, started ones their part).
class SeriesPlayback {
  const SeriesPlayback({
    required this.played,
    required this.total,
    required this.fraction,
    this.unfinishedShares = const {},
  });

  factory SeriesPlayback.of(
    Iterable<int> episodeIds,
    Map<int, SmartPlaylistEpisodeData> episodes,
  ) {
    var played = 0;
    var total = 0;
    var progress = 0.0;
    final unfinishedShares = <String, double>{};
    for (final id in episodeIds) {
      total++;
      final data = episodes[id];
      if (data == null) continue;
      final state = data.progress;
      if (state != null && state.isCompleted) {
        played++;
        progress += 1;
        continue;
      }
      final share = state != null && state.isInProgress
          ? (state.progressPercent ?? 0).clamp(0.0, 1.0)
          : 0.0;
      progress += share;
      unfinishedShares[data.episode.audioUrl] = share;
    }
    return SeriesPlayback(
      played: played,
      total: total,
      fraction: total == 0 ? 0 : progress / total,
      unfinishedShares: unfinishedShares,
    );
  }

  final int played;
  final int total;

  /// 0 when nothing has been started, 1 when every episode is played.
  final double fraction;

  /// Saved progress of each episode not yet finished, keyed by audio URL.
  ///
  /// A finished episode is left out so that replaying it does not pull the
  /// line back: it keeps counting as a whole episode.
  final Map<String, double> unfinishedShares;

  /// [fraction] with episode [url]'s saved share replaced by [live].
  double fractionWith(String url, double live) {
    final saved = unfinishedShares[url];
    if (saved == null) return fraction;
    final replaced = fraction + (live.clamp(0.0, 1.0) - saved) / total;
    return replaced.clamp(0.0, 1.0);
  }

  bool get started => 0 < fraction;
  bool get finished => 0 < total && total <= played;
}

/// Series row on the podcast's Series tab (redesign 4.2): artwork, name,
/// "N episodes · total time", played status, and a bottom-edge line once
/// the series has been started. Runs full width in a hairline-separated
/// list.
class InlineGroupCard extends ConsumerWidget {
  const InlineGroupCard({
    super.key,
    required this.group,
    required this.onTap,
    this.playback,
    this.prependSeasonNumber = false,
    this.feedUrl,
    this.playlistId,
    this.episodeCountOverride,
    this.totalDurationMsOverride,
  });

  final SmartPlaylistGroup group;
  final VoidCallback onTap;

  /// Played state; no status line when null.
  final SeriesPlayback? playback;
  final bool prependSeasonNumber;

  /// Feed URL of the parent podcast. When set together with
  /// [playlistId], the row resolves the `showThumbnail` flag
  /// from the matched smart playlist config.
  final String? feedUrl;

  /// Parent playlist id. See [feedUrl].
  final String? playlistId;

  /// When set, overrides `group.episodeIds.length` for the
  /// episode count display (used in perEpisode year mode).
  final int? episodeCountOverride;

  /// When set, overrides `group.totalDurationMs` for the
  /// duration display (used in split-by-year mode).
  final int? totalDurationMsOverride;

  static const _thumbnailSize = 60.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    final duration = formatGroupDuration(
      totalDurationMsOverride ?? group.totalDurationMs,
      l10n,
    );
    final count = l10n.groupEpisodeCount(
      episodeCountOverride ?? group.episodeIds.length,
    );
    final meta = duration == null ? count : '$count · $duration';
    final hasThumbnail =
        _resolveShowThumbnail(ref) && group.thumbnailUrl != null;
    final playback = this.playback;
    // Rows watch only which episode is loaded, so they skip playback ticks.
    final liveUrl = _liveUrl(ref, playback);
    final showsStarted = (playback?.started ?? false) || liveUrl != null;

    return InkWell(
      onTap: onTap,
      child: _SeriesLine(
        playback: playback,
        liveUrl: liveUrl,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.screenHorizontal,
            vertical: Spacing.rowVertical,
          ),
          child: Row(
            children: [
              if (hasThumbnail) ...[
                _thumbnail(colors),
                const SizedBox(width: Spacing.sm + Spacing.xs),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.formattedDisplayName(
                        parentPrependSeasonNumber: prependSeasonNumber,
                      ),
                      style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Spacing.xxs),
                    Text(
                      meta,
                      style: AppTextStyles.tabular(
                        AppTextStyles.meta.copyWith(color: colors.inkSecondary),
                      ),
                    ),
                    if (playback != null)
                      Text(
                        _status(playback, showsStarted, l10n),
                        style: AppTextStyles.caption.copyWith(
                          color: showsStarted
                              ? colors.accent
                              : colors.inkTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Icon(Icons.chevron_right, color: colors.inkTertiary),
            ],
          ),
        ),
      ),
    );
  }

  /// The loaded episode's URL when it counts toward this row's line.
  String? _liveUrl(WidgetRef ref, SeriesPlayback? playback) {
    if (playback == null || playback.unfinishedShares.isEmpty) return null;
    final url = ref.watch(currentPlayingEpisodeUrlProvider);
    return playback.unfinishedShares.containsKey(url) ? url : null;
  }

  String _status(
    SeriesPlayback playback,
    bool showsStarted,
    AppLocalizations l10n,
  ) {
    if (playback.finished) return l10n.seriesStatusPlayed;
    if (!showsStarted) return l10n.seriesStatusUnplayed;
    return l10n.seriesStatusPartlyPlayed(playback.played, playback.total);
  }

  Widget _thumbnail(AppColors colors) {
    return ClipRRect(
      borderRadius: AppBorders.artworkList,
      child: ArtworkImage(
        url: group.thumbnailUrl!,
        width: _thumbnailSize,
        height: _thumbnailSize,
        loading: const ArtworkLoadingIndicator(),
        placeholder: Container(
          width: _thumbnailSize,
          height: _thumbnailSize,
          color: colors.surfaceSunken,
          child: Icon(
            Icons.folder_outlined,
            size: 24,
            color: colors.inkQuaternary,
          ),
        ),
      ),
    );
  }

  bool _resolveShowThumbnail(WidgetRef ref) {
    final url = feedUrl;
    final id = playlistId;
    if (url == null || id == null) return true;

    final config = ref.watch(presetByFeedUrlProvider(url)).value;
    if (config == null) return true;

    final playlistDef = config.findPlaylist(id);
    if (playlistDef == null) return true;

    final groupDef = playlistDef.grouping.findStaticClassifier(group.id);

    return EffectiveThumbnails.groupCard(
      showEpisodeThumbnail: config.showEpisodeThumbnail,
      playlist: playlistDef,
      group: groupDef,
    );
  }
}

/// Helper for perEpisode year mode to carry filtered IDs
/// alongside the original group in inline view.
class YearFilteredInlineGroup {
  const YearFilteredInlineGroup({
    required this.group,
    required this.filteredEpisodeIds,
    this.earliestDate,
    this.latestDate,
    this.totalDurationMs,
  });

  final SmartPlaylistGroup group;
  final List<int> filteredEpisodeIds;

  /// Filtered earliest episode date (for split-by-year).
  final DateTime? earliestDate;

  /// Filtered latest episode date (for split-by-year).
  final DateTime? latestDate;

  /// Filtered total duration in ms (for split-by-year).
  final int? totalDurationMs;
}

/// The bottom-edge line of a series row.
///
/// [SeriesPlayback] is saved history, which only changes on a pause, a stop
/// or a completion, so while [liveUrl] is set the line follows the live
/// position instead. One widget serves both cases so that the row's content
/// is not remounted, and its artwork reloaded, when playback starts or stops.
class _SeriesLine extends ConsumerStatefulWidget {
  const _SeriesLine({
    required this.playback,
    required this.liveUrl,
    required this.child,
  });

  final SeriesPlayback? playback;
  final String? liveUrl;
  final Widget child;

  @override
  ConsumerState<_SeriesLine> createState() => _SeriesLineState();
}

class _SeriesLineState extends ConsumerState<_SeriesLine> {
  double? _lastLive;

  @override
  void didUpdateWidget(_SeriesLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveUrl != widget.liveUrl) _lastLive = null;
  }

  double? _fraction() {
    final playback = widget.playback;
    final url = widget.liveUrl;
    if (playback == null || url == null) return playback?.fraction;

    final live = ref.watch(playbackProgressProvider);
    final isLoading = ref.watch(
      audioPlayerControllerProvider.select((state) => state is PlaybackLoading),
    );
    final liveFraction = live?.knownFraction;
    // A buffer reports as loading, so the last reading is kept through it
    // rather than jumping back to the saved share. A first reading of zero
    // is not taken: the player reads zero after loading until the start seek
    // lands. Once a position has been read, zero is a real rewind.
    if (!isLoading &&
        live != null &&
        liveFraction != null &&
        (_lastLive != null || Duration.zero < live.position)) {
      _lastLive = liveFraction;
    }
    final last = _lastLive;
    return last == null ? playback.fraction : playback.fractionWith(url, last);
  }

  @override
  Widget build(BuildContext context) {
    final fraction = _fraction();
    return BottomEdgeProgress(
      fraction: ProgressLine.isStarted(fraction) ? fraction : null,
      completed: widget.playback?.finished ?? false,
      inset: Spacing.screenHorizontal,
      child: widget.child,
    );
  }
}
