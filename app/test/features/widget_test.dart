import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/widget/domain/widget_days.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

DailyBundle _bundle(String date, {List<String> specials = const []}) =>
    DailyBundle(
      date: date,
      lang: 'en',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [
        PanchangCard(
          tithi: 'Pratipada',
          paksha: 'shukla',
          nakshatra: 'Ashwini',
          sunrise: '06:50',
          sunset: '18:00',
          specials: [for (final s in specials) PanchangSpecial(name: s)],
        ),
        const RashiPredictionCard(headline: 'A calm day', overall: 'ok'),
      ],
    );

CalendarDay _cal(String date, {bool festival = false}) => CalendarDay(
  date: date,
  tithi: 'T',
  paksha: 'shukla',
  specials: [CalendarSpecial(name: 'Diwali', festival: festival)],
);

void main() {
  setUpAll(() => initializeDateFormatting('en'));
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('one entry per day with headline and the next festival after it', () {
    final days = buildWidgetDays(
      bundles: [_bundle('2026-11-06'), _bundle('2026-11-08')],
      calendar: [
        _cal('2026-11-05'),
        _cal('2026-11-08', festival: true),
        _cal('2026-11-20', festival: true),
      ],
      l10n: l10n,
    );
    expect(days.map((d) => d.date), ['2026-11-06', '2026-11-08']);
    expect(days.first.subtitle, 'A calm day');
    expect(days.first.footer, 'Next: Diwali, Nov 8');
    // On the festival day itself the "next" one is the later festival.
    expect(days.last.footer, 'Next: Diwali, Nov 20');
  });

  test('no calendar data: footer is empty, not broken', () {
    final days = buildWidgetDays(
      bundles: [_bundle('2026-11-06')],
      calendar: const [],
      l10n: l10n,
    );
    expect(days.single.footer, isEmpty);
    expect(days.single.toJson().keys, ['date', 'title', 'subtitle', 'footer']);
  });
}
