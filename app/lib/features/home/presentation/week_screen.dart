import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:bhakti/features/home/presentation/offline_notice.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The weekly outlook for the profile's rashi, with buttons for the
/// previous and next week.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({this.date, super.key});

  /// `YYYY-MM-DD` of any day in the week to open on; defaults to today.
  final String? date;

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  late DateTime _day =
      DateTime.tryParse(widget.date ?? '') ?? ref.read(clockProvider)();

  void _shift(int days) =>
      setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(bundleQueryProvider).onDate(formatDate(_day));
    final bundle = ref.watch(dayBundleProvider(query));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weekScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('prev-week'),
                tooltip: l10n.prevWeek,
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(-7),
              ),
              const Spacer(),
              IconButton(
                key: const ValueKey('next-week'),
                tooltip: l10n.nextWeek,
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shift(7),
              ),
            ],
          ),
          bundle.when(
            data: (b) {
              final weekly = b.card<RashiWeeklyCard>();
              if (weekly == null) {
                return Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Text(
                    l10n.noWeeklyYet,
                    key: const ValueKey('no-weekly'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (b.savedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OfflineNotice(savedAt: b.savedAt!),
                    ),
                  DailyCardView(card: weekly, date: b.date, rashi: b.rashi),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                children: [
                  Text(l10n.loadError, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => ref.invalidate(dayBundleProvider(query)),
                    child: Text(l10n.retry),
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
