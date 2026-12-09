/// The four things the muhurat finder can rate days for (API `activity`).
enum MuhuratActivity { venture, vehicle, home, education }

enum MuhuratRating {
  good,
  fair,
  avoid;

  static MuhuratRating fromName(String name) => MuhuratRating.values.firstWhere(
    (r) => r.name == name,
    orElse: () => MuhuratRating.fair,
  );
}

class MuhuratDay {
  const MuhuratDay({
    required this.date,
    required this.rating,
    required this.tithi,
    required this.nakshatra,
    required this.reasons,
    required this.avoidTimes,
    this.bestTime,
  });

  factory MuhuratDay.fromJson(Map<String, dynamic> j) => MuhuratDay(
    date: j['date'] as String,
    rating: MuhuratRating.fromName(j['rating'] as String),
    tithi: j['tithi'] as String,
    nakshatra: j['nakshatra'] as String,
    reasons: [for (final r in j['reasons'] as List<dynamic>) r as String],
    avoidTimes: [for (final r in j['avoidTimes'] as List<dynamic>) r as String],
    bestTime: j['bestTime'] as String?,
  );

  /// `YYYY-MM-DD`.
  final String date;
  final MuhuratRating rating;
  final String tithi;
  final String nakshatra;
  final List<String> reasons;

  /// `HH:mm-HH:mm`: Rahu Kaal, Yamaganda, Gulika.
  final List<String> avoidTimes;

  /// A clear `HH:mm-HH:mm` window, or null when none.
  final String? bestTime;
}

class MuhuratResult {
  const MuhuratResult({
    required this.activityName,
    required this.disclaimer,
    required this.days,
  });

  factory MuhuratResult.fromJson(Map<String, dynamic> j) => MuhuratResult(
    activityName: j['activityName'] as String,
    disclaimer: j['disclaimer'] as String,
    days: [
      for (final d in j['days'] as List<dynamic>)
        MuhuratDay.fromJson(d as Map<String, dynamic>),
    ],
  );

  final String activityName;
  final String disclaimer;
  final List<MuhuratDay> days;
}
