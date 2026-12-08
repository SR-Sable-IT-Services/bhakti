import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  testWidgets(
    'returning after a while re-checks the day; a quick return does not',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'profile': '{"lang":"en","rashi":"mesha"}',
      });
      final sp = await SharedPreferences.getInstance();
      var now = DateTime(2026, 12, 8, 7);
      var loads = 0;
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          clockProvider.overrideWithValue(() => now),
          dayBundleProvider.overrideWith((ref, q) async {
            loads++;
            return DailyBundle(
              date: q.date,
              lang: q.lang,
              rashi: q.rashi,
              location: q.location,
              cards: const [],
            );
          }),
          notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
          voiceServiceProvider.overrideWithValue(FakeVoice()),
          appConfigProvider.overrideWithValue(
            const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://api.test'),
          ),
          morningSyncProvider.overrideWithValue(null),
          backgroundSyncProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const BhaktiApp(),
        ),
      );
      await tester.pumpAndSettle();
      final first = loads;
      expect(first, greaterThan(0));

      Future<void> away(Duration d) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        now = now.add(d);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
      }

      await away(const Duration(minutes: 3));
      expect(loads, first);
      await away(const Duration(minutes: 30));
      expect(loads, greaterThan(first));
    },
  );
}
