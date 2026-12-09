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
    this.festivalReminders = false,
    this.vratReminders = false,
    this.textSize = TextSize.normal,
    this.appearance = Appearance.system,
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
    festivalReminders: json['festivalReminders'] as bool? ?? false,
    vratReminders: json['vratReminders'] as bool? ?? false,
    textSize: TextSize.fromName(json['textSize'] as String?),
    appearance: Appearance.fromName(json['appearance'] as String?),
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

  /// Evening-before reminder for major festivals (off by default).
  final bool festivalReminders;

  /// Evening-before reminder for recurring vrats (Ekadashi, Sankashti, ...).
  final bool vratReminders;

  /// Extra text enlargement on top of the phone's own font setting.
  final TextSize textSize;

  /// Light, dark, or follow the phone.
  final Appearance appearance;

  UserProfile copyWith({
    String? lang,
    Rashi? rashi,
    String? name,
    int? notifyMinutes,
    bool? voiceEnabled,
    String? location,
    bool? festivalReminders,
    bool? vratReminders,
    TextSize? textSize,
    Appearance? appearance,
  }) => UserProfile(
    lang: lang ?? this.lang,
    rashi: rashi ?? this.rashi,
    name: name ?? this.name,
    birthDate: birthDate,
    birthMinutes: birthMinutes,
    notifyMinutes: notifyMinutes ?? this.notifyMinutes,
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    location: location ?? this.location,
    festivalReminders: festivalReminders ?? this.festivalReminders,
    vratReminders: vratReminders ?? this.vratReminders,
    textSize: textSize ?? this.textSize,
    appearance: appearance ?? this.appearance,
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
    'festivalReminders': festivalReminders,
    'vratReminders': vratReminders,
    'textSize': textSize.name,
    'appearance': appearance.name,
  };
}

enum Appearance {
  system,
  light,
  dark;

  static Appearance fromName(String? name) => Appearance.values.firstWhere(
    (a) => a.name == name,
    orElse: () => Appearance.system,
  );
}

enum TextSize {
  normal(1),
  large(1.2),
  extraLarge(1.4);

  TextSize(this.factor);

  /// Multiplier applied on top of the system text scale.
  final double factor;

  static TextSize fromName(String? name) => TextSize.values.firstWhere(
    (t) => t.name == name,
    orElse: () => TextSize.normal,
  );
}
