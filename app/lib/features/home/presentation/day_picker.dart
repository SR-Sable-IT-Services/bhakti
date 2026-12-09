import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/features/rashi/presentation/rashi_names.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Pick the day to look at (previous / next / calendar) and, for that day, the
/// rashi (the profile's by default). Everything is 48dp or larger.
class DayPicker extends ConsumerWidget {
  const DayPicker({
    required this.date,
    required this.today,
    required this.rashi,
    required this.onDate,
    required this.onShift,
    required this.onRashi,
    this.family = const [],
    this.person = 0,
    this.onPerson,
    super.key,
  });

  /// `YYYY-MM-DD`.
  final String date;
  final String today;
  final Rashi rashi;
  final ValueChanged<String> onDate;

  /// Move by whole days (negative = back), from the view's latest date.
  final ValueChanged<int> onShift;
  final ValueChanged<Rashi> onRashi;

  /// Other people the user added; chips let one switch between them.
  final List<FamilyMember> family;

  /// 0 = the user, 1.. = [family] member, -1 = a rashi picked by hand.
  final int person;
  final ValueChanged<int>? onPerson;

  DateTime get _day => DateTime.parse(date);

  String _label(AppLocalizations l10n) {
    final t = DateTime.parse(today);
    final diff = DateTime(
      _day.year,
      _day.month,
      _day.day,
    ).difference(DateTime(t.year, t.month, t.day)).inDays;
    final short = DateFormat('EEE, d MMM', l10n.localeName).format(_day);
    return switch (diff) {
      0 => '${l10n.dayToday} · $short',
      1 => '${l10n.dayTomorrow} · $short',
      -1 => '${l10n.dayYesterday} · $short',
      _ => short,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = DateTime.parse(today);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('prev-day'),
                tooltip: l10n.prevDay,
                icon: const Icon(Icons.chevron_left),
                onPressed: () => onShift(-1),
              ),
              Expanded(
                child: TextButton.icon(
                  key: const ValueKey('pick-date'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                  icon: const Icon(Icons.calendar_today_outlined, size: 20),
                  label: Text(
                    _label(l10n),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge,
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      helpText: l10n.pickDate,
                      initialDate: _day,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 3, 12, 31),
                    );
                    if (picked != null) onDate(formatDate(picked));
                  },
                ),
              ),
              IconButton(
                key: const ValueKey('next-day'),
                tooltip: l10n.nextDay,
                icon: const Icon(Icons.chevron_right),
                onPressed: () => onShift(1),
              ),
            ],
          ),
          if (family.isNotEmpty && onPerson != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i <= family.length; i++)
                    ChoiceChip(
                      key: ValueKey('person-$i'),
                      label: Text(i == 0 ? l10n.personMe : family[i - 1].name),
                      selected: person == i,
                      onSelected: (_) => onPerson!(i),
                    ),
                ],
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PopupMenuButton<Rashi>(
                key: const ValueKey('pick-rashi'),
                tooltip: l10n.rashiPicker,
                initialValue: rashi,
                onSelected: onRashi,
                itemBuilder: (_) => [
                  for (final r in Rashi.values)
                    PopupMenuItem(
                      value: r,
                      child: Text(
                        l10n.rashiName(r),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                ],
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.rashiName(rashi),
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              if (date != today)
                TextButton(
                  key: const ValueKey('go-today'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => onDate(today),
                  child: Text(l10n.dayToday),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
