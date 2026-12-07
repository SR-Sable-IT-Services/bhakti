import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

DailyBundle bundle(String date, {List<PanchangSpecial> specials = const []}) =>
    DailyBundle(
      date: date,
      lang: 'mr',
      rashi: Rashi.mesha,
      location: 'pune',
      cards: [
        PanchangCard(
          tithi: 'चतुर्थी',
          paksha: 'shukla',
          nakshatra: 'रोहिणी',
          sunrise: '06:50',
          sunset: '18:02',
          specials: specials,
        ),
        const RashiPredictionCard(headline: 'शुभ दिवस', overall: 'सर्व ठीक'),
        const DinviseshCard(
          items: [DinviseshItem(kind: 'event', text: 'काहीतरी घडले')],
        ),
      ],
    );

void main() {
  final mr = lookupAppLocalizations(const Locale('mr'));
  const profile = UserProfile(lang: 'mr', rashi: Rashi.mesha, name: 'आशा');

  test('plans only mornings still in the future, at the chosen time', () {
    final plan = planMorningNotifications(
      bundles: [bundle('2026-12-07'), bundle('2026-12-08')],
      profile: profile.copyWith(notifyMinutes: 6 * 60 + 30),
      now: DateTime(2026, 12, 7, 7),
      l10n: mr,
    );
    expect(plan, hasLength(1));
    expect(plan.single.id, 20261208);
    expect(plan.single.at, DateTime(2026, 12, 8, 6, 30));
    expect(plan.single.payload, '/today?date=2026-12-08&autoplay=1');
    expect(plan.single.body, 'शुभ दिवस');
  });

  test('voice off: tap opens the day without autoplay', () {
    final plan = planMorningNotifications(
      bundles: [bundle('2026-12-08')],
      profile: profile.copyWith(voiceEnabled: false),
      now: DateTime(2026, 12, 7),
      l10n: mr,
    );
    expect(plan.single.payload, endsWith('autoplay=0'));
  });

  test('a festival leads the title', () {
    final b = bundle(
      '2026-12-08',
      specials: const [PanchangSpecial(name: 'संकष्टी')],
    );
    expect(notificationText(mr, b).title, startsWith('संकष्टी'));
  });

  test('voice script covers greeting, tithi, forecast and Dinvishesh', () {
    final s = voiceScript(mr, bundle('2026-12-08'), name: 'आशा');
    expect(s, contains('शुभ प्रभात, आशा.'));
    expect(s, contains('चतुर्थी'));
    expect(s, contains('रोहिणी'));
    expect(s, contains('सर्व ठीक'));
    expect(s, contains('काहीतरी घडले'));
  });

  test('voice script without a name uses the plain greeting', () {
    expect(voiceScript(mr, bundle('2026-12-08')), startsWith('शुभ प्रभात.'));
  });
}
