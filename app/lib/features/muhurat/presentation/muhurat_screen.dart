import 'package:bhakti/features/muhurat/data/muhurat_providers.dart';
import 'package:bhakti/features/muhurat/domain/muhurat_models.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Pick something to start (a venture, a vehicle, a home, studies) and see
/// which of the next 30 days are favourable, with the reasons and the time of
/// day to use or avoid. Simplified general rules: always shows the disclaimer.
class MuhuratScreen extends ConsumerStatefulWidget {
  const MuhuratScreen({super.key});

  @override
  ConsumerState<MuhuratScreen> createState() => _MuhuratScreenState();
}

class _MuhuratScreenState extends ConsumerState<MuhuratScreen> {
  MuhuratActivity _activity = MuhuratActivity.venture;
  bool _goodOnly = true;

  String _label(AppLocalizations l10n, MuhuratActivity a) => switch (a) {
    MuhuratActivity.venture => l10n.muhuratVenture,
    MuhuratActivity.vehicle => l10n.muhuratVehicle,
    MuhuratActivity.home => l10n.muhuratHome,
    MuhuratActivity.education => l10n.muhuratEducation,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(muhuratProvider(_activity));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.muhuratTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in MuhuratActivity.values)
                ChoiceChip(
                  key: ValueKey('muhurat-${a.name}'),
                  label: Text(_label(l10n, a)),
                  selected: a == _activity,
                  onSelected: (_) => setState(() => _activity = a),
                ),
            ],
          ),
          SwitchListTile(
            key: const ValueKey('muhurat-good-only'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.muhuratGoodOnly),
            value: _goodOnly,
            onChanged: (v) => setState(() => _goodOnly = v),
          ),
          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Column(
              children: [
                Text(
                  l10n.muhuratLoadError,
                  key: const ValueKey('muhurat-error'),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(muhuratProvider(_activity)),
                  child: Text(l10n.retry),
                ),
              ],
            ),
            data: (r) {
              final days = [
                for (final d in r.days)
                  if (!_goodOnly || d.rating == MuhuratRating.good) d,
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (days.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        l10n.muhuratNoDays,
                        key: const ValueKey('muhurat-none'),
                      ),
                    ),
                  for (final d in days) _DayTile(day: d),
                  const SizedBox(height: 12),
                  Text(
                    r.disclaimer,
                    key: const ValueKey('muhurat-disclaimer'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day});

  final MuhuratDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = DateTime.parse(day.date);
    final (label, icon) = switch (day.rating) {
      MuhuratRating.good => (
        l10n.muhuratRatingGood,
        Icons.check_circle_outline,
      ),
      MuhuratRating.fair => (
        l10n.muhuratRatingFair,
        Icons.remove_circle_outline,
      ),
      MuhuratRating.avoid => (l10n.muhuratRatingAvoid, Icons.cancel_outlined),
    };
    return Card(
      child: ExpansionTile(
        key: ValueKey('muhurat-day-${day.date}'),
        leading: Icon(icon, semanticLabel: label),
        title: Text(DateFormat('EEEE, d MMMM', l10n.localeName).format(date)),
        subtitle: Text('$label · ${day.tithi} · ${day.nakshatra}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in day.reasons) Text('• $r'),
          const SizedBox(height: 8),
          if (day.bestTime != null) Text(l10n.muhuratBestTime(day.bestTime!)),
          Text(l10n.muhuratAvoidTimes(day.avoidTimes.join(', '))),
        ],
      ),
    );
  }
}
