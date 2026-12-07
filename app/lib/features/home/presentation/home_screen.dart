import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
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
          children: [
            for (final card in b.cards)
              DailyCardView(card: card, date: b.date, rashi: b.rashi),
          ],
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
    final (title, lines) = switch (card) {
      PanchangCard c => (l10n.panchangTitle, _panchangLines(l10n, c, date)),
      RashiPredictionCard c => (
        l10n.rashiTitleFor(l10n.rashiName(rashi)),
        [
          c.headline,
          c.overall,
          if (c.career != null) l10n.forecastCareer(c.career!),
          if (c.money != null) l10n.forecastMoney(c.money!),
          if (c.health != null) l10n.forecastHealth(c.health!),
          if (c.relations != null) l10n.forecastRelations(c.relations!),
          if (c.luckyColour != null) l10n.luckyColour(c.luckyColour!),
          if (c.luckyNumber != null) l10n.luckyNumber('${c.luckyNumber}'),
          if (c.caution != null) l10n.caution(c.caution!),
          l10n.forecastDisclaimer,
        ],
      ),
      RashiWeeklyCard c => (
        l10n.weeklyTitleFor(l10n.rashiName(rashi)),
        [
          _weekRange(l10n, c),
          c.headline,
          c.overall,
          if (c.career != null) l10n.forecastCareer(c.career!),
          if (c.money != null) l10n.forecastMoney(c.money!),
          if (c.health != null) l10n.forecastHealth(c.health!),
          if (c.relations != null) l10n.forecastRelations(c.relations!),
          if (c.luckyColour != null) l10n.luckyColour(c.luckyColour!),
          if (c.luckyNumber != null) l10n.luckyNumber('${c.luckyNumber}'),
          if (c.caution != null) l10n.caution(c.caution!),
          l10n.forecastDisclaimer,
        ],
      ),
      DinviseshCard c => (
        l10n.dinviseshTitle,
        [
          for (final i in c.items) _dinviseshLine(l10n, i),
          for (final name in {
            for (final i in c.items)
              if (i.source != null) i.source!,
          })
            l10n.dinviseshSource(name),
        ],
      ),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(line),
              ),
          ],
        ),
      ),
    );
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

List<String> _panchangLines(
  AppLocalizations l10n,
  PanchangCard c,
  String date,
) {
  final paksha = c.paksha == 'shukla'
      ? l10n.paksha_shukla
      : l10n.paksha_krishna;
  final endsAt = c.tithiEndsAt;
  String? ends;
  if (endsAt != null && endsAt.length >= 16) {
    final time = endsAt.substring(11, 16);
    ends = endsAt.substring(0, 10) == date
        ? l10n.tithiEnds(time)
        : l10n.tithiEndsTomorrow(time);
  }
  return [
    for (final s in c.specials) s.name,
    '${l10n.tithi('$paksha, ${c.tithi}')}${ends == null ? '' : ' ($ends)'}',
    l10n.nakshatra(c.nakshatra),
    if (c.yoga != null && c.karana != null) l10n.yogaKarana(c.yoga!, c.karana!),
    if (c.marathiMonth != null) l10n.lunarMonth(c.marathiMonth!),
    l10n.sunriseSunset(c.sunrise, c.sunset),
    if (c.moonRashi != null) l10n.moonRashi(c.moonRashi!),
    if (c.brahmaMuhurta != null) l10n.brahmaMuhurta(c.brahmaMuhurta!),
    if (c.abhijit != null) l10n.abhijit(c.abhijit!),
    if (c.rahukaal != null) l10n.rahukaal(c.rahukaal!),
    if (c.yamaganda != null) l10n.yamaganda(c.yamaganda!),
    if (c.gulika != null) l10n.gulika(c.gulika!),
  ];
}

String _weekRange(AppLocalizations l10n, RashiWeeklyCard c) {
  final fmt = DateFormat.MMMd(l10n.localeName);
  final start = DateTime.tryParse(c.weekStart);
  final end = DateTime.tryParse(c.weekEnd);
  if (start == null || end == null) return '${c.weekStart} - ${c.weekEnd}';
  return l10n.weekRange(fmt.format(start), fmt.format(end));
}
