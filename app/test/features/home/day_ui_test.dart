import 'package:bhakti/app/theme.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/day_hero.dart';
import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:bhakti/features/home/presentation/lucky_colour.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

Widget host(
  Widget child, {
  String lang = 'en',
  Brightness b = Brightness.light,
}) => MaterialApp(
  theme: buildTheme(b),
  locale: Locale(lang),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

const _panchang = PanchangCard(
  tithi: 'Amavasya',
  paksha: 'krishna',
  nakshatra: 'Anuradha',
  sunrise: '06:54',
  sunset: '17:58',
  rahukaal: '15:12-16:35',
  tithiEndsAt: '2026-12-08T04:10',
  specials: [PanchangSpecial(name: 'Amavasya')],
);
const _forecast = RashiPredictionCard(
  headline: 'Steady day',
  overall: 'Go calmly.',
  luckyColour: 'Orange',
  luckyNumber: 7,
);
const _bundle = DailyBundle(
  date: '2026-12-08',
  lang: 'en',
  rashi: Rashi.karka,
  location: 'pune',
  // Backend order: Panchang first.
  cards: [_panchang, _forecast],
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('mr');
  });

  test('lucky colour names, Marathi and English, map to a colour', () {
    expect(luckyColourFor('Orange'), isNotNull);
    expect(luckyColourFor(' orange '), luckyColourFor('Orange'));
    expect(luckyColourFor('केशरी'), isNotNull);
    expect(luckyColourFor('निळा'), isNotNull);
    expect(luckyColourFor('Red'), isNot(luckyColourFor('Green')));
  });

  test('an unknown colour name gets no colour rather than a wrong one', () {
    expect(luckyColourFor('Mauve-ish'), isNull);
    expect(luckyColourFor(''), isNull);
  });

  testWidgets('forecast comes before the Panchang details', (tester) async {
    await tester.pumpWidget(host(Column(children: dayWidgets(_bundle))));
    final forecast = tester.getTopLeft(find.text('Steady day')).dy;
    final panchang = tester.getTopLeft(find.text('Good times')).dy;
    final hero = tester.getTopLeft(find.text('Krishna paksha, Amavasya')).dy;
    expect(hero, lessThan(forecast));
    expect(forecast, lessThan(panchang));
  });

  testWidgets('hero shows date, tithi, end time and the special day', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const DayHero(date: '2026-12-08', panchang: _panchang)),
    );
    expect(find.text('Tuesday, 8 December'), findsOneWidget);
    expect(find.text('Krishna paksha, Amavasya'), findsOneWidget);
    expect(find.text('Amavasya'), findsOneWidget); // the pill
    expect(find.textContaining('04:10'), findsOneWidget);
  });

  testWidgets('hero without Panchang data still shows the date', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const DayHero(date: '2026-12-08', panchang: null)),
    );
    expect(find.text('Tuesday, 8 December'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('times to avoid are separate from good times', (tester) async {
    await tester.pumpWidget(host(Column(children: dayWidgets(_bundle))));
    expect(find.text('Good times'), findsOneWidget);
    expect(find.text('Times to avoid'), findsOneWidget);
    final avoidBox = tester.getRect(
      find
          .ancestor(
            of: find.text('Times to avoid'),
            matching: find.byType(Container),
          )
          .first,
    );
    final rahu = tester.getCenter(find.text('Rahu Kaal'));
    expect(avoidBox.contains(rahu), isTrue);
    final sunrise = tester.getCenter(find.text('Sunrise'));
    expect(avoidBox.contains(sunrise), isFalse);
  });

  testWidgets('lucky colour gets a swatch, unknown names a neutral dot', (
    tester,
  ) async {
    await tester.pumpWidget(host(Column(children: dayWidgets(_bundle))));
    expect(find.byKey(const ValueKey('lucky-swatch')), findsOneWidget);
    final dot = tester.widget<Container>(
      find.byKey(const ValueKey('lucky-swatch')),
    );
    expect((dot.decoration! as BoxDecoration).color, luckyColourFor('Orange'));

    const odd = DailyBundle(
      date: '2026-12-08',
      lang: 'en',
      rashi: Rashi.karka,
      location: 'pune',
      cards: [
        RashiPredictionCard(
          headline: 'h',
          overall: 'o',
          luckyColour: 'Mauve-ish',
        ),
      ],
    );
    await tester.pumpWidget(host(Column(children: dayWidgets(odd))));
    expect(find.text('Mauve-ish'), findsOneWidget);
    final neutral = tester.widget<Container>(
      find.byKey(const ValueKey('lucky-swatch')),
    );
    expect((neutral.decoration! as BoxDecoration).color, Colors.transparent);
  });

  testWidgets('Marathi: labels and Devanagari font are used', (tester) async {
    const mr = DailyBundle(
      date: '2026-12-08',
      lang: 'mr',
      rashi: Rashi.karka,
      location: 'pune',
      cards: [
        RashiPredictionCard(
          headline: 'शुभ दिवस',
          overall: 'सर्व ठीक',
          career: 'प्रगती',
          luckyColour: 'केशरी',
          luckyNumber: 4,
        ),
      ],
    );
    await tester.pumpWidget(host(Column(children: dayWidgets(mr)), lang: 'mr'));
    expect(find.text('कामकाज'), findsOneWidget);
    expect(find.text('शुभ रंग'), findsOneWidget);
    expect(find.text('केशरी'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('शुभ दिवस')))
          .textTheme
          .titleLarge
          ?.fontFamily,
      'NotoSansDevanagari',
    );
  });

  test('dark theme keeps the warm palette and its own avoid/good tints', () {
    final light = buildTheme(Brightness.light);
    final dark = buildTheme(Brightness.dark);
    expect(light.extension<BhaktiColors>(), BhaktiColors.light);
    expect(dark.extension<BhaktiColors>(), BhaktiColors.dark);
    expect(light.colorScheme.primary, isNot(dark.colorScheme.primary));
  });
}
