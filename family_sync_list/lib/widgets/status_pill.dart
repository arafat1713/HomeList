import 'package:flutter/material.dart';
import '../models/sync_status.dart';
import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
    this.onTap,
  });

  final SyncStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (dotColor, bgColor, textColor) = switch (status.state) {
      SyncState.live => (
          AppColors.success,
          AppColors.outsideTint,
          AppColors.outsideAccent,
        ),
      SyncState.connecting => (
          AppColors.textMuted,
          AppColors.surfaceMuted,
          AppColors.textSecondary,
        ),
      SyncState.offline => (
          AppColors.warning,
          AppColors.warningTint,
          AppColors.warning,
        ),
      SyncState.localDemo => (
          AppColors.warning,
          AppColors.warningTint,
          AppColors.warning,
        ),
      SyncState.error => (
          AppColors.danger,
          AppColors.dangerTint,
          AppColors.danger,
        ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                status.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
