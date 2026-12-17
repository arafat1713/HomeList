import 'dart:async';

import '../models/app_role.dart';
import '../models/list_item.dart';
import '../models/sync_status.dart';
import '../utils/room_code.dart';
import 'list_repository.dart';

/// In-memory fallback used before `android/app/google-services.json` is added,
/// and also used in automated unit/widget tests.
class LocalDemoRepository implements ListRepository {
  LocalDemoRepository({
    required String roomCode,
    List<ListItem>? seedItems,
  }) : _roomCode = RoomCode.normalize(roomCode) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final initial = seedItems ?? _defaultSeed(now);
    for (final item in initial) {
      _store[item.id] = item;
    }
  }

  final String _roomCode;
  final Map<String, ListItem> _store = {};
  final StreamController<List<ListItem>> _itemsController =
      StreamController<List<ListItem>>.broadcast();
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  int _counter = 100;
  bool _disposed = false;

  static List<ListItem> _defaultSeed(int now) {
    return [
      ListItem(
        id: 'demo-1',
        title: 'Fresh Milk',
        quantity: '2 L',
        note: 'Full cream preferred',
        done: false,
        createdAt: now - 1000 * 60 * 12,
        updatedAt: now - 1000 * 60 * 12,
        updatedBy: AppRole.home,
      ),
      ListItem(
        id: 'demo-2',
        title: 'Brown Eggs',
        quantity: '1 dozen',
        note: '',
        done: false,
        createdAt: now - 1000 * 60 * 8,
        updatedAt: now - 1000 * 60 * 8,
        updatedBy: AppRole.home,
      ),
      ListItem(
        id: 'demo-3',
        title: 'Coriander & Green Chili',
        quantity: '1 bunch',
        note: 'Pick fresh ones',
        done: false,
        createdAt: now - 1000 * 60 * 4,
        updatedAt: now - 1000 * 60 * 4,
        updatedBy: AppRole.home,
      ),
      ListItem(
        id: 'demo-4',
        title: 'Toothpaste',
        quantity: '1 tube',
        note: '',
        done: true,
        createdAt: now - 1000 * 60 * 45,
        updatedAt: now - 1000 * 60 * 2,
        updatedBy: AppRole.outside,
      ),
    ];
  }

  @override
  String get roomCode => _roomCode;

  @override
  bool get isLocalDemo => true;

  List<ListItem> _sorted() => ListItem.sortItems(_store.values);

  void _emit() {
    if (_disposed) return;
    _itemsController.add(_sorted());
  }

  @override
  Stream<List<ListItem>> watchItems() async* {
    yield _sorted();
    yield* _itemsController.stream;
  }

  @override
  Stream<SyncStatus> watchStatus() async* {
    yield SyncStatus.localDemo;
    yield* _statusController.stream;
  }

  @override
  Future<void> addItem({
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  }) async {
    final cleanTitle = ListItem.sanitize(title, ListItem.maxTitleLength);
    if (cleanTitle.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'local-${++_counter}-$now';
    _store[id] = ListItem(
      id: id,
      title: cleanTitle,
      quantity: ListItem.sanitize(quantity, ListItem.maxQuantityLength),
      note: ListItem.sanitize(note, ListItem.maxNoteLength),
      done: false,
      createdAt: now,
      updatedAt: now,
      updatedBy: updatedBy,
    );
    _emit();
  }

  @override
  Future<void> updateItem({
    required String id,
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  }) async {
    final existing = _store[id];
    if (existing == null) return;
    final cleanTitle = ListItem.sanitize(title, ListItem.maxTitleLength);
    if (cleanTitle.isEmpty) return;
    _store[id] = existing.copyWith(
      title: cleanTitle,
      quantity: ListItem.sanitize(quantity, ListItem.maxQuantityLength),
      note: ListItem.sanitize(note, ListItem.maxNoteLength),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      updatedBy: updatedBy,
    );
    _emit();
  }

  @override
  Future<void> toggleDone({
    required String id,
    required bool done,
    required AppRole updatedBy,
  }) async {
    final existing = _store[id];
    if (existing == null) return;
    _store[id] = existing.copyWith(
      done: done,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      updatedBy: updatedBy,
    );
    _emit();
  }

  @override
  Future<void> deleteItem(String id) async {
    _store.remove(id);
    _emit();
  }

  @override
  Future<void> restoreItem(ListItem item) async {
    _store[item.id] = item;
    _emit();
  }

  @override
  Future<void> clearDone(Iterable<String> doneIds) async {
    for (final id in doneIds) {
      _store.remove(id);
    }
    _emit();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _itemsController.close();
    await _statusController.close();
  }
}
