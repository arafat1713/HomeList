import 'package:flutter_test/flutter_test.dart';
import 'package:home_list/models/app_role.dart';
import 'package:home_list/models/list_item.dart';

void main() {
  group('ListItem', () {
    test('fromMap and toMap preserve valid fields', () {
      final map = <Object?, Object?>{
        'title': '  Fresh Milk  ',
        'quantity': ' 2 L ',
        'note': '  Low fat  ',
        'done': true,
        'createdAt': 1000,
        'updatedAt': 2000,
        'updatedBy': 'outside',
      };

      final item = ListItem.fromMap('item-1', map);
      expect(item.id, 'item-1');
      expect(item.title, 'Fresh Milk');
      expect(item.quantity, '2 L');
      expect(item.note, 'Low fat');
      expect(item.done, isTrue);
      expect(item.createdAt, 1000);
      expect(item.updatedAt, 2000);
      expect(item.updatedBy, AppRole.outside);

      final roundTrip = item.toMap();
      expect(roundTrip['title'], 'Fresh Milk');
      expect(roundTrip['quantity'], '2 L');
      expect(roundTrip['note'], 'Low fat');
      expect(roundTrip['done'], isTrue);
      expect(roundTrip['updatedBy'], 'outside');
    });

    test('fromSupabase and toSupabaseRow round-trip snake_case columns', () {
      final row = <String, dynamic>{
        'id': '00000000-0000-0000-0000-000000000001',
        'room_code': 'HOME482K',
        'title': 'Brown Eggs',
        'quantity': '1 dozen',
        'note': 'Organic',
        'done': true,
        'created_at': 123456,
        'updated_at': 123999,
        'updated_by': 'outside',
      };

      final item = ListItem.fromSupabase(row);
      expect(item.id, row['id']);
      expect(item.title, 'Brown Eggs');
      expect(item.quantity, '1 dozen');
      expect(item.note, 'Organic');
      expect(item.done, isTrue);
      expect(item.createdAt, 123456);
      expect(item.updatedAt, 123999);
      expect(item.updatedBy, AppRole.outside);

      final back = item.toSupabaseRow('HOME482K');
      expect(back['room_code'], 'HOME482K');
      expect(back['updated_by'], 'outside');
      expect(back['created_at'], 123456);
    });

    test('fromMap handles missing optional fields safely', () {
      final item = ListItem.fromMap('item-2', <Object?, Object?>{
        'title': 'Eggs',
      });
      expect(item.quantity, '');
      expect(item.note, '');
      expect(item.done, isFalse);
      expect(item.updatedBy, AppRole.home);
      expect(item.createdAt, 0);
      expect(item.updatedAt, 0);
    });

    test('sanitize trims and caps overly long strings', () {
      final long = 'A' * 150;
      final clean = ListItem.sanitize('  $long  ', ListItem.maxTitleLength);
      expect(clean.length, ListItem.maxTitleLength);
    });

    test('sortItems places active newest-first ahead of done most-recent-first', () {
      const olderActive = ListItem(
        id: '1',
        title: 'Bread',
        done: false,
        createdAt: 100,
        updatedAt: 100,
        updatedBy: AppRole.home,
      );
      const newerActive = ListItem(
        id: '2',
        title: 'Milk',
        done: false,
        createdAt: 200,
        updatedAt: 200,
        updatedBy: AppRole.home,
      );
      const olderDone = ListItem(
        id: '3',
        title: 'Soap',
        done: true,
        createdAt: 50,
        updatedAt: 300,
        updatedBy: AppRole.outside,
      );
      const newerDone = ListItem(
        id: '4',
        title: 'Rice',
        done: true,
        createdAt: 40,
        updatedAt: 400,
        updatedBy: AppRole.outside,
      );

      final sorted = ListItem.sortItems([
        olderDone,
        olderActive,
        newerDone,
        newerActive,
      ]);

      expect(sorted.map((e) => e.id).toList(), ['2', '1', '4', '3']);
    });
  });
}
