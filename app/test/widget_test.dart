import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home shows today cards in Marathi', (tester) async {
    const bundle = DailyBundle(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [RashiPredictionCard(headline: 'शुभ दिवस', overall: 'ठीक')],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [todayBundleProvider.overrideWith((_) async => bundle)],
        child: const BhaktiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('आजचा दिवस'), findsOneWidget);
    expect(find.text('शुभ दिवस'), findsOneWidget);
  });

  testWidgets('home shows retry on error', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayBundleProvider.overrideWith((_) async => throw Exception('x')),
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
