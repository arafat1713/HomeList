import 'package:flutter/material.dart';
import '../models/app_role.dart';
import '../models/list_item.dart';
import '../theme/app_theme.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.role,
    required this.onToggleDone,
    required this.onEdit,
    required this.onDelete,
  });

  final ListItem item;
  final AppRole role;
  final VoidCallback onToggleDone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  bool get _isHome => role == AppRole.home;

  String _relativeTime(int millis) {
    if (millis <= 0) return '';
    final diff = DateTime.now().millisecondsSinceEpoch - millis;
    if (diff < 45000) return 'just now';
    final minutes = diff ~/ 60000;
    if (minutes < 60) return '${minutes}m ago';
    final hours = minutes ~/ 60;
    if (hours < 24) return '${hours}h ago';
    final days = hours ~/ 24;
    return '${days}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.outsideAccent;
    final hasQuantity = item.quantity.isNotEmpty;
    final hasNote = item.note.isNotEmpty;
    final timeLabel = item.done
        ? 'Done ${_relativeTime(item.updatedAt)}'
        : (item.updatedAt > item.createdAt + 2000
            ? 'Updated ${_relativeTime(item.updatedAt)}'
            : '');

    final cardContent = Material(
      color: item.done ? AppColors.surfaceMuted : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _isHome ? onEdit : onToggleDone,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: _isHome ? 14 : 16,
            vertical: _isHome ? 12 : 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.done
                  ? AppColors.border.withValues(alpha: 0.7)
                  : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Large check target for Outside role; compact status dot/check for Home role.
              if (!_isHome || item.done)
                Semantics(
                  button: !_isHome,
                  checked: item.done,
                  label: item.done
                      ? '${item.title}, completed'
                      : 'Mark ${item.title} as done',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    width: _isHome ? 26 : 30,
                    height: _isHome ? 26 : 30,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: item.done ? accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.done ? accent : AppColors.border,
                        width: item.done ? 2 : 2.2,
                      ),
                    ),
                    child: item.done
                        ? const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          )
                        : null,
                  ),
                )
              else
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(left: 4, right: 16),
                  decoration: BoxDecoration(
                    color: AppColors.homeAccent.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                  ),
                ),

              // Text details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: _isHome ? 15.5 : 16.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: item.done
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                              decoration: item.done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              decorationColor: AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (hasQuantity) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: item.done
                                  ? AppColors.border.withValues(alpha: 0.5)
                                  : role.tintColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.quantity,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: item.done
                                    ? AppColors.textMuted
                                    : role.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (hasNote) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.note,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: item.done
                              ? AppColors.textMuted
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Home role actions: Edit + Delete
              if (_isHome) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  color: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Edit item',
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  color: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete item',
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!_isHome) {
      return cardContent;
    }

    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.dangerTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.danger,
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: cardContent,
    );
  }
}
