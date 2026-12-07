import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/day_hero.dart';
import 'package:bhakti/features/home/presentation/forecast_card_view.dart';
import 'package:bhakti/features/home/presentation/panchang_card_view.dart';
import 'package:bhakti/features/rashi/presentation/rashi_names.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bundle = ref.watch(todayBundleProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            key: const ValueKey('open-calendar'),
            tooltip: l10n.calendarTitle,
            icon: const Icon(Icons.calendar_month),
            onPressed: () => context.push('/calendar'),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: bundle.when(
        data: (b) => ListView(
          padding: const EdgeInsets.all(16),
          children: dayWidgets(b),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.loadError, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(todayBundleProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero first, then the cards in reading order: forecast, weekly outlook,
/// Panchang details, Dinvishesh. [afterHero] goes between hero and cards.
List<Widget> dayWidgets(DailyBundle b, {Widget? afterHero}) {
  int rank(DailyCard c) => switch (c) {
    RashiPredictionCard() => 0,
    RashiWeeklyCard() => 1,
    PanchangCard() => 2,
    DinviseshCard() => 3,
  };
  final ordered = [...b.cards]..sort((x, y) => rank(x).compareTo(rank(y)));
  return [
    DayHero(date: b.date, panchang: b.card<PanchangCard>()),
    ?afterHero,
    for (final card in ordered)
      DailyCardView(card: card, date: b.date, rashi: b.rashi),
  ];
}

class DailyCardView extends StatelessWidget {
  const DailyCardView({
    super.key,
    required this.card,
    required this.date,
    required this.rashi,
  });

  final DailyCard card;
  final String date;
  final Rashi rashi;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    switch (card) {
      case final PanchangCard c:
        return PanchangCardView(card: c);
      case final RashiPredictionCard c:
        return ForecastCardView(
          title: l10n.rashiTitleFor(l10n.rashiName(rashi)),
          headline: c.headline,
          overall: c.overall,
          career: c.career,
          money: c.money,
          health: c.health,
          relations: c.relations,
          luckyColour: c.luckyColour,
          luckyNumber: c.luckyNumber,
          caution: c.caution,
        );
      case final RashiWeeklyCard c:
        return ForecastCardView(
          title: l10n.weeklyTitleFor(l10n.rashiName(rashi)),
          subtitle: _weekRange(l10n, c),
          headline: c.headline,
          overall: c.overall,
          career: c.career,
          money: c.money,
          health: c.health,
          relations: c.relations,
          luckyColour: c.luckyColour,
          luckyNumber: c.luckyNumber,
          caution: c.caution,
        );
      case final DinviseshCard c:
        final lines = [
          for (final i in c.items) _dinviseshLine(l10n, i),
          for (final name in {
            for (final i in c.items)
              if (i.source != null) i.source!,
          })
            l10n.dinviseshSource(name),
        ];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.dinviseshTitle, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(line, style: theme.textTheme.bodyLarge),
                  ),
              ],
            ),
          ),
        );
    }
  }
}

String _dinviseshLine(AppLocalizations l10n, DinviseshItem i) {
  final kind = switch (i.kind) {
    'birth' => l10n.kindBirth,
    'death' => l10n.kindDeath,
    'festival' => l10n.kindFestival,
    _ => l10n.kindEvent,
  };
  return i.year == null
      ? l10n.dinviseshItemNoYear(kind, i.text)
      : l10n.dinviseshItem(kind, '${i.year}', i.text);
}

String _weekRange(AppLocalizations l10n, RashiWeeklyCard c) {
  final fmt = DateFormat.MMMd(l10n.localeName);
  final start = DateTime.tryParse(c.weekStart);
  final end = DateTime.tryParse(c.weekEnd);
  if (start == null || end == null) return '${c.weekStart} - ${c.weekEnd}';
  return l10n.weekRange(fmt.format(start), fmt.format(end));
}
