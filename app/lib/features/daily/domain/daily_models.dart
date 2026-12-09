import 'package:flutter/foundation.dart' show immutable;

/// The 12 rashis, keyed exactly as in the API contract (docs/api/openapi.yaml).
enum Rashi {
  mesha,
  vrishabha,
  mithuna,
  karka,
  simha,
  kanya,
  tula,
  vrishchika,
  dhanu,
  makara,
  kumbha,
  meena,
}

/// What identifies one cached/downloaded bundle.
@immutable
class BundleQuery {
  const BundleQuery({
    required this.date,
    required this.lang,
    required this.rashi,
    required this.location,
  });

  /// Local calendar date, `YYYY-MM-DD`.
  final String date;
  final String lang;
  final Rashi rashi;
  final String location;

  String get cacheKey => '$date|$lang|${rashi.name}|$location';

  BundleQuery onDate(String newDate) =>
      BundleQuery(date: newDate, lang: lang, rashi: rashi, location: location);

  BundleQuery withRashi(Rashi newRashi) =>
      BundleQuery(date: date, lang: lang, rashi: newRashi, location: location);

  @override
  bool operator ==(Object other) =>
      other is BundleQuery && other.cacheKey == cacheKey;

  @override
  int get hashCode => cacheKey.hashCode;

  Map<String, String> toParams() => {
    'date': date,
    'lang': lang,
    'rashi': rashi.name,
    'location': location,
  };
}

/// One typed card in a bundle. Add a subclass per new feature.
sealed class DailyCard {
  const DailyCard();
}

class PanchangSpecial {
  const PanchangSpecial({required this.name, this.description});

  factory PanchangSpecial.fromJson(Map<String, dynamic> json) =>
      PanchangSpecial(
        name: json['name'] as String,
        description: json['description'] as String?,
      );

  final String name;
  final String? description;
}

class PanchangCard extends DailyCard {
  const PanchangCard({
    required this.tithi,
    required this.paksha,
    required this.nakshatra,
    required this.sunrise,
    required this.sunset,
    required this.specials,
    this.yoga,
    this.karana,
    this.marathiMonth,
    this.rahukaal,
    this.tithiEndsAt,
    this.yamaganda,
    this.gulika,
    this.abhijit,
    this.brahmaMuhurta,
    this.moonRashi,
  });

  factory PanchangCard.fromPayload(Map<String, dynamic> p) => PanchangCard(
    tithi: p['tithi'] as String,
    paksha: p['paksha'] as String,
    nakshatra: p['nakshatra'] as String,
    sunrise: p['sunrise'] as String,
    sunset: p['sunset'] as String,
    yoga: p['yoga'] as String?,
    karana: p['karana'] as String?,
    marathiMonth: p['marathiMonth'] as String?,
    rahukaal: p['rahukaal'] as String?,
    yamaganda: p['yamaganda'] as String?,
    gulika: p['gulika'] as String?,
    abhijit: p['abhijit'] as String?,
    brahmaMuhurta: p['brahmaMuhurta'] as String?,
    moonRashi: p['moonRashi'] as String?,
    specials: [
      for (final s in (p['specials'] as List<dynamic>))
        PanchangSpecial.fromJson(s as Map<String, dynamic>),
    ],
  );

  final String tithi;
  final String paksha;
  final String nakshatra;
  final String sunrise;
  final String sunset;
  final String? yoga;
  final String? karana;
  final String? marathiMonth;
  final String? rahukaal;
  final String? yamaganda;
  final String? gulika;
  final String? abhijit;
  final String? brahmaMuhurta;
  final String? moonRashi;

  /// Local `YYYY-MM-DDTHH:mm` when the sunrise tithi ends.
  final String? tithiEndsAt;
  final List<PanchangSpecial> specials;
}

/// The reviewed Monday-Sunday outlook; same text fields as the daily forecast.
class RashiWeeklyCard extends DailyCard {
  const RashiWeeklyCard({
    required this.weekStart,
    required this.weekEnd,
    required this.headline,
    required this.overall,
    this.career,
    this.money,
    this.health,
    this.relations,
    this.luckyColour,
    this.luckyNumber,
    this.caution,
  });

  factory RashiWeeklyCard.fromPayload(Map<String, dynamic> p) =>
      RashiWeeklyCard(
        weekStart: p['weekStart'] as String,
        weekEnd: p['weekEnd'] as String,
        headline: p['headline'] as String,
        overall: p['overall'] as String,
        career: p['career'] as String?,
        money: p['money'] as String?,
        health: p['health'] as String?,
        relations: p['relations'] as String?,
        luckyColour: p['luckyColour'] as String?,
        luckyNumber: p['luckyNumber'] as int?,
        caution: p['caution'] as String?,
      );

  /// `YYYY-MM-DD` of the Monday and the Sunday.
  final String weekStart;
  final String weekEnd;
  final String headline;
  final String overall;
  final String? career;
  final String? money;
  final String? health;
  final String? relations;
  final String? luckyColour;
  final int? luckyNumber;
  final String? caution;
}

class RashiPredictionCard extends DailyCard {
  const RashiPredictionCard({
    required this.headline,
    required this.overall,
    this.career,
    this.money,
    this.health,
    this.relations,
    this.luckyColour,
    this.luckyNumber,
    this.caution,
  });

  factory RashiPredictionCard.fromPayload(Map<String, dynamic> p) =>
      RashiPredictionCard(
        headline: p['headline'] as String,
        overall: p['overall'] as String,
        career: p['career'] as String?,
        money: p['money'] as String?,
        health: p['health'] as String?,
        relations: p['relations'] as String?,
        luckyColour: p['luckyColour'] as String?,
        luckyNumber: p['luckyNumber'] as int?,
        caution: p['caution'] as String?,
      );

  final String headline;
  final String overall;
  final String? career;
  final String? money;
  final String? health;
  final String? relations;
  final String? luckyColour;
  final int? luckyNumber;
  final String? caution;
}

/// The reviewed outlook for a calendar month; same text fields as the weekly one.
class RashiMonthlyCard extends DailyCard {
  const RashiMonthlyCard({
    required this.month,
    required this.headline,
    required this.overall,
    this.career,
    this.money,
    this.health,
    this.relations,
    this.luckyColour,
    this.luckyNumber,
    this.caution,
  });

  factory RashiMonthlyCard.fromPayload(Map<String, dynamic> p) =>
      RashiMonthlyCard(
        month: p['month'] as String,
        headline: p['headline'] as String,
        overall: p['overall'] as String,
        career: p['career'] as String?,
        money: p['money'] as String?,
        health: p['health'] as String?,
        relations: p['relations'] as String?,
        luckyColour: p['luckyColour'] as String?,
        luckyNumber: p['luckyNumber'] as int?,
        caution: p['caution'] as String?,
      );

  /// `YYYY-MM`.
  final String month;
  final String headline;
  final String overall;
  final String? career;
  final String? money;
  final String? health;
  final String? relations;
  final String? luckyColour;
  final int? luckyNumber;
  final String? caution;
}

class DinviseshItem {
  const DinviseshItem({
    required this.kind,
    required this.text,
    this.year,
    this.source,
  });

  factory DinviseshItem.fromJson(Map<String, dynamic> json) => DinviseshItem(
    kind: json['kind'] as String,
    text: json['text'] as String,
    year: json['year'] as int?,
    source: json['source'] as String?,
  );

  final String kind;
  final String text;
  final int? year;

  /// Attribution name for third-party text (e.g. Wikipedia), if any.
  final String? source;
}

class DinviseshCard extends DailyCard {
  const DinviseshCard({required this.items});

  factory DinviseshCard.fromPayload(Map<String, dynamic> p) => DinviseshCard(
    items: [
      for (final i in (p['items'] as List<dynamic>))
        DinviseshItem.fromJson(i as Map<String, dynamic>),
    ],
  );

  final List<DinviseshItem> items;
}

/// The deity of the weekday with a short traditional mantra and its meaning.
class DevotionCard extends DailyCard {
  const DevotionCard({
    required this.deity,
    required this.mantra,
    required this.meaning,
  });

  factory DevotionCard.fromPayload(Map<String, dynamic> p) => DevotionCard(
    deity: p['deity'] as String,
    mantra: p['mantra'] as String,
    meaning: p['meaning'] as String,
  );

  final String deity;

  /// Devanagari, lines separated by a newline.
  final String mantra;
  final String meaning;
}

class DailyBundle {
  const DailyBundle({
    required this.date,
    required this.lang,
    required this.rashi,
    required this.location,
    required this.cards,
    this.audioUrl,
    this.savedAt,
  });

  /// Parses a bundle. Cards with an unknown `type`, or a `version` newer than
  /// this client understands, are skipped so older apps keep working when the
  /// backend adds features.
  factory DailyBundle.fromJson(Map<String, dynamic> json, {DateTime? savedAt}) {
    final cards = <DailyCard>[];
    for (final raw in json['cards'] as List<dynamic>) {
      final c = raw as Map<String, dynamic>;
      final version = c['version'] as int;
      final payload = c['payload'] as Map<String, dynamic>;
      final card = switch (c['type']) {
        'panchang' when version == 1 => PanchangCard.fromPayload(payload),
        'rashi_prediction' when version == 1 => RashiPredictionCard.fromPayload(
          payload,
        ),
        'rashi_weekly' when version == 1 => RashiWeeklyCard.fromPayload(
          payload,
        ),
        'dinvishesh' when version == 1 => DinviseshCard.fromPayload(payload),
        'rashi_monthly' when version == 1 => RashiMonthlyCard.fromPayload(
          payload,
        ),
        'devotion' when version == 1 => DevotionCard.fromPayload(payload),
        _ => null,
      };
      if (card != null) cards.add(card);
    }
    return DailyBundle(
      date: json['date'] as String,
      lang: json['lang'] as String,
      rashi: Rashi.values.byName(json['rashi'] as String),
      location: json['location'] as String,
      cards: cards,
      audioUrl:
          (json['voice'] as Map<String, dynamic>?)?['audioUrl'] as String?,
      savedAt: savedAt,
    );
  }

  final String date;
  final String lang;
  final Rashi rashi;
  final String location;
  final List<DailyCard> cards;

  /// Server-rendered spoken summary, when the server provides one.
  final String? audioUrl;

  /// Set only when the server could not be reached and an older saved copy is
  /// shown instead: when that copy was downloaded.
  final DateTime? savedAt;

  T? card<T extends DailyCard>() {
    for (final c in cards) {
      if (c is T) return c;
    }
    return null;
  }
}
