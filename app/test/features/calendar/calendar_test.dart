import 'dart:convert';
import 'dart:typed_data';

import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/calendar/data/calendar_providers.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/calendar/presentation/calendar_screen.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/background/background_refresh.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/features/widget/data/home_widget_publisher.dart';
import 'package:bhakti/features/widget/domain/widget_days.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

CalendarDay _day(String date, {List<CalendarSpecial> specials = const []}) =>
    CalendarDay(
      date: date,
      tithi: 'Pratipada',
      paksha: 'shukla',
      specials: specials,
    );

const _festival = CalendarSpecial(name: 'Lakshmi Pujan', festival: true);
const _vrat = CalendarSpecial(name: 'Ekadashi', festival: false);

class _FakeWidget implements WidgetPublisher {
  List<WidgetDay>? published;
  String? empty;

  @override
  Future<void> publish(
    List<WidgetDay> days, {
    required String emptyText,
  }) async {
    published = days;
    empty = emptyText;
  }

  @override
  Future<void> clear() async => published = const [];
}

/// Answers /v1/calendar and /v1/bundles for the background job.
class _Server implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final Object body;
    if (options.path == '/v1/calendar') {
      final month = options.queryParameters['month'] as String;
      body = {
        'month': month,
        'days': [
          for (var d = 1; d <= 28; d++)
            {
              'date': '$month-${d.toString().padLeft(2, '0')}',
              'tithi': 'T',
              'paksha': 'shukla',
              'specials': [
                if (d == 10) {'name': 'Festival', 'kind': 'festival'},
                if (d == 12) {'name': 'Vrat', 'kind': 'vrat'},
              ],
            },
        ],
      };
    } else {
      body = {'bundles': <Object>[]};
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('festival reminders: festivals only, evening before, future only', () {
    final plan = planFestivalReminders(
      days: [
        _day('2026-12-10', specials: [_festival]),
        _day('2026-12-12', specials: [_vrat]),
        _day('2026-12-07', specials: [_festival]), // reminder time has passed
        _day('2026-12-15'),
      ],
      now: DateTime(2026, 12, 7, 8),
      l10n: l10n,
    );
    expect(plan, hasLength(1));
    final n = plan.single;
    expect(n.at, DateTime(2026, 12, 9, 20));
    expect(n.title, 'Tomorrow: Lakshmi Pujan');
    expect(n.id, 1020261210);
    expect(n.payload, '/calendar?month=2026-12');
  });

  test('vrat reminders: only vrats when asked, one per day, both together', () {
    final days = [
      _day('2026-12-10', specials: [_festival, _vrat]),
      _day('2026-12-12', specials: [_vrat]),
    ];
    final now = DateTime(2026, 12, 7, 8);
    List<PlannedNotification> plan({
      bool festivals = true,
      bool vrats = false,
    }) => planFestivalReminders(
      days: days,
      now: now,
      l10n: l10n,
      festivals: festivals,
      vrats: vrats,
    );
    expect(plan().map((n) => n.title), ['Tomorrow: Lakshmi Pujan']);
    expect(plan(festivals: false, vrats: true).map((n) => n.title), [
      'Tomorrow: Ekadashi',
      'Tomorrow: Ekadashi',
    ]);
    final both = plan(vrats: true);
    expect(both.map((n) => n.title), [
      'Tomorrow: Lakshmi Pujan, Ekadashi',
      'Tomorrow: Ekadashi',
    ]);
    expect(both.map((n) => n.id).toSet(), hasLength(2));
    expect(plan(festivals: false), isEmpty);
  });

  test('vrat setting survives save and load, off by default', () {
    const p = UserProfile(lang: 'en', rashi: Rashi.mesha);
    expect(p.vratReminders, isFalse);
    final back = UserProfile.fromJson(p.copyWith(vratReminders: true).toJson());
    expect(back.vratReminders, isTrue);
    expect(back.festivalReminders, isFalse);
  });

  test(
    'background refresh adds reminders only when the setting is on',
    () async {
      Future<int> reminders({required bool on}) async {
        SharedPreferences.setMockInitialValues({
          'profile': '{"lang":"en","rashi":"mesha","festivalReminders":$on}',
        });
        final scheduler = FakeScheduler();
        final ok = await runBackgroundRefresh(
          prefs: await SharedPreferences.getInstance(),
          config: const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://t'),
          scheduler: scheduler,
          dio: Dio(BaseOptions(baseUrl: 'http://t'))
            ..httpClientAdapter = _Server(),
          clock: () => DateTime(2026, 12, 7, 8),
        );
        expect(ok, isTrue);
        return scheduler.scheduled.where((n) => n.id >= 1000000000).length;
      }

      expect(await reminders(on: false), 0);
      expect(await reminders(on: true), 1); // only the festival on the 10th
    },
  );

  test('widget is fed even when notifications are off (Marathi too)', () async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"mr","rashi":"mesha"}',
    });
    final widget = _FakeWidget();
    final scheduler = FakeScheduler(enabled: false);
    final ok = await runBackgroundRefresh(
      prefs: await SharedPreferences.getInstance(),
      config: const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://t'),
      scheduler: scheduler,
      dio: Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = _Server(),
      clock: () => DateTime(2026, 12, 7, 8),
      widget: widget,
    );
    expect(ok, isTrue);
    expect(widget.published, isNotNull);
    expect(widget.empty, contains('भक्ती'));
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, isTrue);
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    String? month,
    bool offline = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 20)),
          calendarMonthProvider.overrideWith(
            (ref, m) async => CalendarMonth(
              month: m,
              offline: offline,
              days: [
                for (var d = 1; d <= 30; d++)
                  _day(
                    '$m-${d.toString().padLeft(2, '0')}',
                    specials: [if (d == 8) _festival, if (d == 11) _vrat],
                  ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CalendarScreen(month: month),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a saved month shown offline says so', (tester) async {
    await pumpScreen(tester, offline: true);
    expect(find.byKey(const ValueKey('calendar-offline')), findsOneWidget);
    expect(find.textContaining('You are offline'), findsOneWidget);
  });

  testWidgets('a fresh month shows no offline notice', (tester) async {
    await pumpScreen(tester);
    expect(find.byKey(const ValueKey('calendar-offline')), findsNothing);
  });

  testWidgets('month view lists special days and navigates months', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('cal-2026-11-08')), findsOneWidget);
    expect(find.text('Lakshmi Pujan'), findsOneWidget);
    expect(find.textContaining('Festival'), findsWidgets);
    expect(find.text('Ekadashi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('cal-2026-12-08')), findsOneWidget);
  });

  testWidgets('opens on the month given by a reminder link', (tester) async {
    await pumpScreen(tester, month: '2027-01');
    expect(find.text('January 2027'), findsOneWidget);
  });

  testWidgets('no overflow at 200% text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await pumpScreen(tester);
    expect(tester.takeException(), isNull);
  });
}
