import 'package:bhakti/app/theme.dart';
import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/day_view.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

DailyBundle _bundleFor(
  BundleQuery q, {
  bool forecast = true,
  DateTime? savedAt,
}) => DailyBundle(
  savedAt: savedAt,
  date: q.date,
  lang: q.lang,
  rashi: q.rashi,
  location: q.location,
  cards: [
    PanchangCard(
      tithi: 'Tithi-${q.date}',
      paksha: 'shukla',
      nakshatra: 'Rohini',
      sunrise: '07:00',
      sunset: '17:58',
      specials: [],
    ),
    if (forecast)
      RashiPredictionCard(
        headline: 'Headline ${q.date} ${q.rashi.name}',
        overall: 'Overall ${q.rashi.name}.',
      ),
  ],
);

class _RecordingRepo extends DailyRepository {
  _RecordingRepo(DailyApi api, BundleCache cache, this.forced)
    : super(api: api, cache: cache);

  final List<bool> forced;

  @override
  Future<DailyBundle> getBundle(
    BundleQuery q, {
    bool forceRefresh = false,
  }) async {
    forced.add(forceRefresh);
    throw DioException(requestOptions: RequestOptions());
  }
}

class Harness {
  final queries = <BundleQuery>[];
  late FakeVoice voice;
  bool Function(BundleQuery) hasForecast = (_) => true;
  DateTime? savedAt;
  final forced = <bool>[];
  final shared = <String>[];
}

Future<Harness> pumpDay(
  WidgetTester tester, {
  DateTime? savedAt,
  String? date,
  String lang = 'en',
  String rashi = 'karka',
  String family = '[]',
}) async {
  final h = Harness()..savedAt = savedAt;
  SharedPreferences.setMockInitialValues({
    'profile':
        '{"lang":"$lang","rashi":"$rashi","name":"Asha","family":$family}',
  });
  final prefs = await SharedPreferences.getInstance();
  h.voice = FakeVoice();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        voiceServiceProvider.overrideWithValue(h.voice),
        dailyRepositoryProvider.overrideWithValue(
          _RecordingRepo(DailyApi(Dio()), PrefsBundleCache(prefs), h.forced),
        ),
        shareProvider.overrideWithValue((t) async => h.shared.add(t)),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
        dayBundleProvider.overrideWith((ref, q) async {
          h.queries.add(q);
          return _bundleFor(q, forecast: h.hasForecast(q), savedAt: h.savedAt);
        }),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: DayView(date: date)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('mr');
  });

  testWidgets('starts on today for the profile rashi', (tester) async {
    final h = await pumpDay(tester);
    expect(h.queries.single.date, '2026-12-08');
    expect(h.queries.single.rashi, Rashi.karka);
    expect(find.text('Headline 2026-12-08 karka'), findsOneWidget);
    expect(find.textContaining('Today'), findsWidgets);
    expect(find.byKey(const ValueKey('go-today')), findsNothing);
  });

  testWidgets('a saved copy shown while offline says when it was saved', (
    tester,
  ) async {
    await pumpDay(tester, savedAt: DateTime(2026, 12, 7, 18, 30));
    expect(find.byKey(const ValueKey('offline-saved')), findsOneWidget);
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(find.textContaining('Dec 7'), findsOneWidget);
  });

  testWidgets('fresh data shows no offline notice', (tester) async {
    await pumpDay(tester);
    expect(find.byKey(const ValueKey('offline-saved')), findsNothing);
  });

  testWidgets('next and previous day load that date from the backend', (
    tester,
  ) async {
    final h = await pumpDay(tester);
    await tester.tap(find.byKey(const ValueKey('next-day')));
    await tester.pumpAndSettle();
    expect(h.queries.last.date, '2026-12-09');
    expect(find.text('Headline 2026-12-09 karka'), findsOneWidget);
    expect(find.textContaining('Tomorrow'), findsOneWidget);

    // Two quick taps in a row must step twice (today -> yesterday).
    await tester.tap(find.byKey(const ValueKey('prev-day')));
    await tester.tap(find.byKey(const ValueKey('prev-day')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Yesterday'), findsOneWidget);
    expect(find.text('Headline 2026-12-07 karka'), findsOneWidget);
  });

  testWidgets('Today button brings you back, and is hidden on today', (
    tester,
  ) async {
    final h = await pumpDay(tester, date: '2026-12-20');
    expect(h.queries.single.date, '2026-12-20');
    await tester.tap(find.byKey(const ValueKey('go-today')));
    await tester.pumpAndSettle();
    expect(h.queries.last.date, '2026-12-08');
    expect(find.byKey(const ValueKey('go-today')), findsNothing);
  });

  testWidgets('the date picker selects any date', (tester) async {
    final h = await pumpDay(tester);
    await tester.tap(find.byKey(const ValueKey('pick-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(h.queries.last.date, '2026-12-15');
  });

  testWidgets('choosing another rashi shows that rashi for the same date', (
    tester,
  ) async {
    final h = await pumpDay(tester);
    await tester.tap(find.byKey(const ValueKey('pick-rashi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simha (Leo)').last);
    await tester.pumpAndSettle();
    expect(h.queries.last.date, '2026-12-08');
    expect(h.queries.last.rashi, Rashi.simha);
    expect(find.text('Headline 2026-12-08 simha'), findsOneWidget);
  });

  testWidgets('family chips switch whose forecast and greeting are shown', (
    tester,
  ) async {
    final h = await pumpDay(
      tester,
      family:
          '[{"name":"Mother","rashi":"simha"},{"name":"Ravi","rashi":"tula"}]',
    );
    expect(find.byKey(const ValueKey('person-0')), findsOneWidget);
    expect(find.text('Mother'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('person-1')));
    await tester.pumpAndSettle();
    expect(h.queries.last.rashi, Rashi.simha);
    expect(find.text('Headline 2026-12-08 simha'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('person-2')));
    await tester.pumpAndSettle();
    expect(h.queries.last.rashi, Rashi.tula);
    await tester.tap(find.byKey(const ValueKey('person-0')));
    await tester.pumpAndSettle();
    // Back to my own (served from the provider cache, so look at the screen).
    expect(find.text('Headline 2026-12-08 karka'), findsOneWidget);
    // Picking a rashi by hand clears the chip selection.
    await tester.tap(find.byKey(const ValueKey('pick-rashi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simha (Leo)').last);
    await tester.pumpAndSettle();
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(chips.where((c) => c.selected), isEmpty);
  });

  testWidgets('no family: no chips', (tester) async {
    await pumpDay(tester);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('a date without an approved forecast says so, Panchang stays', (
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
          voiceServiceProvider.overrideWithValue(FakeVoice()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
          dayBundleProvider.overrideWith(
            (ref, q) async => _bundleFor(q, forecast: false),
          ),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: DayView(date: '2027-03-01')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('no-forecast')), findsOneWidget);
    expect(find.textContaining('Tithi-2027-03-01'), findsWidgets);
  });

  testWidgets('with a forecast the not-ready note is absent', (tester) async {
    await pumpDay(tester);
    expect(find.byKey(const ValueKey('no-forecast')), findsNothing);
  });

  testWidgets('Listen on another date has no good-morning greeting', (
    tester,
  ) async {
    final h = await pumpDay(tester);
    await tester.tap(find.byKey(const ValueKey('voice-toggle')));
    await tester.pumpAndSettle();
    expect(h.voice.spoken.single, startsWith('Good morning, Asha.'));

    await tester.tap(find.byKey(const ValueKey('next-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice-toggle')));
    await tester.pumpAndSettle();
    final later = h.voice.spoken.last;
    expect(later, isNot(contains('Good morning')));
    expect(later, startsWith('On this day it is'));
    expect(later, contains('Overall karka.'));
  });

  testWidgets('moving to another day stops the voice', (tester) async {
    final h = await pumpDay(tester);
    final before = h.voice.stops;
    await tester.tap(find.byKey(const ValueKey('next-day')));
    await tester.pumpAndSettle();
    expect(h.voice.stops, greaterThan(before));
  });

  testWidgets('pull down asks the server again and keeps the day on screen', (
    tester,
  ) async {
    final h = await pumpDay(tester);
    final before = h.queries.length;
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(h.forced, [true]);
    expect(h.queries.length, greaterThan(before));
    expect(find.textContaining('Headline'), findsWidgets);
  });

  testWidgets('share sends the day as plain text', (tester) async {
    final h = await pumpDay(tester);
    await tester.tap(find.byKey(const ValueKey('share-day')));
    expect(h.shared, hasLength(1));
    expect(h.shared.single, contains('Bhakti'));
    expect(h.shared.single, contains('Tithi-2026-12-08'));
    expect(h.shared.single, contains('Headline 2026-12-08 karka'));
  });
}
