import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../sync/presentation/widgets/sync_labels.dart';

/// What the user picked on the sync page; at most one runs at a time.
enum SyncChoice { start, join, later }

/// Runs the sync page's choices for the screen showing it.
mixin SyncChoiceRunner<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  SyncChoice? _running;

  SyncChoice? get runningChoice => _running;

  /// Runs one choice at a time. The choices stay disabled while the
  /// screen is left, but come back if [body] fails, so the user is never
  /// stuck on a page whose Skip is hidden.
  Future<void> runChoice(
    SyncChoice choice,
    Future<void> Function() body,
  ) async {
    if (_running != null) return;
    setState(() => _running = choice);
    try {
      await body();
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'onboarding',
          context: ErrorDescription('while leaving the sync page'),
        ),
      );
      if (mounted) setState(() => _running = null);
    }
  }

  /// Turns sync on from this device. True when that happened and the
  /// screen should leave; otherwise the choices are enabled again.
  Future<bool> createSync() async {
    var created = false;
    final ok = await runSyncAction(context, ref, (c) async {
      // Loading may already have joined the account the user's other
      // devices share; a second turnOn would be refused, and the page
      // should just report sync as on.
      await c.load();
      if (c.isOn) return;
      await c.turnOn();
      created = true;
    });
    if (!mounted) return false;
    if (ok && created) return true;
    setState(() => _running = null);
    return false;
  }
}
