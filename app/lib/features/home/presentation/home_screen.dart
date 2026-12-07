import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: bundle.when(
        data: (b) => ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final card in b.cards) _CardView(card: card)],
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

class _CardView extends StatelessWidget {
  const _CardView({required this.card});

  final DailyCard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (title, lines) = switch (card) {
      PanchangCard c => (
        l10n.panchangTitle,
        [
          l10n.tithi(c.tithi),
          l10n.nakshatra(c.nakshatra),
          l10n.sunriseSunset(c.sunrise, c.sunset),
          for (final s in c.specials) s.name,
        ],
      ),
      RashiPredictionCard c => (
        l10n.rashiTitle,
        [
          c.headline,
          c.overall,
          if (c.luckyColour != null) l10n.luckyColour(c.luckyColour!),
          if (c.luckyNumber != null) l10n.luckyNumber('${c.luckyNumber}'),
          if (c.caution != null) l10n.caution(c.caution!),
        ],
      ),
      DinviseshCard c => (
        l10n.dinviseshTitle,
        [for (final i in c.items) _dinviseshLine(i)],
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

String _dinviseshLine(DinviseshItem i) =>
    i.year == null ? i.text : '${i.year}: ${i.text}';
