import 'dart:convert';
import 'dart:io';

import 'package:bhakti/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const host = 'https://products.quantum-stack.com';

  test('the built-in default is the production backend', () {
    expect(AppConfig.defaultApiBaseUrl, host);
    // Without any --dart-define a build still has a working address.
    expect(AppConfig.fromEnvironment().apiBaseUrl, host);
  });

  for (final name in ['dev', 'staging', 'prod']) {
    test('config/$name.json points at the backend and its policy page', () {
      final json = jsonDecode(
        File('config/$name.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(json['API_BASE_URL'], host);
      final policy = json['PRIVACY_POLICY_URL'] as String;
      // Empty is allowed for dev; a set value must live on the same backend.
      expect(
        policy.isEmpty || policy == '$host/privacy',
        isTrue,
        reason: policy,
      );
    });
  }
}
