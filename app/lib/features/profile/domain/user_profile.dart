import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/location/domain/city.dart';

class UserProfile {
  const UserProfile({
    required this.lang,
    required this.rashi,
    this.name,
    this.birthDate,
    this.birthMinutes,
    this.notifyMinutes = defaultNotifyMinutes,
    this.voiceEnabled = true,
    this.location = defaultCityKey,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    lang: json['lang'] as String,
    rashi: Rashi.values.byName(json['rashi'] as String),
    name: json['name'] as String?,
    birthDate: json['birthDate'] as String?,
    birthMinutes: json['birthMinutes'] as int?,
    notifyMinutes: json['notifyMinutes'] as int? ?? defaultNotifyMinutes,
    voiceEnabled: json['voiceEnabled'] as bool? ?? true,
    location: json['location'] as String? ?? defaultCityKey,
  );

  /// 07:00.
  static const int defaultNotifyMinutes = 7 * 60;

  /// `mr` or `en`.
  final String lang;
  final Rashi rashi;
  final String? name;

  /// `YYYY-MM-DD`, optional.
  final String? birthDate;

  /// Minutes after midnight (local), optional.
  final int? birthMinutes;

  /// Minutes after midnight when the morning update should arrive.
  final int notifyMinutes;
  final bool voiceEnabled;

  /// City key used for Panchang.
  final String location;

  UserProfile copyWith({
    String? lang,
    Rashi? rashi,
    String? name,
    int? notifyMinutes,
    bool? voiceEnabled,
    String? location,
  }) => UserProfile(
    lang: lang ?? this.lang,
    rashi: rashi ?? this.rashi,
    name: name ?? this.name,
    birthDate: birthDate,
    birthMinutes: birthMinutes,
    notifyMinutes: notifyMinutes ?? this.notifyMinutes,
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    location: location ?? this.location,
  );

  Map<String, dynamic> toJson() => {
    'lang': lang,
    'rashi': rashi.name,
    'name': name,
    'birthDate': birthDate,
    'birthMinutes': birthMinutes,
    'notifyMinutes': notifyMinutes,
    'voiceEnabled': voiceEnabled,
    'location': location,
  };
}
