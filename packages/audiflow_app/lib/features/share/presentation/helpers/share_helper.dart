import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

Future<String?> buildEpisodeShareUrl({
  required ShareLinkBuilder shareLinkBuilder,
  required String? itunesId,
  required String? episodeGuid,
  required String? fallbackLink,
  Duration? startAt,
}) async {
  if (itunesId != null && episodeGuid != null) {
    final url = await shareLinkBuilder.buildEpisodeLink(
      itunesId: itunesId,
      episodeGuid: episodeGuid,
      startAt: startAt,
    );
    if (url != null) return url;
  }
  return fallbackLink;
}

/// The share sheet's anchor (needed on iPad): [context]'s on-screen bounds.
///
/// Call it while [context] is mounted; a menu that outlives its row
/// captures this before it opens.
Rect? shareOriginOf(BuildContext context) {
  final renderObject = context.findRenderObject();
  if (renderObject is! RenderBox) return null;
  final origin = renderObject.localToGlobal(Offset.zero);
  return origin & renderObject.size;
}

/// Shares an episode link anchored at [origin].
///
/// Takes the link builder and anchor rather than a context and ref, so a
/// caller whose widget may be gone by the tap (a row menu) can pass values
/// it captured while mounted.
Future<void> shareEpisode({
  required ShareLinkBuilder shareLinkBuilder,
  required Rect? origin,
  required String? itunesId,
  required String? episodeGuid,
  required String? fallbackLink,
  Duration? startAt,
}) async {
  final url = await buildEpisodeShareUrl(
    shareLinkBuilder: shareLinkBuilder,
    itunesId: itunesId,
    episodeGuid: episodeGuid,
    fallbackLink: fallbackLink,
    startAt: startAt,
  );
  if (url == null) return;
  await SharePlus.instance.share(
    ShareParams(uri: Uri.parse(url), sharePositionOrigin: origin),
  );
}

Future<void> sharePodcast({
  required BuildContext context,
  required WidgetRef ref,
  required String? itunesId,
}) async {
  if (itunesId == null) return;
  final origin = shareOriginOf(context);
  final url = await ref
      .read(shareLinkBuilderProvider)
      .buildPodcastLink(itunesId: itunesId);
  if (url == null) return;
  await SharePlus.instance.share(
    ShareParams(uri: Uri.parse(url), sharePositionOrigin: origin),
  );
}
