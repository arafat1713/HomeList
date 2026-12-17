import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_role.dart';
import '../models/supabase_config.dart';
import '../models/sync_status.dart';
import '../theme/app_theme.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.currentRole,
    required this.roomCode,
    required this.syncStatus,
    required this.isLocalDemo,
    this.supabaseConfig,
    required this.onSwitchRole,
    required this.onOpenRoomSetup,
  });

  final AppRole currentRole;
  final String roomCode;
  final SyncStatus syncStatus;
  final bool isLocalDemo;
  final SupabaseConfig? supabaseConfig;
  final ValueChanged<AppRole> onSwitchRole;
  final VoidCallback onOpenRoomSetup;

  static Future<void> show(
    BuildContext context, {
    required AppRole currentRole,
    required String roomCode,
    required SyncStatus syncStatus,
    required bool isLocalDemo,
    SupabaseConfig? supabaseConfig,
    required ValueChanged<AppRole> onSwitchRole,
    required VoidCallback onOpenRoomSetup,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SettingsSheet(
        currentRole: currentRole,
        roomCode: roomCode,
        syncStatus: syncStatus,
        isLocalDemo: isLocalDemo,
        supabaseConfig: supabaseConfig,
        onSwitchRole: onSwitchRole,
        onOpenRoomSetup: onOpenRoomSetup,
      ),
    );
  }

  Future<void> _copyRoomCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: roomCode));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Room code $roomCode copied')),
    );
  }

  Future<void> _copySetupBundle(BuildContext context) async {
    final config = supabaseConfig;
    if (config == null) return;
    final bundle = SupabaseConfig.encodeSetupBundle(
      config: config,
      roomCode: roomCode,
    );
    await Clipboard.setData(ClipboardData(text: bundle));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Setup code copied! Send it to the other phone and tap "Paste Setup Code".',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Shared room code card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.key_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Shared room code',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        roomCode,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _copyRoomCode(context),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ),

          if (!isLocalDemo && supabaseConfig != null) ...[
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => _copySetupBundle(context),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Copy 1-Tap Setup Code for Partner'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                backgroundColor: AppColors.outsideTint,
                foregroundColor: AppColors.outsideAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          const Text(
            'Switch role',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final role in AppRole.values) ...[
                if (role != AppRole.values.first) const SizedBox(width: 10),
                Expanded(
                  child: _SwitchChip(
                    role: role,
                    selected: role == currentRole,
                    onTap: () {
                      Navigator.of(context).pop();
                      if (role != currentRole) {
                        onSwitchRole(role);
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  isLocalDemo
                      ? Icons.phonelink_off_rounded
                      : Icons.cloud_done_outlined,
                  size: 20,
                  color: isLocalDemo ? AppColors.warning : AppColors.success,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLocalDemo ? 'Local Demo Mode' : 'Supabase Realtime',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        syncStatus.message ?? 'Status: ${syncStatus.label}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onOpenRoomSetup();
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(
              isLocalDemo
                  ? 'Connect Supabase server'
                  : 'Change Supabase project or room code',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchChip extends StatelessWidget {
  const _SwitchChip({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final AppRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? role.tintColor : AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? role.accentColor : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                role.icon,
                size: 18,
                color: selected ? role.accentColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  role.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? role.accentColor : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
