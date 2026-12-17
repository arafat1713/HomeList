import '../models/app_role.dart';
import '../models/list_item.dart';
import '../models/sync_status.dart';

abstract class ListRepository {
  String get roomCode;
  bool get isLocalDemo;

  Stream<List<ListItem>> watchItems();
  Stream<SyncStatus> watchStatus();

  Future<void> addItem({
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  });

  Future<void> updateItem({
    required String id,
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  });

  Future<void> toggleDone({
    required String id,
    required bool done,
    required AppRole updatedBy,
  });

  Future<void> deleteItem(String id);

  Future<void> restoreItem(ListItem item);

  Future<void> clearDone(Iterable<String> doneIds);

  Future<void> dispose();
}
