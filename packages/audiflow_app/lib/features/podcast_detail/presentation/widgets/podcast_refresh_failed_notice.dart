import 'dart:async';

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
  /// The failure this page has already told the listener about.
  Object? _shownFailure;

  /// The notice this page put up, while it is still showing.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _notice;
  ScaffoldMessengerState? _messenger;

  @override
  void dispose() {
    final notice = _notice;
    final messenger = _messenger;
    if (notice != null && messenger != null) {
      // The messenger is app-wide and a notice with an action stays until
      // dismissed, so it would outlive this page and offer a retry for a
      // screen that is gone. Closed after the frame: closing can rebuild
      // the messenger at once, which is not allowed while this page is
      // being unmounted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!messenger.mounted || !identical(_notice, notice)) return;
        notice.close();
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Checked on build rather than in a listener: a page opened while
    // another page keeps the feed alive reads an already settled failure,
    // which a listener never reports. Comparing with the failure already
    // shown keeps a rebuild from showing it again.
    final failure = settledRefreshFailure(
      ref.watch(podcastDetailProvider(widget.feedUrl)),
    );
    if (failure != null && !identical(failure, _shownFailure)) {
      _shownFailure = failure;
      // Showing a snackbar rebuilds the messenger, which cannot happen
      // while this page builds.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNotice());
    }
    return widget.child;
  }

  void _showNotice() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Replaces rather than queues: a retry that fails again would
    // otherwise stack one notice per attempt.
    messenger.hideCurrentSnackBar();
    final notice = messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.podcastDetailRefreshFailed),
        action: SnackBarAction(label: l10n.commonRetry, onPressed: _retry),
      ),
    );
    _messenger = messenger;
    _notice = notice;
    unawaited(
      notice.closed.then((_) {
        if (identical(_notice, notice)) _notice = null;
      }),
    );
  }

  void _retry() {
    // The notice can still be tapped while it slides out after this page
    // closed, when ref is no longer usable; nothing shows the feed then.
    if (!mounted) return;
    ref.invalidate(podcastDetailProvider(widget.feedUrl));
  }
}
