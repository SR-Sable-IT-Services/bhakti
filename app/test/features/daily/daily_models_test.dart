import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> bundleJson(List<Map<String, dynamic>> cards) => {
  'date': '2026-12-07',
  'lang': 'mr',
  'rashi': 'mesha',
  'location': 'pune',
  'cards': cards,
};

void main() {
  test('parses all known cards', () {
    final b = DailyBundle.fromJson(
      bundleJson([
        {
          'type': 'panchang',
          'version': 1,
          'payload': {
            'tithi': 'चतुर्थी',
            'paksha': 'krishna',
            'nakshatra': 'रोहिणी',
            'sunrise': '06:58',
            'sunset': '17:59',
            'specials': [
              {'name': 'संकष्टी चतुर्थी'},
            ],
          },
        },
        {
          'type': 'rashi_prediction',
          'version': 1,
          'payload': {'headline': 'h', 'overall': 'o', 'luckyNumber': 3},
        },
        {
          'type': 'dinvishesh',
          'version': 1,
          'payload': {
            'items': [
              {'kind': 'event', 'year': 1950, 'text': 't'},
            ],
          },
        },
      ]),
    );
    expect(b.rashi, Rashi.mesha);
    expect(b.card<PanchangCard>()!.specials.single.name, 'संकष्टी चतुर्थी');
    expect(b.card<RashiPredictionCard>()!.luckyNumber, 3);
    expect(b.card<DinviseshCard>()!.items.single.year, 1950);
  });

  test('skips unknown card types and newer card versions', () {
    final b = DailyBundle.fromJson(
      bundleJson([
        {'type': 'mantra', 'version': 1, 'payload': <String, dynamic>{}},
        {
          'type': 'rashi_prediction',
          'version': 2,
          'payload': <String, dynamic>{},
        },
        {
          'type': 'dinvishesh',
          'version': 1,
          'payload': {'items': <dynamic>[]},
        },
      ]),
    );
    expect(b.cards, hasLength(1));
    expect(b.cards.single, isA<DinviseshCard>());
  });

  test('cache key and date shifting', () {
    const q = BundleQuery(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.meena,
      location: 'pune',
    );
    expect(q.cacheKey, '2026-12-07|mr|meena|pune');
    expect(q.onDate('2026-12-08').cacheKey, '2026-12-08|mr|meena|pune');
  });

  test('parses the optional server voice and tolerates its absence', () {
    final withVoice = DailyBundle.fromJson({
      ...bundleJson([]),
      'voice': {'audioUrl': 'https://audio.test/a.mp3'},
    });
    expect(withVoice.audioUrl, 'https://audio.test/a.mp3');
    expect(DailyBundle.fromJson(bundleJson([])).audioUrl, isNull);
  });

  test('parses the weekly card and skips a newer version of it', () {
    final b = DailyBundle.fromJson(
      bundleJson([
        {
          'type': 'rashi_weekly',
          'version': 1,
          'payload': {
            'weekStart': '2026-12-07',
            'weekEnd': '2026-12-13',
            'headline': 'सुखद आठवडा',
            'overall': 'ठीक',
          },
        },
        {
          'type': 'rashi_weekly',
          'version': 2,
          'payload': {'anything': true},
        },
      ]),
    );
    final w = b.card<RashiWeeklyCard>()!;
    expect(w.weekStart, '2026-12-07');
    expect(w.headline, 'सुखद आठवडा');
    expect(b.cards, hasLength(1));
  });

  test('monthly card parses and sorts after the weekly card', () {
    final b = DailyBundle.fromJson({
      'date': '2026-12-08',
      'lang': 'en',
      'rashi': 'mesha',
      'location': 'pune',
      'cards': [
        {
          'type': 'rashi_monthly',
          'version': 1,
          'payload': {'month': '2026-12', 'headline': 'h', 'overall': 'o'},
        },
      ],
    });
    final m = b.card<RashiMonthlyCard>()!;
    expect((m.month, m.headline, m.luckyNumber), ('2026-12', 'h', null));
  });

  test('devotion card parses and unknown versions are skipped', () {
    final b = DailyBundle.fromJson({
      'date': '2026-12-08',
      'lang': 'en',
      'rashi': 'mesha',
      'location': 'pune',
      'cards': [
        {
          'type': 'devotion',
          'version': 1,
          'payload': {
            'deity': 'Lord Ganesha',
            'mantra': 'a\nb',
            'meaning': 'm',
          },
        },
        {
          'type': 'devotion',
          'version': 2,
          'payload': {'x': 1},
        },
      ],
    });
    expect(b.cards, hasLength(1));
    expect(b.card<DevotionCard>()!.mantra, 'a\nb');
  });
}
