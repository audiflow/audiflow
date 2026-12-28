import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../controllers/podcast_detail_controller.dart';

/// Shows [child] and tells the listener when the feed at [feedUrl] could
/// not be refreshed: the stored episodes stay listed, and a snackbar says
/// the list may be out of date (#841).
class PodcastRefreshFailedNotice extends ConsumerStatefulWidget {
  const PodcastRefreshFailedNotice({
    super.key,
    required this.feedUrl,
    required this.child,
  });

  final String feedUrl;
  final Widget child;

  @override
  ConsumerState<PodcastRefreshFailedNotice> createState() =>
      _PodcastRefreshFailedNoticeState();
}

class _PodcastRefreshFailedNoticeState
    extends ConsumerState<PodcastRefreshFailedNotice> {
  @override
  Widget build(BuildContext context) {
    ref.listen(podcastDetailProvider(widget.feedUrl), (_, next) {
      if (settledRefreshFailure(next) == null) return;
      _showNotice();
    });
    return widget.child;
  }

  void _showNotice() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    // Replaces rather than queues: a retry that fails again would
    // otherwise stack one notice per attempt.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.podcastDetailRefreshFailed),
          action: SnackBarAction(
            label: l10n.commonRetry,
            onPressed: () =>
                ref.invalidate(podcastDetailProvider(widget.feedUrl)),
          ),
        ),
      );
  }
}
