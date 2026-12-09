import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/morning_service.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti_speaker/bhakti_speaker.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

class _Api extends DailyApi {
  _Api({this.offline = false}) : super(Dio());

  final bool offline;

  Map<String, dynamic> _make(String date) => {
    'date': date,
    'lang': 'mr',
    'rashi': 'mesha',
    'location': 'pune',
    'cards': [
      {
        'type': 'rashi_prediction',
        'version': 1,
        'payload': {'headline': 'h $date', 'overall': 'o'},
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> fetchBundle(BundleQuery q) async {
    if (offline) throw DioException(requestOptions: RequestOptions());
    return _make(q.date);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchBundles(
    BundleQuery from, {
    int days = 7,
  }) async {
    if (offline) throw DioException(requestOptions: RequestOptions());
    return [
      for (var i = 0; i < days; i++)
        _make('2026-12-${(7 + i).toString().padLeft(2, '0')}'),
    ];
  }
}

class _Speaker implements MorningSpeaker {
  List<SpeakEntry>? scheduled;
  bool cancelled = false;

  @override
  Future<void> schedule(List<SpeakEntry> entries) async => scheduled = entries;

  @override
  Future<void> cancelAll() async => cancelled = true;
}

Future<MorningService> make(
  FakeScheduler s, {
  bool offline = false,
  MorningSpeaker? speaker,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return MorningService(
    repository: DailyRepository(
      api: _Api(offline: offline),
      cache: PrefsBundleCache(prefs),
    ),
    scheduler: s,
    clock: () => DateTime(2026, 12, 7, 8),
    speaker: speaker,
  );
}

void main() {
  const profile = UserProfile(lang: 'mr', rashi: Rashi.mesha);

  test('schedules the next mornings, skipping the one already past', () async {
    final s = FakeScheduler();
    await (await make(s)).reschedule(profile, days: 5);
    // 07:00 on Dec 7 has passed at 08:00; Dec 8–11 remain.
    expect(s.scheduled.map((n) => n.id), [
      20261208,
      20261209,
      20261210,
      20261211,
    ]);
  });

  test('without notification permission nothing is scheduled', () async {
    final s = FakeScheduler(enabled: false);
    await (await make(s)).reschedule(profile);
    expect(s.scheduled, isEmpty);
    expect(s.cancelled, isTrue);
  });

  test(
    'offline with an empty cache schedules nothing and does not throw',
    () async {
      final s = FakeScheduler();
      await (await make(s, offline: true)).reschedule(profile);
      expect(s.scheduled, isEmpty);
    },
  );

  group('the phone speaks by itself', () {
    test(
      'tap mode: nothing is scheduled to speak, the tap plays the voice',
      () async {
        final sp = _Speaker();
        final s = FakeScheduler();
        await (await make(s, speaker: sp)).reschedule(profile, days: 3);
        expect(sp.scheduled, isEmpty);
        expect(s.scheduled.first.payload, contains('autoplay=1'));
      },
    );

    test(
      'at the set time: one entry per coming morning with the spoken text',
      () async {
        final sp = _Speaker();
        final s = FakeScheduler();
        await (await make(s, speaker: sp)).reschedule(
          profile.copyWith(
            speakMode: SpeakMode.atTime,
            notifyMinutes: 6 * 60 + 30,
          ),
          days: 4,
        );
        final e = sp.scheduled!;
        expect(e.map((x) => x.date), [
          '2026-12-08',
          '2026-12-09',
          '2026-12-10',
        ]);
        expect(e.first.at, DateTime(2026, 12, 8, 6, 30));
        expect(e.first.waitForUnlock, isFalse);
        expect(e.first.lang, 'mr');
        expect(
          e.first.text,
          contains('h 2026-12-08'),
        ); // the forecast headline is spoken
        expect(e.first.title, isNotEmpty);
        // The notification stays, but no longer starts a second voice on tap.
        expect(s.scheduled.first.payload, contains('autoplay=0'));
      },
    );

    test('on unlock: entries wait for the unlock', () async {
      final sp = _Speaker();
      await (await make(
        FakeScheduler(),
        speaker: sp,
      )).reschedule(profile.copyWith(speakMode: SpeakMode.onUnlock), days: 3);
      expect(sp.scheduled!.every((x) => x.waitForUnlock), isTrue);
    });

    test('voice off: nothing speaks even in a speaking mode', () async {
      final sp = _Speaker();
      await (await make(FakeScheduler(), speaker: sp)).reschedule(
        profile.copyWith(speakMode: SpeakMode.atTime, voiceEnabled: false),
        days: 3,
      );
      expect(sp.scheduled, isEmpty);
    });

    test('notifications refused: the speaking is cancelled too', () async {
      final sp = _Speaker();
      await (await make(
        FakeScheduler(enabled: false),
        speaker: sp,
      )).reschedule(profile.copyWith(speakMode: SpeakMode.atTime));
      expect(sp.cancelled, isTrue);
      expect(sp.scheduled, isNull);
    });

    test(
      'the mode survives save and load, unknown values fall back to tap',
      () {
        final p = profile.copyWith(speakMode: SpeakMode.onUnlock);
        expect(UserProfile.fromJson(p.toJson()).speakMode, SpeakMode.onUnlock);
        expect(
          UserProfile.fromJson({'lang': 'mr', 'rashi': 'mesha'}).speakMode,
          SpeakMode.tap,
        );
        expect(
          UserProfile.fromJson({
            'lang': 'mr',
            'rashi': 'mesha',
            'speakMode': 'x',
          }).speakMode,
          SpeakMode.tap,
        );
      },
    );
  });
}
