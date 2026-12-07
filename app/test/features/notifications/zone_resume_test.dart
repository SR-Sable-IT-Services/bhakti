import 'package:bhakti/app/app.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('resume re-plans only when the time zone changed', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"en","rashi":"mesha"}',
    });
    final prefs = await SharedPreferences.getInstance();
    var plans = 0;
    final scheduler = FakeScheduler();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          notificationSchedulerProvider.overrideWithValue(scheduler),
          morningSyncProvider.overrideWith((ref) => plans++),
          backgroundSyncProvider.overrideWithValue(null),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(plans, 1);

    Future<void> resume() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await resume(); // same zone
    expect(scheduler.zoneChecks, 1);
    expect(plans, 1);

    scheduler.zoneChanged = true;
    await resume(); // travelled
    expect(plans, 2);
  });
}
