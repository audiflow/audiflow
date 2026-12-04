import 'package:audiflow_core/audiflow_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../controllers/onboarding_sync_state.dart';
import '../widgets/sync_choice_runner.dart';
import '../widgets/sync_page_view.dart';

/// The carousel's sync page on its own, shown once to someone who finished
/// the carousel before it had that page. Closing returns to where they were.
class SyncIntroScreen extends ConsumerStatefulWidget {
  const SyncIntroScreen({super.key});

  @override
  ConsumerState<SyncIntroScreen> createState() => _SyncIntroScreenState();
}

class _SyncIntroScreenState extends ConsumerState<SyncIntroScreen>
    with SyncChoiceRunner {
  void _close() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.search);

  Future<void> _startHere() => runChoice(SyncChoice.start, () async {
    if (!await createSync() || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).syncIntroStarted;
    _close();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  });

  void _joinOther() => context.go(AppRoutes.settingsDeviceSyncJoin);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final syncState = ref.watch(onboardingSyncStateProvider);
    // As in the carousel: no flash of the "on" message while leaving.
    final shown = runningChoice == SyncChoice.start
        ? OnboardingSyncState.off
        : syncState;
    final busy = runningChoice != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: l10n.syncIntroClose,
                icon: const Icon(Symbols.close),
                onPressed: busy ? null : _close,
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LayoutConstants.contentMaxWidth,
                  ),
                  child: SyncPageView(
                    state: shown,
                    labels: SyncPageLabels.existingUser(l10n),
                    busy: busy,
                    onStart: _startHere,
                    onJoin: _joinOther,
                    onLater: _close,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
