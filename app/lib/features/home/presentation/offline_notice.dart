import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "You are offline. Showing information saved on ...": shown when a saved
/// copy stands in for data the server could not deliver.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({required this.savedAt, super.key});

  final DateTime savedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Text(
      l10n.offlineSavedData(
        DateFormat.MMMd(l10n.localeName).add_jm().format(savedAt),
      ),
      key: const ValueKey('offline-saved'),
    );
  }
}
