import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/router.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

Future<FakeScheduler> _open(WidgetTester tester, {required bool exact}) async {
  tester.view
    ..physicalSize = const Size(800, 4000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"en","rashi":"mesha"}',
  });
  final sp = await SharedPreferences.getInstance();
  final scheduler = FakeScheduler()..exact = exact;
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      notificationSchedulerProvider.overrideWithValue(scheduler),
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
    UncontrolledProviderScope(container: container, child: const BhaktiApp()),
  );
  await tester.pumpAndSettle();
  container.read(routerProvider).go('/settings');
  await tester.pumpAndSettle();
  return scheduler;
}

void main() {
  testWidgets('asks for exact alarms when not allowed', (tester) async {
    final s = await _open(tester, exact: false);
    await tester.tap(find.byKey(const ValueKey('exact-allow')));
    expect(s.exactRequested, isTrue);
  });

  testWidgets('shows nothing when exact alarms are allowed', (tester) async {
    await _open(tester, exact: true);
    expect(find.byKey(const ValueKey('exact-needed')), findsNothing);
  });

  testWidgets('test notification button sends one with autoplay route', (
    tester,
  ) async {
    final s = await _open(tester, exact: true);
    await tester.tap(find.byKey(const ValueKey('send-test')));
    expect(s.tests, hasLength(1));
    expect(s.tests.single, contains('autoplay=1'));
  });
}
