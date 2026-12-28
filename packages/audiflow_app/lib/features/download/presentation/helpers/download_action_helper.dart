import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';

/// What the download actions need from the widget that offers them, looked
/// up once while that widget is mounted.
///
/// An episode row menu outlives the row that opened it (scrolled away, list
/// refreshed), so the row captures this before opening the sheet; looking
/// anything up through the row on tap would hit an unmounted element.
final class DownloadActionHost {
  const DownloadActionHost({
    required this.container,
    required this.messenger,
    required this.navigator,
    required this.l10n,
  });

  /// Captures from [context]; call it while [context] is mounted.
  factory DownloadActionHost.of(BuildContext context) {
    return DownloadActionHost(
      container: ProviderScope.containerOf(context, listen: false),
      messenger: ScaffoldMessenger.of(context),
      // Root navigator: the one showDialog uses by default.
      navigator: Navigator.of(context, rootNavigator: true),
      l10n: AppLocalizations.of(context),
    );
  }

  /// Outlives the widget; the service is read from it on use, so merely
  /// opening a menu never builds it.
  final ProviderContainer container;

  DownloadService get downloadService =>
      container.read(downloadServiceProvider);

  /// Shows confirmations on the screen's scaffold.
  final ScaffoldMessengerState messenger;

  /// Hosts the delete confirmation dialog.
  final NavigatorState navigator;

  final AppLocalizations l10n;
}

/// Handles download status-based tap actions consistently across all widgets.
///
/// Centralizes the download lifecycle (start, cancel, pause, resume, retry,
/// delete) so that queue tiles, episode tiles, and detail screens share
/// identical behavior.
Future<void> handleDownloadTap({
  required DownloadActionHost host,
  required int episodeId,
  required DownloadTask? task,
}) async {
  final downloadService = host.downloadService;
  final messenger = host.messenger;
  final l10n = host.l10n;

  if (task == null) {
    await downloadService.downloadEpisode(episodeId);
    return;
  }

  switch (task.downloadStatus) {
    case DownloadStatusPending():
      await downloadService.cancel(task.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadCancelled)));
    case DownloadStatusDownloading():
      await downloadService.pause(task.id);
    case DownloadStatusPaused():
      await downloadService.resume(task.id);
    case DownloadStatusCompleted():
      showDownloadDeleteConfirmation(host: host, task: task);
    case DownloadStatusFailed():
      await downloadService.retry(task.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadRetrying)));
    case DownloadStatusCancelled():
      final result = await downloadService.downloadEpisode(episodeId);
      if (result != null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.downloadStarted)));
      }
  }
}

/// Keeps an auto download so retention never removes it, and confirms with
/// a snackbar when it actually changed.
///
/// The confirmation goes through [DownloadActionHost.messenger], so it still
/// shows when the menu that offered the action has closed meanwhile.
Future<void> keepDownload({
  required DownloadActionHost host,
  required DownloadTask task,
}) async {
  final kept = await host.downloadService.keep(task.id);
  if (!kept) return;
  host.messenger.showSnackBar(SnackBar(content: Text(host.l10n.downloadKept)));
}

/// Shows a confirmation dialog before deleting a completed download.
///
/// The dialog and the snackbar go through the captured navigator and
/// messenger: the widget that offered the action may be gone by then, and
/// the dialog's own context is unmounted after [Navigator.pop].
void showDownloadDeleteConfirmation({
  required DownloadActionHost host,
  required DownloadTask task,
}) {
  final l10n = host.l10n;
  final navigator = host.navigator;
  final messenger = host.messenger;
  if (!navigator.mounted) return;

  showDialog<void>(
    context: navigator.context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.downloadDeleteTitle),
      content: Text(l10n.downloadDeleteContent),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(dialogContext);
            await host.downloadService.delete(task.id);
            if (!messenger.mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.downloadDeleted)),
            );
          },
          child: Text(l10n.commonDelete),
        ),
      ],
    ),
  );
}
