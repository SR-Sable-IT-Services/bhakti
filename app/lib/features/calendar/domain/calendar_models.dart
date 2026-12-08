/// One special day on the calendar. Festivals are the big days; vrats are
/// recurring observances (Ekadashi, Sankashti, ...).
class CalendarSpecial {
  const CalendarSpecial({required this.name, required this.festival});

  factory CalendarSpecial.fromJson(Map<String, dynamic> json) =>
      CalendarSpecial(
        name: json['name'] as String,
        festival: json['kind'] == 'festival',
      );

  final String name;
  final bool festival;
}

class CalendarDay {
  const CalendarDay({
    required this.date,
    required this.tithi,
    required this.paksha,
    required this.specials,
  });

  factory CalendarDay.fromJson(Map<String, dynamic> json) => CalendarDay(
    date: json['date'] as String,
    tithi: json['tithi'] as String,
    paksha: json['paksha'] as String,
    specials: [
      for (final s in (json['specials'] as List<dynamic>? ?? const []))
        CalendarSpecial.fromJson(s as Map<String, dynamic>),
    ],
  );

  /// `YYYY-MM-DD`.
  final String date;
  final String tithi;

  /// `shukla` or `krishna`.
  final String paksha;
  final List<CalendarSpecial> specials;

  int get dayOfMonth => int.parse(date.substring(8));
  bool get hasFestival => specials.any((s) => s.festival);
}

class CalendarMonth {
  const CalendarMonth({
    required this.month,
    required this.days,
    this.offline = false,
  });

  factory CalendarMonth.fromJson(
    Map<String, dynamic> json, {
    bool offline = false,
  }) => CalendarMonth(
    offline: offline,
    month: json['month'] as String,
    days: [
      for (final d in (json['days'] as List<dynamic>))
        CalendarDay.fromJson(d as Map<String, dynamic>),
    ],
  );

  /// `YYYY-MM`.
  final String month;
  final List<CalendarDay> days;

  /// True when the server could not be reached and an earlier saved copy is
  /// shown instead.
  final bool offline;
}
