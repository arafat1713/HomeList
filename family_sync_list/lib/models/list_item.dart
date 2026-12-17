import 'app_role.dart';

class ListItem {
  const ListItem({
    required this.id,
    required this.title,
    this.quantity = '',
    this.note = '',
    required this.done,
    required this.createdAt,
    required this.updatedAt,
    required this.updatedBy,
  });

  final String id;
  final String title;
  final String quantity;
  final String note;
  final bool done;
  final int createdAt;
  final int updatedAt;
  final AppRole updatedBy;

  static const int maxTitleLength = 120;
  static const int maxQuantityLength = 40;
  static const int maxNoteLength = 240;

  ListItem copyWith({
    String? id,
    String? title,
    String? quantity,
    String? note,
    bool? done,
    int? createdAt,
    int? updatedAt,
    AppRole? updatedBy,
  }) {
    return ListItem(
      id: id ?? this.id,
      title: title ?? this.title,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
      done: done ?? this.done,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  /// Parses a generic map (local storage or tests).
  factory ListItem.fromMap(String id, Map<Object?, Object?> raw) {
    final title = (raw['title'] as String?)?.trim() ?? '';
    final quantity = (raw['quantity'] as String?)?.trim() ?? '';
    final note = (raw['note'] as String?)?.trim() ?? '';
    final done = raw['done'] is bool ? raw['done']! as bool : false;
    final createdAt = _parseMillis(raw['createdAt']);
    final updatedAt = _parseMillis(raw['updatedAt'], fallback: createdAt);
    final updatedBy =
        AppRole.fromKey(raw['updatedBy'] as String?) ?? AppRole.home;

    return ListItem(
      id: id,
      title: title,
      quantity: quantity,
      note: note,
      done: done,
      createdAt: createdAt,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
    );
  }

  /// Parses a Postgres row returned by Supabase (`snake_case` columns).
  factory ListItem.fromSupabase(Map<String, dynamic> row) {
    final id = (row['id'] ?? '').toString();
    final title = (row['title'] as String?)?.trim() ?? '';
    final quantity = (row['quantity'] as String?)?.trim() ?? '';
    final note = (row['note'] as String?)?.trim() ?? '';
    final done = row['done'] is bool ? row['done'] as bool : false;
    final createdAt = _parseMillis(row['created_at']);
    final updatedAt = _parseMillis(row['updated_at'], fallback: createdAt);
    final updatedBy =
        AppRole.fromKey(row['updated_by'] as String?) ?? AppRole.home;

    return ListItem(
      id: id,
      title: title,
      quantity: quantity,
      note: note,
      done: done,
      createdAt: createdAt,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
    );
  }

  /// Converts to a JSON-compatible map for generic persistence or tests.
  Map<String, Object> toMap() {
    return {
      'title': sanitize(title, maxTitleLength),
      'quantity': sanitize(quantity, maxQuantityLength),
      'note': sanitize(note, maxNoteLength),
      'done': done,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'updatedBy': updatedBy.storageKey,
    };
  }

  /// Converts to a Postgres row for restoring a deleted item in Supabase.
  Map<String, Object> toSupabaseRow(String roomCode) {
    return {
      'id': id,
      'room_code': roomCode,
      'title': sanitize(title, maxTitleLength),
      'quantity': sanitize(quantity, maxQuantityLength),
      'note': sanitize(note, maxNoteLength),
      'done': done,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'updated_by': updatedBy.storageKey,
    };
  }

  static String sanitize(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  static int _parseMillis(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  /// Sorts active items newest-first so newly added requests jump to the top,
  /// and done items most-recently-updated first.
  static List<ListItem> sortItems(Iterable<ListItem> items) {
    final list = items.toList();
    list.sort((a, b) {
      if (a.done != b.done) {
        return a.done ? 1 : -1;
      }
      if (a.done) {
        final cmp = b.updatedAt.compareTo(a.updatedAt);
        if (cmp != 0) return cmp;
      } else {
        final cmp = b.createdAt.compareTo(a.createdAt);
        if (cmp != 0) return cmp;
      }
      return a.id.compareTo(b.id);
    });
    return list;
  }
}
