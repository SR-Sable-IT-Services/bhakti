import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter/widgets.dart' show UniqueKey, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

Future<SharedPreferences> onboardedPrefs() {
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"mr","rashi":"mesha"}',
  });
  return SharedPreferences.getInstance();
}

void main() {
  testWidgets('home shows today cards in Marathi', (tester) async {
    final prefs = await onboardedPrefs();
    const bundle = DailyBundle(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [RashiPredictionCard(headline: 'शुभ दिवस', overall: 'ठीक')],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dayBundleProvider.overrideWith((ref, q) async => bundle),
          notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
          // The sync needs a real API config; MorningService has its own tests.
          morningSyncProvider.overrideWithValue(null),
          backgroundSyncProvider.overrideWithValue(null),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('आजचा दिवस'), findsOneWidget);
    expect(find.text('शुभ दिवस'), findsOneWidget);
  });

  testWidgets('home shows the weekly outlook with its date range', (
    tester,
  ) async {
    final prefs = await onboardedPrefs();
    const bundle = DailyBundle(
      date: '2026-12-09',
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [
        RashiWeeklyCard(
          weekStart: '2026-12-07',
          weekEnd: '2026-12-13',
          headline: 'सुखद आठवडा',
          overall: 'गुरुवार ते रविवार कामासाठी चांगले.',
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dayBundleProvider.overrideWith((ref, q) async => bundle),
          notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
          morningSyncProvider.overrideWithValue(null),
          backgroundSyncProvider.overrideWithValue(null),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('या आठवड्याचे भविष्य'), findsOneWidget);
    expect(find.text('सुखद आठवडा'), findsOneWidget);
    expect(find.text('७ डिसें ते १३ डिसें'), findsOneWidget);
  });

  testWidgets('home shows Panchang details and specials', (tester) async {
    final prefs = await onboardedPrefs();
    const bundle = DailyBundle(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [
        PanchangCard(
          tithi: 'चतुर्थी',
          paksha: 'krishna',
          nakshatra: 'रोहिणी',
          sunrise: '07:00',
          sunset: '17:58',
          yoga: 'सिद्ध',
          karana: 'बव',
          marathiMonth: 'कार्तिक',
          rahukaal: '08:00-09:30',
          abhijit: '12:03-12:48',
          moonRashi: 'तूळ',
          tithiEndsAt: '2026-12-08T04:10',
          specials: [PanchangSpecial(name: 'संकष्टी चतुर्थी')],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dayBundleProvider.overrideWith((ref, q) async => bundle),
          notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
          // The sync needs a real API config; MorningService has its own tests.
          morningSyncProvider.overrideWithValue(null),
          backgroundSyncProvider.overrideWithValue(null),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Hero: date, tithi, when it ends, the special day as a pill.
    expect(find.textContaining('डिसेंबर'), findsOneWidget);
    expect(find.text('कृष्ण पक्ष, चतुर्थी'), findsOneWidget);
    expect(find.text('उद्या 04:10 पर्यंत'), findsOneWidget);
    expect(find.text('संकष्टी चतुर्थी'), findsOneWidget);
    // Panchang card: labelled facts, good times, times to avoid.
    expect(find.text('मास'), findsOneWidget);
    expect(find.text('कार्तिक'), findsOneWidget);
    expect(find.text('चंद्र रास'), findsOneWidget);
    expect(find.text('तूळ'), findsOneWidget);
    expect(find.text('शुभ वेळा'), findsOneWidget);
    expect(find.text('अभिजित मुहूर्त'), findsOneWidget);
    expect(find.text('12:03-12:48'), findsOneWidget);
    expect(find.text('टाळण्याच्या वेळा'), findsOneWidget);
    expect(find.text('राहूकाळ'), findsOneWidget);
    expect(find.text('08:00-09:30'), findsOneWidget);
  });

  testWidgets('home shows the reviewed forecast, or no forecast card', (
    tester,
  ) async {
    final prefs = await onboardedPrefs();
    DailyBundle bundle(List<DailyCard> cards) => DailyBundle(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.karka,
      location: 'pune',
      cards: cards,
    );
    Future<void> pump(DailyBundle b) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(), // fresh provider state for each pump
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            dayBundleProvider.overrideWith((ref, q) async => b),
          ],
          child: const BhaktiApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump(
      bundle([
        const RashiPredictionCard(
          headline: 'शुभ दिवस',
          overall: 'ठीक',
          career: 'प्रगती',
          luckyNumber: 4,
        ),
      ]),
    );
    expect(find.text('आजचे राशीभविष्य: कर्क'), findsOneWidget);
    expect(find.text('शुभ दिवस'), findsOneWidget);
    expect(find.text('कामकाज'), findsOneWidget);
    expect(find.text('प्रगती'), findsOneWidget);
    expect(find.text('शुभ अंक'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byKey(const ValueKey('lucky-swatch')), findsNothing);
    expect(find.textContaining('निश्चित भाकित नाही'), findsOneWidget);

    await pump(bundle([])); // no approved forecast yet
    expect(find.textContaining('आजचे राशीभविष्य'), findsNothing);
    expect(find.text('आजचा दिवस'), findsOneWidget);
  });

  testWidgets('home shows Dinvishesh items with attribution', (tester) async {
    final prefs = await onboardedPrefs();
    const bundle = DailyBundle(
      date: '2026-05-01',
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [
        DinviseshCard(
          items: [
            DinviseshItem(kind: 'event', year: 1960, text: 'महाराष्ट्र दिन'),
            DinviseshItem(
              kind: 'birth',
              year: 1927,
              text: 'एक व्यक्ती',
              source: 'मराठी विकिपीडिया',
            ),
            DinviseshItem(kind: 'festival', text: 'कामगार दिन'),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dayBundleProvider.overrideWith((ref, q) async => bundle),
          notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
          // The sync needs a real API config; MorningService has its own tests.
          morningSyncProvider.overrideWithValue(null),
          backgroundSyncProvider.overrideWithValue(null),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('घटना · 1960: महाराष्ट्र दिन'), findsOneWidget);
    expect(find.text('जन्म · 1927: एक व्यक्ती'), findsOneWidget);
    expect(find.text('विशेष: कामगार दिन'), findsOneWidget);
    expect(find.text('स्रोत: मराठी विकिपीडिया (CC BY-SA 4.0)'), findsOneWidget);
  });

  testWidgets('home shows retry on error', (tester) async {
    final prefs = await onboardedPrefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dayBundleProvider.overrideWith(
            (ref, q) async => throw Exception('x'),
          ),
        ],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('पुन्हा प्रयत्न करा'), findsOneWidget);
  });

  test('Flavor.parse falls back to dev', () {
    expect(Flavor.parse('prod'), Flavor.prod);
    expect(Flavor.parse('nonsense'), Flavor.dev);
  });
}
