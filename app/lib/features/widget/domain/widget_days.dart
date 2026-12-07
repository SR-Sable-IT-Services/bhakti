import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';

/// What the home-screen widget shows for one date. The widget picks the entry
/// for the current date by itself, so it stays correct without the app running.
class WidgetDay {
  const WidgetDay({
    required this.date,
    required this.title,
    required this.subtitle,
    this.footer = '',
  });

  /// `YYYY-MM-DD`.
  final String date;

  /// Tithi, with the festival first on a festival day.
  final String title;

  /// The rashi headline (or the nakshatra when there is no forecast).
  final String subtitle;

  /// "Next festival: ..." or empty.
  final String footer;

  Map<String, String> toJson() => {
    'date': date,
    'title': title,
    'subtitle': subtitle,
    'footer': footer,
  };
}

/// One widget entry per bundle. [calendar] supplies the next festival after
/// each date; pass an empty list when it is unavailable.
List<WidgetDay> buildWidgetDays({
  required List<DailyBundle> bundles,
  required List<CalendarDay> calendar,
  required AppLocalizations l10n,
}) {
  final festivals = calendar.where((d) => d.hasFestival).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return [
    for (final b in bundles)
      () {
        final text = notificationText(l10n, b);
        final next = festivals
            .where((d) => d.date.compareTo(b.date) > 0)
            .firstOrNull;
        return WidgetDay(
          date: b.date,
          title: text.title,
          subtitle: text.body,
          footer: next == null
              ? ''
              : l10n.widgetNextFestival(
                  next.specials.firstWhere((s) => s.festival).name,
                  DateFormat.MMMd(l10n.localeName)
                      .format(DateTime.parse(next.date)),
                ),
        );
      }(),
  ];
}
