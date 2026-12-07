import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/morning_service.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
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

Future<MorningService> make(FakeScheduler s, {bool offline = false}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return MorningService(
    repository: DailyRepository(
      api: _Api(offline: offline),
      cache: PrefsBundleCache(prefs),
    ),
    scheduler: s,
    clock: () => DateTime(2026, 12, 7, 8),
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
}
