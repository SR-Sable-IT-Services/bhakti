import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:flutter/widgets.dart' show Scrollable, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

const _bundle = DailyBundle(
  date: '2026-12-07',
  lang: 'mr',
  rashi: Rashi.karka,
  location: 'pune',
  cards: [RashiPredictionCard(headline: 'शुभ दिवस', overall: 'ठीक')],
);

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      dayBundleProvider.overrideWith((ref, q) async => _bundle),
      notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
      appConfigProvider.overrideWithValue(
        const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://api.test'),
      ),
      // The sync needs a real API config; MorningService has its own tests.
      morningSyncProvider.overrideWithValue(null),
      backgroundSyncProvider.overrideWithValue(null),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const BhaktiApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('first run: onboarding with a manual rashi, then home', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    expect(find.text('स्वागत आहे'), findsOneWidget);

    // Switch to English; the text changes immediately.
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);

    // Pick a city (dropdown opens a menu of cities in English).
    await tester.tap(find.byKey(const ValueKey('city-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nashik').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();

    // Next without a rashi shows an error and stays on the step.
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Choose your rashi to continue'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rashi-karka')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-next'))); // Start
    await tester.pumpAndSettle();

    final profile = container.read(profileProvider)!;
    expect(profile.rashi, Rashi.karka);
    expect(profile.lang, 'en');
    expect(profile.location, 'nashik');
    expect(find.text('Your Day'), findsOneWidget); // home, in English
  });

  testWidgets(
    'returning user lands on home; delete data returns to onboarding',
    (tester) async {
      await pumpApp(
        tester,
        prefs: {'profile': '{"lang":"mr","rashi":"karka"}'},
      );
      expect(find.text('आजचा दिवस'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.text('सेटिंग्ज'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('delete-data')),
        200,
        // The dev-server text field has its own inner Scrollable.
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('delete-data')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('delete-data')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-delete')));
      await tester.pumpAndSettle();
      expect(find.text('स्वागत आहे'), findsOneWidget);
    },
  );

  testWidgets('system back goes to the previous step, not out of the app', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rashi-karka')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // Back on step 1: the language choice is shown again.
    expect(find.text('English'), findsOneWidget);
    expect(find.byKey(const ValueKey('rashi-karka')), findsNothing);
  });

  testWidgets('finishing twice quickly saves the profile once', (tester) async {
    final scheduler = FakeScheduler();
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        dayBundleProvider.overrideWith((ref, q) async => _bundle),
        notificationSchedulerProvider.overrideWithValue(scheduler),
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
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rashi-karka')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();

    final next = find.byKey(const ValueKey('onboarding-next'));
    await tester.tap(next);
    await tester.tap(next, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(container.read(profileProvider)!.rashi, Rashi.karka);
    expect(scheduler.permissionRequests, 1);
  });
}
