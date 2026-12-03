import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../../../sync/presentation/widgets/sync_labels.dart';
import '../controllers/onboarding_completion_controller.dart';
import '../controllers/onboarding_sync_state.dart';

/// Forced first-launch carousel introducing audiflow's core ideas:
/// search-first discovery, stations, smart playlists, and, in a build
/// with a sync relay, device sync.
///
/// Skip and Get Started both persist the completion flag and
/// navigate to the Getting Started hub. The sync page replaces the
/// bottom button with its own choices while sync is off.
class OnboardingCarouselScreen extends ConsumerStatefulWidget {
  const OnboardingCarouselScreen({super.key});

  @override
  ConsumerState<OnboardingCarouselScreen> createState() =>
      _OnboardingCarouselScreenState();
}

/// What the user picked on the sync page; at most one runs at a time.
enum _SyncAction { start, join, later }

class _OnboardingCarouselScreenState
    extends ConsumerState<OnboardingCarouselScreen> {
  final _controller = PageController();
  int _currentPage = 0;
  _SyncAction? _running;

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

  Future<void> _finish() async {
    await ref
        .read(onboardingCompletionControllerProvider.notifier)
        .markCompleted();
    if (!mounted) return;
    // Drop the user onto the Getting Started hub so the migration pitch
    // and feature highlights stay actionable in the moment they finish
    // the carousel — landing on an empty Search tab loses that thread.
    context.go(AppRoutes.settingsGettingStarted);
  }

  /// Runs one choice at a time. The choices stay disabled while the
  /// screen is left, but come back if [body] fails, so the user is never
  /// stuck on a page whose Skip is hidden.
  Future<void> _run(_SyncAction action, Future<void> Function() body) async {
    if (_running != null) return;
    setState(() => _running = action);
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

  Future<void> _startHere() => _run(_SyncAction.start, () async {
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
    if (!mounted) return;
    if (ok && created) {
      await _finish();
      return;
    }
    setState(() => _running = null);
  });

  Future<void> _joinOther() => _run(_SyncAction.join, () async {
    await ref
        .read(onboardingCompletionControllerProvider.notifier)
        .markCompleted();
    if (!mounted) return;
    // The join screen is gated like the rest of settings.
    context.go(AppRoutes.settingsDeviceSyncJoin);
  });

  Future<void> _later() => _run(_SyncAction.later, _finish);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final syncState = ref.watch(onboardingSyncStateProvider);
    // While this device sets sync up, the page keeps showing the choices:
    // sync turning on a moment before the carousel ends must not flash the
    // "on" message.
    final shownSync = _running == _SyncAction.start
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
        _SyncPageView(
          state: shownSync,
          busy: _running != null,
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
    return _ScrollingPage(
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

/// The device sync page: what sync does, then either the choices to start
/// or join it (off) or a note that it is on. Scrolls, so large text and
/// small screens never overflow.
class _SyncPageView extends StatelessWidget {
  const _SyncPageView({
    required this.state,
    required this.busy,
    required this.onStart,
    required this.onJoin,
    required this.onLater,
  });

  final OnboardingSyncState state;
  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onJoin;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final secondary = theme.colorScheme.onSurface.withValues(alpha: 0.75);

    Widget checkItem(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Row(
        children: [
          Icon(Symbols.check_circle, size: 20, color: colors.accent),
          const SizedBox(width: Spacing.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );

    Widget noteItem(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 20, color: secondary),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
          ),
        ],
      ),
    );

    return _ScrollingPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SyncIllustration(),
          const SizedBox(height: Spacing.lg),
          Text(
            l10n.onboardingPageSyncTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.md),
          checkItem(l10n.onboardingSyncSubscriptions),
          checkItem(l10n.onboardingSyncProgress),
          checkItem(l10n.onboardingSyncStations),
          const SizedBox(height: Spacing.sm),
          noteItem(Symbols.smartphone, l10n.onboardingSyncNotSynced),
          noteItem(Symbols.lock, l10n.onboardingSyncPrivacy),
          const SizedBox(height: Spacing.lg),
          switch (state) {
            OnboardingSyncState.on => Text(
              l10n.onboardingSyncOnMessage,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: secondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ChoiceCard(
                  title: l10n.onboardingSyncStartTitle,
                  subtitle: l10n.onboardingSyncStartSubtitle,
                  onTap: busy ? null : onStart,
                ),
                const SizedBox(height: Spacing.sm),
                _ChoiceCard(
                  title: l10n.onboardingSyncJoinTitle,
                  subtitle: l10n.onboardingSyncJoinSubtitle,
                  onTap: busy ? null : onJoin,
                ),
                const SizedBox(height: Spacing.xs),
                TextButton(
                  onPressed: busy ? null : onLater,
                  child: Text(l10n.onboardingSyncLater),
                ),
              ],
            ),
          },
        ],
      ),
    );
  }
}

/// Centers [child] when it fits and scrolls it when it does not, so large
/// text and small screens never overflow.
class _ScrollingPage extends StatelessWidget {
  const _ScrollingPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.xl,
          vertical: Spacing.md,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - 2 * Spacing.md,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// Two devices with the sync mark between them.
class _SyncIllustration extends StatelessWidget {
  const _SyncIllustration();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    Widget device() => Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        Symbols.smartphone,
        size: 36,
        color: theme.colorScheme.onPrimaryContainer,
      ),
    );

    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          device(),
          const SizedBox(width: Spacing.md),
          Icon(Symbols.sync, size: 32, color: colors.accent),
          const SizedBox(width: Spacing.md),
          device(),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: colors.hairline),
    );
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.rowVertical,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Spacing.xxs),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Icon(Symbols.chevron_right, color: colors.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
