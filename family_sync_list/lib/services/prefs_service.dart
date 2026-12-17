import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_role.dart';
import '../models/supabase_config.dart';
import '../utils/room_code.dart';

class PrefsService {
  PrefsService._(this._prefs);

  static const String _keyRole = 'app_role';
  static const String _keyRoomCode = 'room_code';
  static const String _keySupabaseUrl = 'supabase_url';
  static const String _keySupabaseKey = 'supabase_publishable_key';
  static const String _keyDemoMode = 'use_demo_mode';

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsService> create() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: <String>{
          _keyRole,
          _keyRoomCode,
          _keySupabaseUrl,
          _keySupabaseKey,
          _keyDemoMode,
        },
      ),
    );
    return PrefsService._(prefs);
  }

  AppRole? get role => AppRole.fromKey(_prefs.getString(_keyRole));

  String? get roomCode {
    final raw = _prefs.getString(_keyRoomCode);
    if (raw == null || raw.isEmpty) return null;
    final normalized = RoomCode.normalize(raw);
    return RoomCode.validate(normalized) == null ? normalized : null;
  }

  bool get useDemoMode => _prefs.getBool(_keyDemoMode) ?? false;

  SupabaseConfig? get supabaseConfig {
    final url = _prefs.getString(_keySupabaseUrl)?.trim() ?? '';
    final key = _prefs.getString(_keySupabaseKey)?.trim() ?? '';
    if (url.isEmpty || key.isEmpty) return null;
    final config = SupabaseConfig(
      url: SupabaseConfig.normalizeUrl(url),
      publishableKey: key,
    );
    return config.isValid ? config : null;
  }

  Future<void> saveSession({
    required AppRole role,
    required String roomCode,
    required bool useDemoMode,
    SupabaseConfig? supabaseConfig,
  }) async {
    final normalizedCode = RoomCode.normalize(roomCode);
    await _prefs.setString(_keyRole, role.storageKey);
    await _prefs.setString(_keyRoomCode, normalizedCode);
    await _prefs.setBool(_keyDemoMode, useDemoMode);

    if (supabaseConfig != null && supabaseConfig.isValid) {
      await _prefs.setString(
        _keySupabaseUrl,
        SupabaseConfig.normalizeUrl(supabaseConfig.url),
      );
      await _prefs.setString(
        _keySupabaseKey,
        supabaseConfig.publishableKey.trim(),
      );
    } else if (useDemoMode) {
      // Preserve any previously typed config only if user didn't clear it.
    }
  }

  Future<void> saveRole(AppRole role) async {
    await _prefs.setString(_keyRole, role.storageKey);
  }

  Future<void> clearSession() async {
    await _prefs.clear();
  }
}
