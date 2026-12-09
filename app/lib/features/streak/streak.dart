import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Days (local `YYYY-MM-DD`) the day screen for today was shown, kept on the
/// phone only. The streak is the run of consecutive days ending today (or
/// yesterday, so it is not lost before the user opens the app today).
const openedDaysKey = 'openedDays';
const _keepDays = 400;

DateTime _parse(String d) => DateTime(
  int.parse(d.substring(0, 4)),
  int.parse(d.substring(5, 7)),
  int.parse(d.substring(8)),
);

String _fmt(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Length of the run of consecutive days in [days] that ends on [today] or the
/// day before; 0 when the last visit was earlier.
int streakLength(Iterable<String> days, String today) {
  final set = days.toSet();
  var d = _parse(today);
  if (!set.contains(_fmt(d))) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (set.contains(_fmt(d))) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

class StreakNotifier extends Notifier<int> {
  List<String> _days() =>
      ref.read(sharedPreferencesProvider).getStringList(openedDaysKey) ??
      const [];

  @override
  int build() => streakLength(_days(), _today());

  String _today() => _fmt(ref.read(clockProvider)());

  /// Records that today's day screen was shown. Safe to call repeatedly.
  Future<void> markToday() async {
    final today = _today();
    final days = _days();
    if (!days.contains(today)) {
      final next = [...days, today]..sort();
      await ref
          .read(sharedPreferencesProvider)
          .setStringList(
            openedDaysKey,
            next.length > _keepDays
                ? next.sublist(next.length - _keepDays)
                : next,
          );
    }
    state = streakLength(_days(), today);
  }
}

final streakProvider = NotifierProvider<StreakNotifier, int>(
  StreakNotifier.new,
);
