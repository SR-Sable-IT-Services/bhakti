import 'package:bhakti/app/theme.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Panchang as facts first (nakshatra, yoga, ...), then the good times, then the
/// times to avoid in their own warm-red box.
class PanchangCardView extends StatelessWidget {
  const PanchangCardView({required this.card, super.key});

  final PanchangCard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = BhaktiColors.of(context);
    final facts = <(String, String)>[
      (l10n.labelNakshatra, card.nakshatra),
      if (card.yoga != null) (l10n.labelYoga, card.yoga!),
      if (card.karana != null) (l10n.labelKarana, card.karana!),
      if (card.marathiMonth != null) (l10n.labelMonth, card.marathiMonth!),
      if (card.moonRashi != null) (l10n.labelMoonSign, card.moonRashi!),
    ];
    final good = <(String, String)>[
      (l10n.labelSunrise, card.sunrise),
      (l10n.labelSunset, card.sunset),
      if (card.brahmaMuhurta != null) (l10n.labelBrahma, card.brahmaMuhurta!),
      if (card.abhijit != null) (l10n.labelAbhijit, card.abhijit!),
    ];
    final avoid = <(String, String)>[
      if (card.rahukaal != null) (l10n.labelRahu, card.rahukaal!),
      if (card.yamaganda != null) (l10n.labelYamaganda, card.yamaganda!),
      if (card.gulika != null) (l10n.labelGulika, card.gulika!),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.panchangTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (l, v) in facts) _FactTile(label: l, value: v),
              ],
            ),
            const SizedBox(height: 16),
            _Group(
              icon: Icons.wb_sunny_outlined,
              title: l10n.groupGoodTimes,
              background: colors.good,
              foreground: colors.onGood,
              rows: good,
            ),
            if (avoid.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Group(
                icon: Icons.block,
                title: l10n.groupAvoidTimes,
                background: colors.avoid,
                foreground: colors.onAvoid,
                rows: avoid,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withAlpha(110),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.icon,
    required this.title,
    required this.background,
    required this.foreground,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final Color background;
  final Color foreground;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 20, color: foreground)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final (label, value) in rows)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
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
