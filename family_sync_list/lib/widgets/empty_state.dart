import 'package:flutter/material.dart';
import '../models/app_role.dart';
import '../theme/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.role,
    this.onAddPressed,
  });

  final AppRole role;
  final VoidCallback? onAddPressed;

  @override
  Widget build(BuildContext context) {
    final isHome = role == AppRole.home;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: role.tintColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                isHome
                    ? Icons.playlist_add_rounded
                    : Icons.check_circle_outline_rounded,
                size: 38,
                color: role.accentColor,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isHome ? 'Your shared list is empty' : 'Nothing to buy right now',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isHome
                  ? 'Add groceries or quick errands here. They will appear instantly on your partner\'s phone.'
                  : 'Items added from home will show up here in real time so you can tick them off.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
            if (isHome && onAddPressed != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAddPressed,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add First Item'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.homeAccent,
                  minimumSize: const Size(190, 48),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
