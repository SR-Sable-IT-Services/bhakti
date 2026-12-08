import 'dart:convert';
import 'dart:io';

import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

AndroidNotificationDetails _details({
  required bool spoken,
  required bool fullScreen,
}) => reminderAndroidDetails(
  spoken: spoken,
  fullScreen: fullScreen,
  channelName: 'Morning',
  channelDescription: 'Morning update',
);

void main() {
  test(
    'a spoken reminder is alarm-style and full-screen only when allowed',
    () {
      final on = _details(spoken: true, fullScreen: true);
      expect(on.fullScreenIntent, isTrue);
      expect(on.category, AndroidNotificationCategory.alarm);

      final off = _details(spoken: true, fullScreen: false);
      expect(off.fullScreenIntent, isFalse);
      // Still alarm-style and loud, so it is noticed; only the lock-screen
      // takeover is dropped.
      expect(off.category, AndroidNotificationCategory.alarm);
      expect(off.importance, Importance.max);
    },
  );

  test('a silent (text-only) reminder is never full-screen', () {
    final d = _details(spoken: false, fullScreen: true);
    expect(d.fullScreenIntent, isFalse);
    expect(d.category, isNull);
  });

  test('full-screen defaults to on, and prod config turns it off', () {
    const config = AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://x');
    expect(config.fullScreenReminder, isTrue);
    const prod = AppConfig(
      flavor: Flavor.prod,
      apiBaseUrl: 'http://x',
      fullScreenReminder: false,
    );
    expect(prod.fullScreenReminder, isFalse);
  });

  test('prod config and prod manifest agree: no full-screen reminder', () {
    String flag(String f) =>
        (jsonDecode(File('config/$f.json').readAsStringSync())
                as Map<String, dynamic>)['FULL_SCREEN_REMINDER']
            as String;
    expect(flag('prod'), 'false');
    expect(flag('staging'), 'true');
    expect(flag('dev'), 'true');
    final prod = File('android/app/src/prod/AndroidManifest.xml')
        .readAsStringSync();
    expect(prod, contains('USE_FULL_SCREEN_INTENT'));
    expect(prod, contains('tools:node="remove"'));
    // The shared manifest still declares it (staging and dev keep it).
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('USE_FULL_SCREEN_INTENT'),
    );
  });
}
