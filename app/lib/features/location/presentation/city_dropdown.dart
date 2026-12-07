import 'package:bhakti/features/location/domain/city.dart';
import 'package:material_ui/material_ui.dart';

class CityDropdown extends StatelessWidget {
  const CityDropdown({
    required this.value,
    required this.lang,
    required this.label,
    required this.onChanged,
    super.key,
  });

  final String value;
  final String lang;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: const ValueKey('city-dropdown'),
      isExpanded: true,
      initialValue: cityByKey(value).key,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final c in cities)
          DropdownMenuItem(value: c.key, child: Text(c.name(lang))),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
