import 'package:flutter_test/flutter_test.dart';
import 'package:home_list/models/app_role.dart';
import 'package:home_list/services/local_demo_repository.dart';

void main() {
  group('LocalDemoRepository', () {
    test('supports add, update, toggleDone, delete, restore, and clearDone', () async {
      final repo = LocalDemoRepository(roomCode: 'TEST99', seedItems: const []);
      addTearDown(repo.dispose);

      expect(await repo.watchItems().first, isEmpty);

      await repo.addItem(
        title: 'Tomatoes',
        quantity: '1 kg',
        note: 'Ripe ones',
        updatedBy: AppRole.home,
      );

      var items = await repo.watchItems().first;
      expect(items.length, 1);
      final added = items.first;
      expect(added.title, 'Tomatoes');
      expect(added.quantity, '1 kg');
      expect(added.done, isFalse);

      await repo.updateItem(
        id: added.id,
        title: 'Cherry Tomatoes',
        quantity: '500 g',
        note: '',
        updatedBy: AppRole.home,
      );

      items = await repo.watchItems().first;
      expect(items.first.title, 'Cherry Tomatoes');
      expect(items.first.quantity, '500 g');
      expect(items.first.note, '');

      await repo.toggleDone(
        id: added.id,
        done: true,
        updatedBy: AppRole.outside,
      );

      items = await repo.watchItems().first;
      expect(items.first.done, isTrue);
      expect(items.first.updatedBy, AppRole.outside);

      await repo.deleteItem(added.id);
      expect(await repo.watchItems().first, isEmpty);

      await repo.restoreItem(items.first);
      items = await repo.watchItems().first;
      expect(items.length, 1);

      await repo.clearDone(items.map((e) => e.id));
      expect(await repo.watchItems().first, isEmpty);
    });
  });
}
