import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_list/utils/room_code.dart';

void main() {
  group('RoomCode', () {
    test('normalize uppercases and removes whitespace', () {
      expect(RoomCode.normalize('  home 42 k  '), 'HOME42K');
    });

    test('validate accepts valid codes and rejects invalid ones', () {
      expect(RoomCode.validate('HOME482K'), isNull);
      expect(RoomCode.validate('fam_99-ab'), isNull);
      expect(RoomCode.validate('   '), isNotNull);
      expect(RoomCode.validate('ABC12'), isNotNull);
      expect(RoomCode.validate('HOME@#\$%'), isNotNull);
      expect(RoomCode.validate('A' * 33), isNotNull);
    });

    test('generate creates valid 8-character codes without ambiguous chars', () {
      final rng = Random(42);
      for (var i = 0; i < 20; i++) {
        final code = RoomCode.generate(random: rng);
        expect(code.length, 8);
        expect(RoomCode.validate(code), isNull);
        expect(code, isNot(contains(RegExp(r'[01ILO]'))));
      }
    });
  });
}
