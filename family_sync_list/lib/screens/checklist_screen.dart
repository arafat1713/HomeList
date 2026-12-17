import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_role.dart';
import '../models/list_item.dart';
import '../models/supabase_config.dart';
import '../models/sync_status.dart';
import '../services/list_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/item_editor_sheet.dart';
import '../widgets/item_tile.dart';
import '../widgets/status_pill.dart';
import 'settings_sheet.dart';

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({
    super.key,
    required this.repository,
    required this.role,
    this.supabaseConfig,
    required this.onSwitchRole,
    required this.onOpenRoomSetup,
  });

  final ListRepository repository;
  final AppRole role;
  final SupabaseConfig? supabaseConfig;
  final ValueChanged<AppRole> onSwitchRole;
  final VoidCallback onOpenRoomSetup;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  StreamSubscription<List<ListItem>>? _itemsSub;
  StreamSubscription<SyncStatus>? _statusSub;

  List<ListItem> _items = const [];
  SyncStatus _status = SyncStatus.connecting;
  bool _showDoneSection = true;

  bool get _isHome => widget.role == AppRole.home;

  @override
  void initState() {
    super.initState();
    _subscribe(widget.repository);
  }

  @override
  void didUpdateWidget(covariant ChecklistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _subscribe(widget.repository);
    }
  }

  void _subscribe(ListRepository repo) {
    _itemsSub?.cancel();
    _statusSub?.cancel();

    _itemsSub = repo.watchItems().listen((items) {
      if (!mounted) return;
      setState(() => _items = items);
    });

    _statusSub = repo.watchStatus().listen((status) {
      if (!mounted) return;
      setState(() => _status = status);
    });
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  Future<void> _addItem() async {
    final draft = await ItemEditorSheet.show(context);
    if (draft == null || !mounted) return;
    try {
      await widget.repository.addItem(
        title: draft.title,
        quantity: draft.quantity,
        note: draft.note,
        updatedBy: widget.role,
      );
    } catch (e) {
      _showError('Could not add item: $e');
    }
  }

  Future<void> _editItem(ListItem item) async {
    final draft = await ItemEditorSheet.show(context, existingItem: item);
    if (draft == null || !mounted) return;
    try {
      await widget.repository.updateItem(
        id: item.id,
        title: draft.title,
        quantity: draft.quantity,
        note: draft.note,
        updatedBy: widget.role,
      );
    } catch (e) {
      _showError('Could not update item: $e');
    }
  }

  Future<void> _toggleDone(ListItem item) async {
    HapticFeedback.lightImpact();
    try {
      await widget.repository.toggleDone(
        id: item.id,
        done: !item.done,
        updatedBy: widget.role,
      );
    } catch (e) {
      _showError('Could not update status: $e');
    }
  }

  Future<void> _deleteItem(ListItem item) async {
    try {
      await widget.repository.deleteItem(item.id);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Removed "${item.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              widget.repository.restoreItem(item).catchError((Object e) {
                _showError('Could not restore item: $e');
              });
            },
          ),
        ),
      );
    } catch (e) {
      _showError('Could not delete item: $e');
    }
  }

  Future<void> _clearDone(List<ListItem> doneItems) async {
    if (doneItems.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear completed items?'),
        content: Text(
          'Remove ${doneItems.length} ticked ${doneItems.length == 1 ? 'item' : 'items'} from the shared list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(88, 42),
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.repository.clearDone(doneItems.map((e) => e.id));
    } catch (e) {
      _showError('Could not clear items: $e');
    }
  }

  void _openSettings() {
    SettingsSheet.show(
      context,
      currentRole: widget.role,
      roomCode: widget.repository.roomCode,
      syncStatus: _status,
      isLocalDemo: widget.repository.isLocalDemo,
      supabaseConfig: widget.supabaseConfig,
      onSwitchRole: widget.onSwitchRole,
      onOpenRoomSetup: widget.onOpenRoomSetup,
    );
  }

  void _showStatusHelp() {
    final message = _status.message ??
        switch (_status.state) {
          SyncState.live =>
            'Connected to Supabase Realtime. Changes sync instantly to room ${widget.repository.roomCode}.',
          SyncState.offline =>
            'No internet connection right now. Reconnecting automatically…',
          SyncState.connecting => 'Connecting to Supabase Realtime…',
          SyncState.localDemo =>
            'Demo mode stores items in memory on this device. Open Settings → Connect Supabase server to sync across both phones for free.',
          SyncState.error =>
            'Check your Supabase URL, Publishable Key, Anonymous sign-in setting, and supabase_schema.sql.',
        };

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Sync Status: ${_status.label}'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: widget.role.accentColor,
              minimumSize: const Size(80, 42),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeItems = _items.where((item) => !item.done).toList();
    final doneItems = _items.where((item) => item.done).toList();
    final total = _items.length;
    final doneCount = doneItems.length;
    final progress = total == 0 ? 0.0 : doneCount / total;
    final allDone = total > 0 && activeItems.isEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            const Text(
              'HomeList',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: widget.role.tintColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.role.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: widget.role.accentColor,
                ),
              ),
            ),
          ],
        ),
        actions: [
          StatusPill(status: _status, onTap: _showStatusHelp),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Settings',
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                if (_status.state == SyncState.localDemo ||
                    _status.state == SyncState.error ||
                    _status.state == SyncState.offline)
                  _StatusBanner(status: _status, onTap: _showStatusHelp),

                Expanded(
                  child: total == 0
                      ? EmptyState(
                          role: widget.role,
                          onAddPressed: _isHome ? _addItem : null,
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            8,
                            16,
                            _isHome ? 96 : 28,
                          ),
                          children: [
                            _ProgressCard(
                              activeCount: activeItems.length,
                              doneCount: doneCount,
                              total: total,
                              progress: progress,
                              allDone: allDone,
                              role: widget.role,
                            ),
                            const SizedBox(height: 16),

                            if (activeItems.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 4,
                                  bottom: 8,
                                ),
                                child: Text(
                                  _isHome
                                      ? 'TO BUY / TO DO (${activeItems.length})'
                                      : 'TAP TO TICK (${activeItems.length})',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              for (final item in activeItems) ...[
                                ItemTile(
                                  item: item,
                                  role: widget.role,
                                  onToggleDone: () => _toggleDone(item),
                                  onEdit: () => _editItem(item),
                                  onDelete: () => _deleteItem(item),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],

                            if (doneItems.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  InkWell(
                                    onTap: () => setState(
                                      () =>
                                          _showDoneSection = !_showDoneSection,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _showDoneSection
                                                ? Icons.expand_more_rounded
                                                : Icons.chevron_right_rounded,
                                            size: 18,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            'DONE (${doneItems.length})',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.7,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (_isHome)
                                    TextButton(
                                      onPressed: () => _clearDone(doneItems),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: const Text('Clear done'),
                                    ),
                                ],
                              ),
                              if (_showDoneSection)
                                for (final item in doneItems) ...[
                                  const SizedBox(height: 6),
                                  ItemTile(
                                    item: item,
                                    role: widget.role,
                                    onToggleDone: () => _toggleDone(item),
                                    onEdit: () => _editItem(item),
                                    onDelete: () => _deleteItem(item),
                                  ),
                                ],
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _isHome
          ? FloatingActionButton.extended(
              onPressed: _addItem,
              backgroundColor: AppColors.homeAccent,
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add item',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.activeCount,
    required this.doneCount,
    required this.total,
    required this.progress,
    required this.allDone,
    required this.role,
  });

  final int activeCount;
  final int doneCount;
  final int total;
  final double progress;
  final bool allDone;
  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final barColor = allDone ? AppColors.success : role.accentColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: allDone ? AppColors.outsideTint : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allDone
              ? AppColors.success.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  allDone
                      ? 'All items completed!'
                      : '$activeCount remaining',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: allDone
                        ? AppColors.outsideAccent
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$doneCount / $total done',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 7,
                  backgroundColor: allDone
                      ? Colors.white.withValues(alpha: 0.7)
                      : AppColors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.status,
    required this.onTap,
  });

  final SyncStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isError = status.state == SyncState.error;
    final bg = isError ? AppColors.dangerTint : AppColors.warningTint;
    final fg = isError ? AppColors.danger : AppColors.warning;
    final text = status.message ??
        (status.state == SyncState.offline
            ? 'Offline — reconnecting automatically…'
            : 'Demo mode — connect Supabase in Settings for cloud sync.');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: fg,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
