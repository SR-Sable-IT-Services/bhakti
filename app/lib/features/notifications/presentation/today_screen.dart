import 'package:bhakti/features/home/presentation/day_view.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opened from the morning notification or a day in the calendar: that day's
/// details, with the spoken summary played first when [autoplay] is set.
class TodayScreen extends StatelessWidget {
  const TodayScreen({required this.date, this.autoplay = false, super.key});

  final String date;
  final bool autoplay;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).homeTitle)),
    body: DayView(date: date, autoplay: autoplay),
  );
}
