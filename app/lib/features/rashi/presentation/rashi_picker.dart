import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/rashi/presentation/rashi_names.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Single-choice list of the 12 rashis.
class RashiPicker extends StatelessWidget {
  const RashiPicker({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Rashi? selected;
  final ValueChanged<Rashi> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in Rashi.values)
          ChoiceChip(
            key: ValueKey('rashi-${r.name}'),
            label: Text(l10n.rashiName(r)),
            selected: r == selected,
            onSelected: (_) => onChanged(r),
          ),
      ],
    );
  }
}
