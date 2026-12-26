import 'package:audiflow_core/audiflow_core.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../controllers/sync_view_providers.dart';
import '../widgets/sync_labels.dart';

/// Device sync settings (plan M6d): turn sync on or join another device
/// while off; status, adding a device, the device list (tap this device to
/// rename it, another to remove it, M6g), and turning off while on.
class SyncSettingsScreen extends ConsumerWidget {
  const SyncSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(syncStatusProvider);
    final on = switch (status.phase) {
      SyncPhase.unavailable || SyncPhase.off => false,
      _ => true,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDeviceSyncTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: LayoutConstants.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.only(top: Spacing.sm, bottom: Spacing.xl),
            children: on
                ? _onSections(context, ref, status)
                : _offSections(context, ref),
          ),
        ),
      ),
    );
  }

  List<Widget> _offSections(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return [
      GroupedSection(
        separatorIndent: SettingsRow.separatorIndentWithIcon,
        footer: l10n.syncIntro,
        children: [
          SettingsRow(
            icon: Symbols.cloud_sync,
            title: l10n.syncTurnOn,
            subtitle: l10n.syncTurnOnSubtitle,
            onTap: () => _turnOn(context, ref),
          ),
          SettingsRow(
            icon: Symbols.qr_code_scanner,
            title: l10n.syncJoin,
            subtitle: l10n.syncJoinSubtitle,
            trailing: const SettingsTrailing.chevron(),
            onTap: () => context.go(AppRoutes.settingsDeviceSyncJoin),
          ),
        ],
      ),
    ];
  }

  List<Widget> _onSections(
    BuildContext context,
    WidgetRef ref,
    SyncStatus status,
  ) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(syncControllerProvider);
    final devices = ref.watch(syncDevicesProvider);
    final ownId = controller.deviceId;
    final names = ref.watch(syncDeviceNameMapProvider).value ?? const {};
    // A device no name has reached yet shows the one it enrolled with.
    String nameOf(SyncDevice device) => names[device.deviceId] ?? device.name;
    final failure = status.phase == SyncPhase.failed
        ? syncFailureText(l10n, status.failure)
        : null;

    return [
      GroupedSection(
        header: l10n.syncStatusHeader,
        footer: failure,
        children: [SettingsRow(title: syncPhaseLabel(l10n, status.phase))],
      ),
      const SizedBox(height: Spacing.lg),
      GroupedSection(
        separatorIndent: SettingsRow.separatorIndentWithIcon,
        children: [
          SettingsRow(
            icon: Symbols.qr_code_2,
            title: l10n.syncAddDevice,
            subtitle: l10n.syncAddDeviceSubtitle,
            trailing: const SettingsTrailing.chevron(),
            onTap: () => context.go(AppRoutes.settingsDeviceSyncAdd),
          ),
        ],
      ),
      const SizedBox(height: Spacing.lg),
      GroupedSection(
        header: l10n.syncDevicesHeader,
        footer: devices.isEmpty
            ? l10n.syncDevicesEmpty
            : (1 < devices.length
                  ? l10n.syncDevicesFooter
                  : l10n.syncDevicesFooterAlone),
        separatorIndent: SettingsRow.separatorIndentWithIcon,
        children: [
          for (final device in devices)
            SettingsRow(
              icon: device.platform == 'ios'
                  ? Symbols.phone_iphone
                  : Symbols.phone_android,
              title: nameOf(device),
              subtitle: device.deviceId == ownId ? l10n.syncThisDevice : null,
              onTap: device.deviceId == ownId
                  ? () => _rename(context, ref, device.deviceId, nameOf(device))
                  : () => _remove(context, ref, device, nameOf(device)),
            ),
        ],
      ),
      const SizedBox(height: Spacing.lg),
      GroupedSection(
        separatorIndent: SettingsRow.separatorIndentWithIcon,
        children: [
          SettingsRow(
            icon: Symbols.sync_disabled,
            title: l10n.syncTurnOff,
            onTap: () => _turnOff(context, ref),
          ),
        ],
      ),
    ];
  }

  /// Set from a tap on Turn On Sync until its confirmation closes: the
  /// account check before the dialog takes a storage read, and taps during
  /// it would each stack another dialog.
  static bool _confirmingTurnOn = false;

  Future<void> _turnOn(BuildContext context, WidgetRef ref) async {
    if (_confirmingTurnOn) return;
    _confirmingTurnOn = true;
    try {
      await _confirmTurnOn(context, ref);
    } finally {
      _confirmingTurnOn = false;
    }
  }

  Future<void> _confirmTurnOn(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final splits = await ref.read(syncControllerProvider).knowsAnAccount();
    if (!context.mounted) return;
    if (splits) return _turnOnSeparately(context, ref);
    final confirmed = await _confirm(
      context,
      title: l10n.syncTurnOnConfirmTitle,
      content: l10n.syncTurnOnConfirmContent,
      action: l10n.syncTurnOn,
    );
    if (!confirmed || !context.mounted) return;
    await runSyncAction(context, ref, (c) => c.turnOn());
  }

  /// The user's devices already share an account: a new one would leave
  /// this device out of it, which is rarely what they mean, so joining is
  /// offered alongside and starting anyway is marked destructive.
  Future<void> _turnOnSeparately(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<_TurnOnChoice>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          icon: Icon(Symbols.warning, color: scheme.error),
          title: Text(l10n.syncTurnOnSplitTitle),
          content: Text(l10n.syncTurnOnSplitContent),
          // Stacked full width: joining is the likely intent, so it leads;
          // starting anyway reads as the destructive way out.
          actionsOverflowDirection: VerticalDirection.down,
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, _TurnOnChoice.join),
                child: Text(l10n.syncTurnOnJoinInstead),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () =>
                    Navigator.pop(dialogContext, _TurnOnChoice.startNew),
                child: Text(l10n.syncTurnOnSplitAction),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l10n.commonCancel),
              ),
            ),
          ],
        );
      },
    );
    if (!context.mounted) return;
    switch (choice) {
      case _TurnOnChoice.join:
        context.go(AppRoutes.settingsDeviceSyncJoin);
      case _TurnOnChoice.startNew:
        await runSyncAction(context, ref, (c) => c.turnOn());
      case null:
        return;
    }
  }

  Future<void> _turnOff(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.syncTurnOffTitle,
      content: l10n.syncTurnOffContent,
      action: l10n.syncTurnOffAction,
    );
    if (!confirmed || !context.mounted) return;
    await runSyncAction(context, ref, (c) => c.turnOff());
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String deviceId,
    String current,
  ) async {
    final l10n = AppLocalizations.of(context);
    // Read up front: the screen, and with it ref, may be gone by the time
    // the dialog closes.
    final names = ref.read(syncDeviceNamesProvider);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(current: current),
    );
    if (name == null || !context.mounted) return;
    await runSyncAction(
      context,
      ref,
      (_) => names.rename(deviceId, name),
      failure: l10n.syncRenameFailed,
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    SyncDevice device,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Checked before asking: a confirmation that then cannot run would
    // only disappoint.
    if (ref.read(syncStatusProvider).phase != SyncPhase.connected) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncRemoveNeedsConnection)),
      );
      return;
    }
    final confirmed = await _confirm(
      context,
      title: l10n.syncRemoveTitle(name),
      content: l10n.syncRemoveContent,
      action: l10n.syncRemoveAction,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final removed = await runSyncAction(
      context,
      ref,
      (c) => c.revokeDevice(device.deviceId),
      failure: l10n.syncRemoveFailed,
    );
    if (!removed) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.syncRemoved(name))));
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String content,
    required String action,
    bool destructive = false,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogContext).colorScheme.error,
                    foregroundColor: Theme.of(
                      dialogContext,
                    ).colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

enum _TurnOnChoice { join, startNew }

/// Asks for this device's name; pops the trimmed name, or null when
/// cancelled.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.current});

  final String current;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.current)
    // Selected whole: most renames replace the model name outright.
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.current.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.syncRenameTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: SyncDeviceNames.maxLength,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: l10n.syncRenameLabel),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => FilledButton(
            // A blank name would leave the row with nothing to show.
            onPressed: _controller.text.trim().isEmpty ? null : _save,
            child: Text(l10n.syncRenameAction),
          ),
        ),
      ],
    );
  }
}
