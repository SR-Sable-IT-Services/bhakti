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
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

Future<ProviderContainer> _open(WidgetTester tester, String family) async {
  tester.view
    ..physicalSize = const Size(800, 4000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"en","rashi":"mesha","family":$family}',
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
  test('profile keeps the family, and old data has none', () {
    const p = UserProfile(
      lang: 'en',
      rashi: Rashi.mesha,
      family: [FamilyMember(name: 'Mother', rashi: Rashi.simha)],
    );
    final back = UserProfile.fromJson(p.toJson());
    expect(back.family.single.name, 'Mother');
    expect(back.family.single.rashi, Rashi.simha);
    expect(
      UserProfile.fromJson({'lang': 'en', 'rashi': 'mesha'}).family,
      isEmpty,
    );
  });

  testWidgets('add a person, then remove them', (tester) async {
    final c = await _open(tester, '[]');
    await tester.tap(find.byKey(const ValueKey('family-add')));
    await tester.pumpAndSettle();
    // Save is off until there is a name.
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('family-save')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('family-name')),
      '  Mother ',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('family-save')));
    await tester.pumpAndSettle();
    final family = c.read(profileProvider)!.family;
    expect(family.single.name, 'Mother'); // trimmed
    expect(find.text('Mother'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('family-remove-0')));
    await tester.pumpAndSettle();
    expect(c.read(profileProvider)!.family, isEmpty);
  });

  testWidgets('the sixth person is the last that can be added', (tester) async {
    final five = [for (var i = 0; i < 5; i++) '{"name":"P$i","rashi":"tula"}']
        .join(',');
    final c = await _open(tester, '[$five]');
    expect(find.byKey(const ValueKey('family-add')), findsOneWidget);
    await c
        .read(profileProvider.notifier)
        .save(
          c
              .read(profileProvider)!
              .copyWith(
                family: [
                  ...c.read(profileProvider)!.family,
                  const FamilyMember(name: 'P5', rashi: Rashi.tula),
                ],
              ),
        );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-add')), findsNothing);
  });
}
