import 'package:flutter/material.dart';
import '../models/list_item.dart';
import '../theme/app_theme.dart';

class ItemDraft {
  const ItemDraft({
    required this.title,
    required this.quantity,
    required this.note,
  });

  final String title;
  final String quantity;
  final String note;
}

class ItemEditorSheet extends StatefulWidget {
  const ItemEditorSheet({
    super.key,
    this.existingItem,
  });

  final ListItem? existingItem;

  static Future<ItemDraft?> show(
    BuildContext context, {
    ListItem? existingItem,
  }) {
    return showModalBottomSheet<ItemDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ItemEditorSheet(existingItem: existingItem),
    );
  }

  @override
  State<ItemEditorSheet> createState() => _ItemEditorSheetState();
}

class _ItemEditorSheetState extends State<ItemEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _quantityController;
  late final TextEditingController _noteController;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existingItem?.title ?? '',
    );
    _quantityController = TextEditingController(
      text: widget.existingItem?.quantity ?? '',
    );
    _noteController = TextEditingController(
      text: widget.existingItem?.note ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ItemDraft(
        title: _titleController.text.trim(),
        quantity: _quantityController.text.trim(),
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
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
              Row(
                children: [
                  Text(
                    _isEditing ? 'Edit item' : 'Add item',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textSecondary,
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: ListItem.maxTitleLength,
                decoration: const InputDecoration(
                  labelText: 'Item or task',
                  hintText: 'e.g. Fresh Milk, Pharmacy pickup',
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an item name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityController,
                textInputAction: TextInputAction.next,
                maxLength: ListItem.maxQuantityLength,
                decoration: const InputDecoration(
                  labelText: 'Quantity (optional)',
                  hintText: 'e.g. 2 kg, 1 dozen, 3 packs',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                maxLength: ListItem.maxNoteLength,
                minLines: 1,
                maxLines: 3,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Short note (optional)',
                  hintText: 'e.g. Low fat if available',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.homeAccent,
                ),
                child: Text(_isEditing ? 'Save Changes' : 'Add to List'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
