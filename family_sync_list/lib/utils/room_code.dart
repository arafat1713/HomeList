import 'dart:math';

class RoomCode {
  RoomCode._();

  static const int minLength = 6;
  static const int maxLength = 32;

  /// Excludes visually confusing characters: 0, O, 1, I, L.
  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static final RegExp _validPattern = RegExp(r'^[A-Z0-9_-]{6,32}$');

  /// Uppercases, trims, and strips spaces so typing "home 42" becomes "HOME42".
  static String normalize(String input) {
    return input.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  }

  /// Returns an error message if invalid, or null if valid.
  static String? validate(String? input) {
    final code = normalize(input ?? '');
    if (code.isEmpty) {
      return 'Enter a shared room code';
    }
    if (code.length < minLength) {
      return 'Use at least $minLength characters';
    }
    if (code.length > maxLength) {
      return 'Keep it under $maxLength characters';
    }
    if (!_validPattern.hasMatch(code)) {
      return 'Use only letters, numbers, - or _';
    }
    return null;
  }

  /// Generates a clean 8-character family room code, e.g. "K7P9Q4MW".
  static String generate({int length = 8, Random? random}) {
    final rng = random ?? Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(_alphabet[rng.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }
}
