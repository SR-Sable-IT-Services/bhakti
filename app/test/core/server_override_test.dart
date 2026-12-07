import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/config/server_override.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _prefs(Map<String, Object> v) {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

void main() {
  const dev = AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://10.0.2.2:8787');
  const staging = AppConfig(
    flavor: Flavor.staging,
    apiBaseUrl: 'https://stg.example.org',
  );

  test('dev build uses the saved address, else the built-in one', () async {
    expect(effectiveApiBaseUrl(dev, await _prefs({})), 'http://10.0.2.2:8787');
    expect(
      effectiveApiBaseUrl(
        dev,
        await _prefs({devServerKey: ' http://192.168.1.20:8787 '}),
      ),
      'http://192.168.1.20:8787',
    );
    expect(
      effectiveApiBaseUrl(dev, await _prefs({devServerKey: 'garbage'})),
      'http://10.0.2.2:8787',
    );
  });

  test('staging and prod ignore any saved address', () async {
    final prefs = await _prefs({devServerKey: 'http://192.168.1.20:8787'});
    expect(effectiveApiBaseUrl(staging, prefs), 'https://stg.example.org');
  });

  test('address validation', () {
    expect(isValidServerUrl('http://192.168.1.20:8787'), isTrue);
    expect(isValidServerUrl('https://a.example.org'), isTrue);
    expect(isValidServerUrl('192.168.1.20:8787'), isFalse);
    expect(isValidServerUrl('ftp://x'), isFalse);
    expect(isValidServerUrl(''), isFalse);
  });
}
