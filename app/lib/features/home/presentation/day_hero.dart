import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/lotus_motif.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The top of Home and Your Day: weekday and date, today's tithi, when it ends,
/// and any festival or vrat as a pill.
class DayHero extends StatelessWidget {
  const DayHero({required this.date, required this.panchang, super.key});

  final String date;
  final PanchangCard? panchang;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = panchang;
    final day = DateTime.tryParse(date);
    final dateText = day == null
        ? date
        : DateFormat('EEEE, d MMMM', l10n.localeName).format(day);
    final tithi = p == null ? null : tithiLine(l10n, p);
    final ends = p == null ? null : tithiEndsText(l10n, p, date);
    final on = scheme.onPrimaryContainer;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            Color.alphaBlend(
              scheme.tertiary.withAlpha(36),
              scheme.primaryContainer,
            ),
          ],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -6,
            bottom: -4,
            child: ExcludeSemantics(
              child: LotusMotif(color: scheme.primary.withAlpha(46), size: 120),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateText,
                  style: theme.textTheme.labelLarge?.copyWith(color: on),
                ),
                if (tithi != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    tithi,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: on,
                      fontSize: 26,
                    ),
                  ),
                ],
                if (ends != null)
                  Text(
                    ends,
                    style: theme.textTheme.bodyMedium?.copyWith(color: on),
                  ),
                if (p != null && p.specials.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in p.specials)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.auto_awesome,
                                  size: 16,
                                  color: scheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  s.name,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Krishna paksha, Amavasya".
String tithiLine(AppLocalizations l10n, PanchangCard c) {
  final paksha = c.paksha == 'shukla'
      ? l10n.paksha_shukla
      : l10n.paksha_krishna;
  return '$paksha, ${c.tithi}';
}

/// "Ends 14:10" (or "tomorrow"), or null when the backend sent no end time.
String? tithiEndsText(AppLocalizations l10n, PanchangCard c, String date) {
  final endsAt = c.tithiEndsAt;
  if (endsAt == null || endsAt.length < 16) return null;
  final time = endsAt.substring(11, 16);
  return endsAt.substring(0, 10) == date
      ? l10n.tithiEnds(time)
      : l10n.tithiEndsTomorrow(time);
}
