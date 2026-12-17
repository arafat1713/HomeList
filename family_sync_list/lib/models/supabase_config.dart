import 'dart:convert';

import '../utils/room_code.dart';

class SupabaseConfig {
  const SupabaseConfig({
    required this.url,
    required this.publishableKey,
  });

  final String url;
  final String publishableKey;

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static const String sharePrefix = 'homelist:';

  bool get isValid => validateUrl(url) == null && validateKey(publishableKey) == null;

  static SupabaseConfig? fromEnvironment() {
    final u = normalizeUrl(_envUrl);
    final k = _envKey.trim();
    if (validateUrl(u) == null && validateKey(k) == null) {
      return SupabaseConfig(url: u, publishableKey: k);
    }
    return null;
  }

  static String normalizeUrl(String input) {
    var trimmed = input.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static String? validateUrl(String? input) {
    final trimmed = normalizeUrl(input ?? '');
    if (trimmed.isEmpty) return 'Enter your Supabase Project URL';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'URL must start with https:// (e.g. https://xxxx.supabase.co)';
    }
    return null;
  }

  static String? validateKey(String? input) {
    final trimmed = (input ?? '').trim();
    if (trimmed.isEmpty) return 'Enter your Supabase Publishable Key';
    if (trimmed.length < 20) return 'Key looks too short';
    return null;
  }

  /// Encodes URL + publishable key + room code so one phone can paste a single line.
  static String encodeSetupBundle({
    required SupabaseConfig config,
    required String roomCode,
  }) {
    final payload = jsonEncode({
      'u': normalizeUrl(config.url),
      'k': config.publishableKey.trim(),
      'r': RoomCode.normalize(roomCode),
    });
    return '$sharePrefix${base64UrlEncode(utf8.encode(payload))}';
  }

  /// Decodes a bundle created by [encodeSetupBundle]. Returns null if invalid.
  static ({SupabaseConfig config, String roomCode})? decodeSetupBundle(
    String raw,
  ) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith(sharePrefix)) return null;
    try {
      final b64 = trimmed.substring(sharePrefix.length);
      final jsonStr = utf8.decode(base64Url.decode(base64Url.normalize(b64)));
      final map = jsonDecode(jsonStr);
      if (map is! Map<String, dynamic>) return null;
      final url = normalizeUrl((map['u'] ?? '').toString());
      final key = (map['k'] ?? '').toString().trim();
      final room = RoomCode.normalize((map['r'] ?? '').toString());
      if (validateUrl(url) != null ||
          validateKey(key) != null ||
          RoomCode.validate(room) != null) {
        return null;
      }
      return (
        config: SupabaseConfig(url: url, publishableKey: key),
        roomCode: room,
      );
    } catch (_) {
      return null;
    }
  }
}
