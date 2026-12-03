import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../sync/presentation/controllers/sync_view_providers.dart';

part 'onboarding_sync_state.g.dart';

/// What the onboarding carousel's sync page has to offer right now.
enum OnboardingSyncState {
  /// This build has no relay: the carousel has no sync page.
  unavailable,

  /// Sync is off on this device: offer to start or join it.
  off,

  /// Sync is on, whether this device started the account or joined one
  /// (the same Apple ID's devices join at launch): nothing to choose.
  on,
}

/// [OnboardingSyncState] derived from the relay and the sync status.
@riverpod
OnboardingSyncState onboardingSyncState(Ref ref) {
  // Checked first: a build without a relay never builds the controller.
  if (ref.watch(syncRelayUrlProvider) == null) {
    return OnboardingSyncState.unavailable;
  }
  return switch (ref.watch(syncStatusProvider).phase) {
    SyncPhase.unavailable => OnboardingSyncState.unavailable,
    SyncPhase.off => OnboardingSyncState.off,
    SyncPhase.idle ||
    SyncPhase.connecting ||
    SyncPhase.connected ||
    SyncPhase.retrying ||
    SyncPhase.failed => OnboardingSyncState.on,
  };
}
