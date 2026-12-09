import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/location/domain/city.dart';

/// Someone else whose forecast this person looks up (kept on this phone only).
class FamilyMember {
  const FamilyMember({required this.name, required this.rashi});

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
    name: json['name'] as String,
    rashi: Rashi.values.byName(json['rashi'] as String),
  );

  /// How many people can be added.
  static const maxCount = 6;

  final String name;
  final Rashi rashi;

  Map<String, dynamic> toJson() => {'name': name, 'rashi': rashi.name};
}

class UserProfile {
  const UserProfile({
    required this.lang,
    required this.rashi,
    this.name,
    this.birthDate,
    this.birthMinutes,
    this.notifyMinutes = defaultNotifyMinutes,
    this.voiceEnabled = true,
    this.speakMode = SpeakMode.tap,
    this.location = defaultCityKey,
    this.festivalReminders = false,
    this.vratReminders = false,
    this.family = const [],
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
    speakMode: SpeakMode.fromName(json['speakMode'] as String?),
    location: json['location'] as String? ?? defaultCityKey,
    festivalReminders: json['festivalReminders'] as bool? ?? false,
    vratReminders: json['vratReminders'] as bool? ?? false,
    family: [
      for (final m in (json['family'] as List<dynamic>? ?? const []))
        FamilyMember.fromJson(m as Map<String, dynamic>),
    ],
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

  /// How the spoken update starts (see [SpeakMode]).
  final SpeakMode speakMode;

  /// City key used for Panchang.
  final String location;

  /// Evening-before reminder for major festivals (off by default).
  final bool festivalReminders;

  /// Evening-before reminder for recurring vrats (Ekadashi, Sankashti, ...).
  final bool vratReminders;

  /// People whose forecast can be shown from the day screen.
  final List<FamilyMember> family;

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
    SpeakMode? speakMode,
    String? location,
    bool? festivalReminders,
    bool? vratReminders,
    List<FamilyMember>? family,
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
    speakMode: speakMode ?? this.speakMode,
    location: location ?? this.location,
    festivalReminders: festivalReminders ?? this.festivalReminders,
    vratReminders: vratReminders ?? this.vratReminders,
    family: family ?? this.family,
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
    'speakMode': speakMode.name,
    'location': location,
    'festivalReminders': festivalReminders,
    'vratReminders': vratReminders,
    'family': [for (final m in family) m.toJson()],
    'textSize': textSize.name,
    'appearance': appearance.name,
  };
}

/// How the morning voice starts.
enum SpeakMode {
  /// A notification at the chosen time; the voice plays when it is tapped.
  tap,

  /// The phone speaks by itself at the chosen time.
  atTime,

  /// From the chosen time, the phone speaks the first time it is unlocked
  /// (at once if it is already in use).
  onUnlock;

  static SpeakMode fromName(String? name) => SpeakMode.values.firstWhere(
    (m) => m.name == name,
    orElse: () => SpeakMode.tap,
  );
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
