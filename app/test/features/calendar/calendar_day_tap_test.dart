import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/router.dart';
import 'package:bhakti/features/calendar/data/calendar_providers.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('tapping a calendar day opens that day for the profile rashi', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"en","rashi":"karka"}',
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view
      ..physicalSize = const Size(360, 900) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final asked = <BundleQuery>[];
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
        notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
        voiceServiceProvider.overrideWithValue(FakeVoice()),
        morningSyncProvider.overrideWithValue(null),
        backgroundSyncProvider.overrideWithValue(null),
        calendarMonthProvider.overrideWith(
          (ref, month) async => CalendarMonth(
            month: month,
            days: [
              for (var d = 1; d <= 28; d++)
                CalendarDay(
                  date: '$month-${d.toString().padLeft(2, '0')}',
                  tithi: 'T',
                  paksha: 'shukla',
                  specials: const [],
                ),
            ],
          ),
        ),
        dayBundleProvider.overrideWith((ref, q) async {
          asked.add(q);
          return DailyBundle(
            date: q.date,
            lang: q.lang,
            rashi: q.rashi,
            location: q.location,
            cards: [RashiPredictionCard(headline: 'H ${q.date}', overall: 'o')],
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const BhaktiApp()),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/calendar');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('cal-2026-12-15')));
    await tester.pumpAndSettle();

    expect(
      container.read(routerProvider).state.uri.toString(),
      '/today?date=2026-12-15',
    );
    expect(asked.last.date, '2026-12-15');
    expect(asked.last.rashi, Rashi.karka);
    expect(find.text('H 2026-12-15'), findsOneWidget);
  });
}
