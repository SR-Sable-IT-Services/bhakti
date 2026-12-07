// Every screen, both languages, at 200% text on a small (320x568) phone:
// nothing may overflow or throw. Complements accessibility_test.dart (home,
// onboarding, settings at 360x640).
import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/router.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/calendar/data/calendar_providers.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

const List<DailyCard> _cards = [
  PanchangCard(
    tithi: 'Chaturthi',
    paksha: 'krishna',
    nakshatra: 'Purva Bhadrapada',
    sunrise: '07:00',
    sunset: '17:58',
    yoga: 'Siddha',
    karana: 'Bava',
    marathiMonth: 'Kartika',
    rahukaal: '08:00-09:30',
    specials: [PanchangSpecial(name: 'Sankashti Chaturthi')],
  ),
  RashiPredictionCard(
    headline: 'A steady day',
    overall: 'Take today calmly and avoid rushing important decisions.',
    career: 'Keep steady and patient at work.',
  ),
];

void main() {
  for (final dark in [false, true]) {
    for (final lang in ['mr', 'en']) {
      for (final route in ['/', '/today', '/calendar', '/about', '/settings']) {
        testWidgets(
          '$route ($lang${dark ? ', dark' : ''}) fits at 200% text on 320x568',
          (tester) async {
            SharedPreferences.setMockInitialValues({
              'profile': '{"lang":"$lang","rashi":"mesha"}',
            });
            final sp = await SharedPreferences.getInstance();
            tester.view
              ..physicalSize = const Size(320, 568) * 2
              ..devicePixelRatio = 2;
            tester.platformDispatcher.textScaleFactorTestValue = 2;
            tester.platformDispatcher.platformBrightnessTestValue = dark
                ? Brightness.dark
                : Brightness.light;
            addTearDown(
              tester.platformDispatcher.clearPlatformBrightnessTestValue,
            );
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final bundle = DailyBundle(
              date: '2026-12-07',
              lang: lang,
              rashi: Rashi.mesha,
              location: 'pune',
              cards: _cards,
            );
            final container = ProviderContainer(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sp),
                todayBundleProvider.overrideWith((_) async => bundle),
                calendarMonthProvider.overrideWith(
                  (ref, month) async => CalendarMonth(
                    month: month,
                    days: [
                      for (var d = 1; d <= 28; d++)
                        CalendarDay(
                          date: '$month-${d.toString().padLeft(2, '0')}',
                          tithi: 'Pratipada',
                          paksha: 'shukla',
                          specials: [
                            if (d % 7 == 0)
                              const CalendarSpecial(
                                name: 'Ekadashi',
                                festival: false,
                              ),
                            if (d % 9 == 0)
                              const CalendarSpecial(
                                name: 'Lakshmi Pujan',
                                festival: true,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                dayBundleProvider.overrideWith((ref, _) async => bundle),
                notificationSchedulerProvider.overrideWithValue(
                  FakeScheduler(),
                ),
                voiceServiceProvider.overrideWithValue(FakeVoice()),
                appConfigProvider.overrideWithValue(
                  const AppConfig(
                    flavor: Flavor.dev,
                    apiBaseUrl: 'http://api.test',
                  ),
                ),
                morningSyncProvider.overrideWithValue(null),
                backgroundSyncProvider.overrideWithValue(null),
              ],
            );
            addTearDown(container.dispose);
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: const BhaktiApp(),
              ),
            );
            await tester.pumpAndSettle();
            container.read(routerProvider).go(route);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            // The route really rendered (not bounced to onboarding or an error).
            expect(container.read(routerProvider).state.matchedLocation, route);
            expect(find.byType(Scaffold), findsWidgets);
            expect(
              Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
              dark ? Brightness.dark : Brightness.light,
            );
            if (route == '/calendar') {
              expect(find.text('Ekadashi'), findsWidgets);
            }
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          },
        );
      }
    }
  }
}
