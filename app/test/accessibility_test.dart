import 'dart:ui' show Size;

import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

const _bundle = DailyBundle(
  date: '2026-12-07',
  lang: 'mr',
  rashi: Rashi.mesha,
  location: 'pune',
  cards: [
    PanchangCard(
      tithi: 'चतुर्थी',
      paksha: 'krishna',
      nakshatra: 'पूर्वाभाद्रपदा',
      sunrise: '07:00',
      sunset: '17:58',
      yoga: 'सिद्ध',
      karana: 'बव',
      marathiMonth: 'कार्तिक',
      rahukaal: '08:00-09:30',
      specials: [PanchangSpecial(name: 'संकष्टी चतुर्थी')],
    ),
    RashiPredictionCard(
      headline: 'शुभ दिवस',
      overall: 'आजचा दिवस सर्वसाधारणपणे चांगला जाईल.',
      career: 'कामात प्रगती',
    ),
  ],
);

Future<void> pump(WidgetTester tester, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(360, 640) * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        dayBundleProvider.overrideWith((ref, q) async => _bundle),
        notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
        appConfigProvider.overrideWithValue(
          const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://api.test'),
        ),
        morningSyncProvider.overrideWithValue(null),
        backgroundSyncProvider.overrideWithValue(null),
      ],
      child: const BhaktiApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const profile = {'profile': '{"lang":"mr","rashi":"mesha"}'};

  testWidgets('onboarding has no overflow at 200% text', (tester) async {
    await pump(tester, {});
    expect(tester.takeException(), isNull);
  });

  testWidgets('home has no overflow at 200% text', (tester) async {
    await pump(tester, profile);
    expect(find.text('आजचा दिवस'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('interactive controls meet the 48dp tap target', (tester) async {
    await pump(tester, profile);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('settings has no overflow at 200% text', (tester) async {
    await pump(tester, profile);
    await tester.tap(find.byTooltip('सेटिंग्ज'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
