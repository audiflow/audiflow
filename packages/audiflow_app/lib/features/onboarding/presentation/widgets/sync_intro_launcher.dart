import 'dart:async';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/app_router.dart';
import '../controllers/onboarding_completion_controller.dart';
import '../controllers/onboarding_sync_state.dart';
import '../controllers/sync_intro_store.dart';

/// Opens the sync page once for someone who finished onboarding before the
/// carousel had it, when they open the app themselves.
///
/// A launch in the background (car, feed refresh) waits until the app comes
/// to the front. A launch that leads somewhere (notification, link, file)
/// is left alone; the next time the app is opened tries again.
class SyncIntroLauncher extends ConsumerStatefulWidget {
  const SyncIntroLauncher({
    required this.router,
    required this.child,
    this.settleDelay = const Duration(seconds: 1),
    super.key,
  });

  final GoRouter router;
  final Widget child;

  /// Time for a notification tap, link, or file to reach the router.
  final Duration settleDelay;

  @override
  ConsumerState<SyncIntroLauncher> createState() => _SyncIntroLauncherState();
}

class _SyncIntroLauncherState extends ConsumerState<SyncIntroLauncher> {
  static const _tabRoots = {
    AppRoutes.search,
    AppRoutes.library,
    AppRoutes.queue,
    AppRoutes.settings,
  };

  AppLifecycleListener? _lifecycle;
  Timer? _settle;

  // The app is about to be opened: true at launch and after being hidden.
  // A system dialog closing also resumes the app, but is not an opening.
  bool _opening = true;

  @override
  void initState() {
    super.initState();
    if (ref.read(syncRelayUrlProvider) == null) return;
    // Someone in the carousel now meets the page there.
    if (!ref.read(onboardingCompletionControllerProvider)) return;
    if (ref.read(syncIntroStoreProvider).seen) return;
    _lifecycle = AppLifecycleListener(
      onResume: _onOpened,
      onHide: () {
        _opening = true;
        _settle?.cancel();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _inFront) _onOpened();
    });
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _settle?.cancel();
    super.dispose();
  }

  bool get _inFront =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _onOpened() {
    if (!_opening) return;
    _opening = false;
    _settle?.cancel();
    _settle = Timer(widget.settleDelay, () => unawaited(_showIfDue()));
  }

  Future<void> _showIfDue() async {
    try {
      // Sync reads as off until it has loaded.
      await ref.read(syncControllerProvider).load();
      if (!mounted || !_inFront) return;
      final store = ref.read(syncIntroStoreProvider);
      if (store.seen) return;
      switch (ref.read(onboardingSyncStateProvider)) {
        case OnboardingSyncState.unavailable:
          return;
        case OnboardingSyncState.on:
          // Nothing to introduce, not even after turning it off.
          await store.markSeen();
        case OnboardingSyncState.off:
          if (!_atTabRoot) return;
          unawaited(widget.router.push<void>(AppRoutes.syncIntro));
      }
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'onboarding',
          context: ErrorDescription('while opening the sync page'),
        ),
      );
    }
  }

  /// Nothing is open above a tab: no pushed screen, sheet, or dialog.
  bool get _atTabRoot {
    final delegate = widget.router.routerDelegate;
    final navigator = delegate.navigatorKey.currentState;
    if (navigator == null || navigator.canPop()) return false;
    final matches = delegate.currentConfiguration;
    return matches.isNotEmpty &&
        _tabRoots.contains(matches.last.matchedLocation);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
