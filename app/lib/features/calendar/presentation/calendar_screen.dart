import 'package:bhakti/features/calendar/data/calendar_providers.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Month grid with a marker on festival and observance days, and the month's
/// special days listed underneath.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({this.month, super.key});

  /// `YYYY-MM` to open on; defaults to the current month.
  final String? month;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = _initial();

  DateTime _initial() {
    final m = widget.month;
    final parsed = m == null ? null : DateTime.tryParse('$m-01');
    final now = ref.read(clockProvider)();
    return parsed ?? DateTime(now.year, now.month);
  }

  String get _key => formatDate(_month).substring(0, 7);

  void _shift(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final data = ref.watch(calendarMonthProvider(_key));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('calendar-prev'),
                tooltip: l10n.calendarPrevMonth,
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(-1),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM(locale).format(_month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const ValueKey('calendar-next'),
                tooltip: l10n.calendarNextMonth,
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shift(1),
              ),
            ],
          ),
          data.when(
            data: (m) => _MonthView(month: m, locale: locale),
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    l10n.calendarLoadError,
                    key: const ValueKey('calendar-error'),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(calendarMonthProvider(_key)),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  const _MonthView({required this.month, required this.locale});

  final CalendarMonth month;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = DateTime.parse('${month.month}-01');
    final lead = first.weekday % 7; // Sunday-first grid
    final specialDays = month.days.where((d) => d.specials.isNotEmpty).toList();
    // 2023-01-01 was a Sunday: a stable source of weekday names.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale).format(DateTime(2023, 1, 1 + i)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (month.offline)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.calendarOffline,
              key: const ValueKey('calendar-offline'),
            ),
          ),
        Row(
          children: [
            for (final w in weekdays)
              Expanded(
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (final d in month.days) _DayCell(day: d, l10n: l10n),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            _Legend(Icons.celebration, l10n.legendFestival),
            _Legend(Icons.spa_outlined, l10n.legendVrat),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          l10n.calendarThisMonth,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (specialDays.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.calendarNone),
          ),
        for (final d in specialDays) _SpecialRow(day: d, locale: locale),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.l10n});

  final CalendarDay day;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = day.specials.isEmpty
        ? '${day.dayOfMonth}'
        : '${day.dayOfMonth}, ${day.specials.map((s) => s.name).join(', ')}';
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: () => context.push('/today?date=${day.date}'),
      child: InkWell(
        key: ValueKey('cal-${day.date}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/today?date=${day.date}'),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: day.hasFestival ? scheme.primaryContainer : null,
            borderRadius: BorderRadius.circular(8),
            border: day.specials.isNotEmpty && !day.hasFestival
                ? Border.all(color: scheme.primary)
                : null,
          ),
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${day.dayOfMonth}'),
              ),
              if (day.specials.isNotEmpty)
                PositionedDirectional(
                  end: 2,
                  top: 1,
                  child: ExcludeSemantics(
                    child: Icon(
                      day.hasFestival ? Icons.celebration : Icons.spa_outlined,
                      size: 10,
                      color: scheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecialRow extends StatelessWidget {
  const _SpecialRow({required this.day, required this.locale});

  final CalendarDay day;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = DateFormat.MMMEd(locale).format(DateTime.parse(day.date));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => context.push('/today?date=${day.date}'),
      title: Text(day.specials.map((s) => s.name).join(', ')),
      subtitle: Text(
        '$date · ${day.tithi} · '
        '${day.hasFestival ? l10n.calendarFestivalMark : l10n.calendarVratMark}',
      ),
    );
  }
}
