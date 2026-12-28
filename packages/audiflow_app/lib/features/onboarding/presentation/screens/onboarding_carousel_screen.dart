import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../controllers/onboarding_completion_controller.dart';
import '../controllers/onboarding_sync_state.dart';
import '../controllers/sync_intro_store.dart';
import '../widgets/scrolling_page.dart';
import '../widgets/sync_choice_runner.dart';
import '../widgets/sync_page_view.dart';

/// Forced first-launch carousel introducing audiflow's core ideas:
/// search-first discovery, stations, smart playlists, and, in a build
/// with a sync relay, device sync.
///
/// Skip and Get Started both persist the completion flag and
/// navigate to the Getting Started hub. Every way out also records the
/// sync page as seen, so the sync intro for existing users never follows. The sync page replaces the
/// bottom button with its own choices while sync is off.
class OnboardingCarouselScreen extends ConsumerStatefulWidget {
  const OnboardingCarouselScreen({super.key});

  @override
  ConsumerState<OnboardingCarouselScreen> createState() =>
      _OnboardingCarouselScreenState();
}

class _OnboardingCarouselScreenState
    extends ConsumerState<OnboardingCarouselScreen>
    with SyncChoiceRunner {
  final _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onNextPressed(int total) {
    if (_currentPage < total - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  // Leaving the carousel by any exit counts as having met device sync:
  // Skip passes the sync page by unbuilt, and without this the launcher
  // shows it to a brand-new user on their next start (#843). Seen is
  // written first, so a crash in between leaves the carousel to run again
  // (where the page is on offer) rather than completed-but-not-seen,
  // which is exactly the state the launcher treats as an existing user.
  Future<void> _complete() async {
    // Read up front: the screen may be gone once the first write returns.
    final store = ref.read(syncIntroStoreProvider);
    final completion = ref.read(
      onboardingCompletionControllerProvider.notifier,
    );
    try {
      await store.markSeen();
    } on Object catch (error, stackTrace) {
      // Not worth holding the user here: the worst outcome is the sync
      // page showing once later, as it did before this was recorded.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'onboarding',
          context: ErrorDescription('while recording the sync page as seen'),
        ),
      );
    }
    await completion.markCompleted();
  }

  Future<void> _finish() async {
    await _complete();
    if (!mounted) return;
    // Drop the user onto the Getting Started hub so the migration pitch
    // and feature highlights stay actionable in the moment they finish
    // the carousel — landing on an empty Search tab loses that thread.
    context.go(AppRoutes.settingsGettingStarted);
  }

  Future<void> _startHere() => runChoice(SyncChoice.start, () async {
    if (await createSync()) await _finish();
  });

  Future<void> _joinOther() => runChoice(SyncChoice.join, () async {
    await _complete();
    if (!mounted) return;
    // The join screen is gated like the rest of settings.
    context.go(AppRoutes.settingsDeviceSyncJoin);
  });

  Future<void> _later() => runChoice(SyncChoice.later, _finish);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final syncState = ref.watch(onboardingSyncStateProvider);
    // While this device sets sync up, the page keeps showing the choices:
    // sync turning on a moment before the carousel ends must not flash the
    // "on" message.
    final shownSync = runningChoice == SyncChoice.start
        ? OnboardingSyncState.off
        : syncState;
    final pages = <Widget>[
      _OnboardingPageView(
        page: _OnboardingPage(
          icon: Symbols.search,
          title: l10n.onboardingPageSearchTitle,
          body: l10n.onboardingPageSearchBody,
        ),
      ),
      _OnboardingPageView(
        page: _OnboardingPage(
          icon: Symbols.queue_music,
          title: l10n.onboardingPageStationsTitle,
          body: l10n.onboardingPageStationsBody,
        ),
      ),
      _OnboardingPageView(
        page: _OnboardingPage(
          icon: Symbols.auto_awesome,
          title: l10n.onboardingPageSmartPlaylistsTitle,
          body: l10n.onboardingPageSmartPlaylistsBody,
        ),
      ),
      if (shownSync != OnboardingSyncState.unavailable)
        SyncPageView(
          state: shownSync,
          labels: SyncPageLabels.newUser(l10n),
          busy: runningChoice != null,
          onStart: _startHere,
          onJoin: _joinOther,
          onLater: _later,
        ),
    ];
    final last = pages.length - 1;
    // The page list can change while the carousel is open (the sync page
    // comes or goes); never leave the index past its end.
    final current = _currentPage < last ? _currentPage : last;
    if (current != _currentPage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _currentPage = current);
        if (_controller.hasClients) _controller.jumpToPage(current);
      });
    }
    final onSyncPage =
        shownSync != OnboardingSyncState.unavailable && current == last;
    // The choices on the sync page stand in for Skip and the bottom button.
    final choosing = onSyncPage && shownSync == OnboardingSyncState.off;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                // Kept in the layout, so the page does not jump.
                child: Visibility(
                  visible: !choosing,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: TextButton(
                    onPressed: _finish,
                    child: Text(l10n.onboardingCarouselSkip),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, i) => pages[i],
              ),
            ),
            _PageIndicator(count: pages.length, current: current),
            const SizedBox(height: 16),
            if (choosing)
              const SizedBox(height: 32)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _onNextPressed(pages.length),
                    child: Text(
                      current == last
                          ? l10n.onboardingCarouselGetStarted
                          : l10n.onboardingCarouselNext,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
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

class _OnboardingPage {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScrollingPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 144,
            height: 144,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              page.icon,
              size: 72,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 40),
          Text(
            page.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            page.body,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
