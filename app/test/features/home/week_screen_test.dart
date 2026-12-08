import 'package:bhakti/app/theme.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/week_screen.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows the week, moves by seven days, and says when missing', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"en","rashi":"karka"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final asked = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
          dayBundleProvider.overrideWith((ref, q) async {
            asked.add(q.date);
            return DailyBundle(
              date: q.date,
              lang: q.lang,
              rashi: q.rashi,
              location: q.location,
              cards: [
                if (q.date != '2026-12-15')
                  const RashiWeeklyCard(
                    weekStart: '2026-12-07',
                    weekEnd: '2026-12-13',
                    headline: 'Week headline',
                    overall: 'Steady.',
                  ),
              ],
            );
          }),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const WeekScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Week headline'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('next-week')));
    await tester.pumpAndSettle();
    expect(asked.last, '2026-12-15');
    expect(find.byKey(const ValueKey('no-weekly')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('prev-week')));
    await tester.pumpAndSettle();
    expect(find.text('Week headline'), findsOneWidget);
  });

  testWidgets('a saved week shown offline says when it was saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"en","rashi":"karka"}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
          dayBundleProvider.overrideWith(
            (ref, q) async => DailyBundle(
              date: q.date,
              lang: q.lang,
              rashi: q.rashi,
              location: q.location,
              savedAt: DateTime(2026, 12, 7, 18, 30),
              cards: const [
                RashiWeeklyCard(
                  weekStart: '2026-12-07',
                  weekEnd: '2026-12-13',
                  headline: 'Week headline',
                  overall: 'Steady.',
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const WeekScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('offline-saved')), findsOneWidget);
    expect(find.textContaining('saved on Dec 7'), findsOneWidget);
    expect(find.text('Week headline'), findsOneWidget);
  });
}
