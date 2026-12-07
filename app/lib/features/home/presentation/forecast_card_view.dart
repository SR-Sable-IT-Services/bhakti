import 'package:bhakti/app/theme.dart';
import 'package:bhakti/features/home/presentation/lucky_colour.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A daily or weekly forecast: headline and overall first and large, then one
/// icon row per area, lucky colour and number, and the caution in a callout.
class ForecastCardView extends StatelessWidget {
  const ForecastCardView({
    required this.title,
    required this.headline,
    required this.overall,
    this.subtitle,
    this.career,
    this.money,
    this.health,
    this.relations,
    this.luckyColour,
    this.luckyNumber,
    this.caution,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String headline;
  final String overall;
  final String? career;
  final String? money;
  final String? health;
  final String? relations;
  final String? luckyColour;
  final int? luckyNumber;
  final String? caution;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = BhaktiColors.of(context);
    final rows = <(IconData, String, String)>[
      if (career != null) (Icons.work_outline, l10n.labelCareer, career!),
      if (money != null) (Icons.savings_outlined, l10n.labelMoney, money!),
      if (health != null) (Icons.spa_outlined, l10n.labelHealth, health!),
      if (relations != null)
        (Icons.favorite_border, l10n.labelRelations, relations!),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 8),
            Text(headline, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(overall, style: theme.textTheme.bodyLarge),
            if (rows.isNotEmpty) const SizedBox(height: 14),
            for (final (icon, label, text) in rows)
              _InsightRow(icon: icon, label: label, text: text),
            if (luckyColour != null || luckyNumber != null) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (luckyColour != null)
                    _LuckyPill(
                      label: l10n.labelLuckyColour,
                      value: luckyColour!,
                      leading: _Swatch(colour: luckyColourFor(luckyColour!)),
                    ),
                  if (luckyNumber != null)
                    _LuckyPill(
                      label: l10n.labelLuckyNumber,
                      value: '$luckyNumber',
                      leading: const _NumberBadge(),
                    ),
                ],
              ),
            ],
            if (caution != null) ...[
              const SizedBox(height: 14),
              MergeSemantics(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.avoid,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.info_outline,
                          size: 22,
                          color: colors.onAvoid,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.labelCaution,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.onAvoid,
                              ),
                            ),
                            Text(
                              caution!,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colors.onAvoid,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              l10n.forecastDisclaimer,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.label,
    required this.text,
  });

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(text, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LuckyPill extends StatelessWidget {
  const _LuckyPill({
    required this.label,
    required this.value,
    required this.leading,
  });

  final String label;
  final String value;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: leading),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round colour dot with an outline so white and cream stay visible. Unknown
/// colour names get a neutral dot, never a wrong colour.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.colour});

  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return Container(
      key: const ValueKey('lucky-swatch'),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colour ?? Colors.transparent,
        border: Border.all(color: outline, width: 1.5),
      ),
      child: colour == null
          ? Icon(Icons.palette_outlined, size: 16, color: outline)
          : null,
    );
  }
}

/// Decorative icon in a round badge; the number itself is the readable text beside it.
class _NumberBadge extends StatelessWidget {
  const _NumberBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary),
      child: Icon(Icons.tag, size: 16, color: scheme.onPrimary),
    );
  }
}
