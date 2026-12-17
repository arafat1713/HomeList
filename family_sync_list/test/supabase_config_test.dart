import 'package:flutter_test/flutter_test.dart';
import 'package:home_list/models/supabase_config.dart';

void main() {
  group('SupabaseConfig', () {
    test('normalizes trailing slashes and validates url/key', () {
      expect(
        SupabaseConfig.normalizeUrl('https://demo.supabase.co///'),
        'https://demo.supabase.co',
      );
      expect(
        SupabaseConfig.validateUrl('https://demo.supabase.co'),
        isNull,
      );
      expect(
        SupabaseConfig.validateUrl('http://demo.supabase.co'),
        isNotNull,
      );
      expect(
        SupabaseConfig.validateKey('sb_publishable_1234567890abcdef'),
        isNull,
      );
      expect(SupabaseConfig.validateKey('short'), isNotNull);
    });

    test('encodes and decodes 1-tap setup bundle', () {
      const config = SupabaseConfig(
        url: 'https://demo.supabase.co/',
        publishableKey: 'sb_publishable_1234567890abcdef',
      );
      final encoded = SupabaseConfig.encodeSetupBundle(
        config: config,
        roomCode: 'home 482k',
      );
      expect(encoded.startsWith('homelist:'), isTrue);

      final decoded = SupabaseConfig.decodeSetupBundle(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.config.url, 'https://demo.supabase.co');
      expect(decoded.config.publishableKey, config.publishableKey);
      expect(decoded.roomCode, 'HOME482K');

      expect(SupabaseConfig.decodeSetupBundle('invalid'), isNull);
      expect(SupabaseConfig.decodeSetupBundle('homelist:%%%'), isNull);
    });
  });
}
