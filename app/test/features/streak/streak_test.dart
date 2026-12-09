import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/streak/streak.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('streak counts consecutive days ending today or yesterday', () {
    expect(streakLength([], '2026-12-10'), 0);
    expect(streakLength(['2026-12-10'], '2026-12-10'), 1);
    expect(
      streakLength(['2026-12-08', '2026-12-09', '2026-12-10'], '2026-12-10'),
      3,
    );
    // Not opened yet today: yesterday's run still counts.
    expect(streakLength(['2026-12-08', '2026-12-09'], '2026-12-10'), 2);
    // A gap ends it.
    expect(streakLength(['2026-12-07', '2026-12-09'], '2026-12-10'), 1);
    expect(streakLength(['2026-12-07'], '2026-12-10'), 0);
    // Across a month and a year boundary.
    expect(streakLength(['2026-12-31', '2027-01-01'], '2027-01-01'), 2);
    expect(streakLength(['2026-02-28', '2026-03-01'], '2026-03-01'), 2);
  });

  test('markToday saves once, updates the streak, survives restart', () async {
    SharedPreferences.setMockInitialValues({
      openedDaysKey: ['2026-12-08', '2026-12-09'],
    });
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer make() => ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 8)),
      ],
    );
    final c = make();
    expect(c.read(streakProvider), 2);
    await c.read(streakProvider.notifier).markToday();
    await c.read(streakProvider.notifier).markToday();
    expect(c.read(streakProvider), 3);
    expect(prefs.getStringList(openedDaysKey), hasLength(3));
    expect(make().read(streakProvider), 3);
  });
}
