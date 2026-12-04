import 'dart:async';

import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../l10n/app_localizations.dart';
import '../controllers/onboarding_sync_state.dart';
import '../controllers/sync_intro_store.dart';
import 'scrolling_page.dart';

/// Wording of the two sync choices. A new user is asked how they use the
/// app; someone already using it is told which device picks which, since
/// starting on two devices makes two separate syncs.
class SyncPageLabels {
  SyncPageLabels.newUser(AppLocalizations l10n)
    : startTitle = l10n.onboardingSyncStartTitle,
      startSubtitle = l10n.onboardingSyncStartSubtitle,
      joinTitle = l10n.onboardingSyncJoinTitle,
      joinSubtitle = l10n.onboardingSyncJoinSubtitle;

  SyncPageLabels.existingUser(AppLocalizations l10n)
    : startTitle = l10n.syncIntroStartTitle,
      startSubtitle = l10n.syncIntroStartSubtitle,
      joinTitle = l10n.syncIntroJoinTitle,
      joinSubtitle = l10n.syncIntroJoinSubtitle;

  final String startTitle;
  final String startSubtitle;
  final String joinTitle;
  final String joinSubtitle;
}

/// The device sync page: what sync does, then either the choices to start
/// or join it (off) or a note that it is on. Scrolls, so large text and
/// small screens never overflow.
///
/// Being built counts as the user having seen it ([SyncIntroStore]).
class SyncPageView extends ConsumerStatefulWidget {
  const SyncPageView({
    required this.state,
    required this.labels,
    required this.busy,
    required this.onStart,
    required this.onJoin,
    required this.onLater,
    super.key,
  });

  final OnboardingSyncState state;
  final SyncPageLabels labels;
  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onJoin;
  final VoidCallback onLater;

  @override
  ConsumerState<SyncPageView> createState() => _SyncPageViewState();
}

class _SyncPageViewState extends ConsumerState<SyncPageView> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(syncIntroStoreProvider).markSeen().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'onboarding',
            context: ErrorDescription('while recording the sync page as seen'),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = widget.labels;
    final busy = widget.busy;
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

    return ScrollingPage(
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
          switch (widget.state) {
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
                  title: labels.startTitle,
                  subtitle: labels.startSubtitle,
                  onTap: busy ? null : widget.onStart,
                ),
                const SizedBox(height: Spacing.sm),
                _ChoiceCard(
                  title: labels.joinTitle,
                  subtitle: labels.joinSubtitle,
                  onTap: busy ? null : widget.onJoin,
                ),
                const SizedBox(height: Spacing.xs),
                TextButton(
                  onPressed: busy ? null : widget.onLater,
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
