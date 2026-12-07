import 'package:material_ui/material_ui.dart';

/// Single-choice selector that wraps onto more lines at large text sizes
/// (a SegmentedButton overflows there).
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Value and its visible label, in display order.
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (value, label) in options)
        ChoiceChip(
          label: Text(label),
          selected: value == selected,
          onSelected: (_) => onChanged(value),
        ),
    ],
  );
}
