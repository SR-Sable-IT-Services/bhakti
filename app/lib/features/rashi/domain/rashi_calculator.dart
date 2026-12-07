import 'dart:math' as math;

import 'package:bhakti/features/daily/domain/daily_models.dart';

/// Result of estimating a rashi (Vedic moon sign) from birth details.
class RashiGuess {
  const RashiGuess({
    required this.primary,
    this.alternate,
    this.borderline = false,
  });

  final Rashi primary;

  /// Set when the birth time is unknown and the moon changed sign that day.
  final Rashi? alternate;

  /// True when the moon was within half a degree of a sign boundary, where the
  /// approximation below can land on the wrong side.
  final bool borderline;
}

/// Approximate sidereal moon sign (Lahiri ayanamsa).
///
/// Uses the main periodic terms of Meeus, *Astronomical Algorithms* ch. 47
/// (accurate to roughly 0.05-0.1 degrees). That is good enough to pick a
/// rashi except very close to a boundary, which is reported as `borderline`.
/// It is a convenience for onboarding; users can always choose manually.
class RashiCalculator {
  const RashiCalculator._();

  /// India Standard Time, in minutes.
  static const istOffsetMinutes = 330;

  static RashiGuess forBirth({
    required DateTime date,
    int? minutesOfDay,
    int utcOffsetMinutes = istOffsetMinutes,
  }) {
    DateTime utc(int minutes) => DateTime.utc(
      date.year,
      date.month,
      date.day,
      0,
      minutes,
    ).subtract(Duration(minutes: utcOffsetMinutes));

    if (minutesOfDay != null) {
      final lon = siderealMoonLongitude(utc(minutesOfDay));
      return RashiGuess(
        primary: rashiOf(lon),
        borderline: _distanceToBoundary(lon) < 0.5,
      );
    }
    final start = siderealMoonLongitude(utc(0));
    final end = siderealMoonLongitude(utc(24 * 60 - 1));
    final a = rashiOf(start);
    final b = rashiOf(end);
    return a == b
        ? RashiGuess(
            primary: a,
            borderline:
                _distanceToBoundary(start) < 0.5 ||
                _distanceToBoundary(end) < 0.5,
          )
        : RashiGuess(primary: a, alternate: b);
  }

  static Rashi rashiOf(double siderealLongitude) =>
      Rashi.values[(siderealLongitude / 30).floor() % 12];

  static double siderealMoonLongitude(DateTime utc) {
    final t = _centuries(utc);
    return _norm(moonTropicalLongitude(utc) - lahiriAyanamsa(t));
  }

  static double lahiriAyanamsa(double t) => 23.853 + 1.396 * t;

  static double _centuries(DateTime utc) {
    final jd = utc.millisecondsSinceEpoch / 86400000 + 2440587.5;
    return (jd - 2451545) / 36525;
  }

  static double _distanceToBoundary(double lon) {
    final r = lon % 30;
    return math.min(r, 30 - r);
  }

  static double _norm(double deg) => ((deg % 360) + 360) % 360;
  static double _rad(double deg) => deg * math.pi / 180;

  /// Geocentric mean-equinox ecliptic longitude of the Moon, in degrees.
  static double moonTropicalLongitude(DateTime utc) {
    final t = _centuries(utc);
    final t2 = t * t;
    final lp =
        218.3164477 + 481267.88123421 * t - 0.0015786 * t2; // mean longitude
    final d = _norm(297.8501921 + 445267.1114034 * t - 0.0018819 * t2);
    final m = _norm(357.5291092 + 35999.0502909 * t - 0.0001536 * t2);
    final mp = _norm(134.9633964 + 477198.8675055 * t + 0.0087414 * t2);
    final f = _norm(93.272095 + 483202.0175233 * t - 0.0036539 * t2);
    final e = 1 - 0.002516 * t - 0.0000074 * t2;

    var sum = 0.0;
    for (final term in _terms) {
      final arg = term.d * d + term.m * m + term.mp * mp + term.f * f;
      final ef = switch (term.m.abs()) {
        1 => e,
        2 => e * e,
        _ => 1.0,
      };
      sum += term.coef * ef * math.sin(_rad(arg));
    }
    final a1 = 119.75 + 131.849 * t;
    final a2 = 53.09 + 479264.29 * t;
    sum +=
        3958 * math.sin(_rad(a1)) +
        1962 * math.sin(_rad(lp - f)) +
        318 * math.sin(_rad(a2));
    return _norm(lp + sum / 1e6);
  }
}

class _Term {
  const _Term(this.d, this.m, this.mp, this.f, this.coef);
  final int d;
  final int m;
  final int mp;
  final int f;
  final double coef;
}

// Meeus table 47.A, longitude terms (coefficients in 1e-6 degrees).
const _terms = <_Term>[
  _Term(0, 0, 1, 0, 6288774),
  _Term(2, 0, -1, 0, 1274027),
  _Term(2, 0, 0, 0, 658314),
  _Term(0, 0, 2, 0, 213618),
  _Term(0, 1, 0, 0, -185116),
  _Term(0, 0, 0, 2, -114332),
  _Term(2, 0, -2, 0, 58793),
  _Term(2, -1, -1, 0, 57066),
  _Term(2, 0, 1, 0, 53322),
  _Term(2, -1, 0, 0, 45758),
  _Term(0, 1, -1, 0, -40923),
  _Term(1, 0, 0, 0, -34720),
  _Term(0, 1, 1, 0, -30383),
  _Term(2, 0, 0, -2, 15327),
  _Term(0, 0, 1, 2, -12528),
  _Term(0, 0, 1, -2, 10980),
  _Term(4, 0, -1, 0, 10675),
  _Term(0, 0, 3, 0, 10034),
  _Term(4, 0, -2, 0, 8548),
  _Term(2, 1, -1, 0, -7888),
  _Term(2, 1, 0, 0, -6766),
  _Term(1, 0, -1, 0, -5163),
  _Term(1, 1, 0, 0, 4987),
  _Term(2, -1, 1, 0, 4036),
  _Term(2, 0, 2, 0, 3994),
  _Term(4, 0, 0, 0, 3861),
  _Term(2, 0, -3, 0, 3665),
  _Term(0, 1, -2, 0, -2689),
  _Term(2, 0, -1, 2, -2602),
  _Term(2, -1, -2, 0, 2390),
  _Term(1, 0, 1, 0, -2348),
  _Term(2, -2, 0, 0, 2236),
  _Term(0, 1, 2, 0, -2120),
  _Term(0, 2, 0, 0, -2069),
  _Term(2, -2, -1, 0, 2048),
  _Term(2, 0, 1, -2, -1773),
  _Term(2, 0, 0, 2, -1595),
  _Term(4, -1, -1, 0, 1215),
  _Term(0, 0, 2, 2, -1110),
  _Term(3, 0, -1, 0, -892),
  _Term(2, 1, 1, 0, -810),
  _Term(4, -1, -2, 0, 759),
  _Term(0, 2, -1, 0, -713),
  _Term(2, 2, -1, 0, -700),
  _Term(2, 1, -2, 0, 691),
  _Term(2, -1, 0, -2, 596),
  _Term(4, 0, 1, 0, 549),
  _Term(0, 0, 4, 0, 537),
  _Term(4, -1, 0, 0, 520),
  _Term(1, 0, -2, 0, -487),
];
