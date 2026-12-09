import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/router.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

Future<ProviderContainer> _open(WidgetTester tester, String extra) async {
  tester.view
    ..physicalSize = const Size(800, 4000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"en","rashi":"mesha","voiceEnabled":true$extra}',
  });
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
      voiceServiceProvider.overrideWithValue(FakeVoice()),
      dayBundleProvider.overrideWith(
        (ref, q) async => DailyBundle(
          date: q.date,
          lang: q.lang,
          rashi: q.rashi,
          location: q.location,
          cards: const [],
        ),
      ),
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
  return container;
}

void main() {
  testWidgets('choosing how the voice starts is saved and explained', (
    t,
  ) async {
    final c = await _open(t, '');
    expect(c.read(profileProvider)!.speakMode, SpeakMode.tap);
    expect(find.textContaining('plays when you open it'), findsOneWidget);

    await t.tap(find.text('At the set time'));
    await t.pumpAndSettle();
    expect(c.read(profileProvider)!.speakMode, SpeakMode.atTime);
    expect(find.textContaining('speaks by itself'), findsOneWidget);

    await t.tap(find.text('When I unlock'));
    await t.pumpAndSettle();
    expect(c.read(profileProvider)!.speakMode, SpeakMode.onUnlock);
    expect(find.byKey(const ValueKey('speak-mode-help')), findsOneWidget);
  });

  testWidgets('with the voice off the mode choice is hidden', (t) async {
    await _open(t, '').then((c) async {
      await c
          .read(profileProvider.notifier)
          .save(c.read(profileProvider)!.copyWith(voiceEnabled: false));
    });
    await t.pumpAndSettle();
    expect(find.text('When I unlock'), findsNothing);
  });
}
