import 'package:isar_community/isar.dart';

part 'episode.g.dart';

@collection
class Episode {
  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('guid')], unique: true)
  late int podcastId;

  late String guid;

  /// Names this episode identically on every device; see `episodeKeyFor`.
  /// Assigned once the podcast has a key and never changed afterwards,
  /// even when the storage [guid] is rewritten. Null until then.
  @Index()
  String? episodeKey;
  late String title;
  String? description;
  late String audioUrl;
  int? durationMs;
  DateTime? publishedAt;
  String? imageUrl;
  int? episodeNumber;
  int? seasonNumber;

  /// Rich HTML content from <content:encoded>.
  String? contentEncoded;

  /// iTunes summary (fallback for show notes).
  String? summary;

  /// Episode web page URL.
  String? link;

  /// URL of the chapters file linked by `<podcast:chapters>`.
  ///
  /// Only the link is stored during feed sync; the file is fetched the
  /// first time the episode's chapters are needed.
  String? chaptersUrl;

  /// MIME type of [chaptersUrl] as declared by the feed.
  String? chaptersType;

  /// Whether the feed marks this episode as explicit content.
  ///
  /// Sourced from the iTunes `<itunes:explicit>` element. Values `true`, `yes`,
  /// `1`, and `explicit` (Apple-spec literal) are treated as truthy
  /// (case-insensitive, whitespace-trimmed). All other values — including an
  /// absent tag (null `PodcastItem.isExplicit`) — map to `false`.
  bool itunesExplicit = false;

  /// Pre-sync favorite storage. Nothing writes it any more; only the copy
  /// into `EpisodeUserState` (`EpisodeUserStateAccess.copyLegacy`) reads
  /// it, for installs that update from before 2.4. Removed in #838.
  bool isFavorited = false;
  DateTime? favoritedAt;

  /// Whether this episode has been considered for auto-download enqueueing.
  ///
  /// Set to true after the auto-download path inspects the episode (regardless
  /// of whether a download was actually created — duplicates and disabled
  /// auto-download both still mark the episode processed). This makes
  /// auto-download idempotent across foreground and background sync paths so
  /// new episodes detected by either path are not lost.
  @Index()
  bool autoDownloadEnqueued = false;
}
