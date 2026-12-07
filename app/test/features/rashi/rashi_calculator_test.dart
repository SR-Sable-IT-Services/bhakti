import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/rashi/domain/rashi_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('moon longitude matches Meeus example 47.a (1992-04-12 0h)', () {
    // Meeus gives 133.162655 deg (dynamical time; UT differs by ~1 minute).
    final lon = RashiCalculator.moonTropicalLongitude(
      DateTime.utc(1992, 4, 12),
    );
    expect(lon, closeTo(133.1627, 0.05));
  });

  test('sidereal sign for a known time (Karka in April 1992)', () {
    // Tropical ~133.2 deg minus ~23.7 deg ayanamsa = ~109.5 deg => Karka.
    final guess = RashiCalculator.forBirth(
      date: DateTime(1992, 4, 12),
      minutesOfDay: 12 * 60, // 12:00 IST
    );
    expect(guess.primary, Rashi.karka);
    expect(guess.alternate, isNull);
  });

  test('unknown time on a sign-change day offers both signs', () {
    // Moon moves ~13 deg/day, so scanning a month must find change days.
    var changeDays = 0;
    var steadyDays = 0;
    for (var day = 1; day <= 28; day++) {
      final g = RashiCalculator.forBirth(date: DateTime(1992, 4, day));
      if (g.alternate != null) {
        changeDays++;
        expect(g.alternate, isNot(g.primary));
      } else {
        steadyDays++;
      }
    }
    expect(changeDays, inInclusiveRange(8, 18)); // ~one change per 2.3 days
    expect(steadyDays, greaterThan(0));
  });

  test('rashiOf maps degree ranges', () {
    expect(RashiCalculator.rashiOf(0), Rashi.mesha);
    expect(RashiCalculator.rashiOf(29.9), Rashi.mesha);
    expect(RashiCalculator.rashiOf(30), Rashi.vrishabha);
    expect(RashiCalculator.rashiOf(359.9), Rashi.meena);
  });
}
