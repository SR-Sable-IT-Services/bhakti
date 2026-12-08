import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApi extends DailyApi {
  FakeApi() : super(Dio());

  int bundleCalls = 0;
  bool fail = false;
  bool noForecast = false;

  Map<String, dynamic> make(String date, String headline) => {
    'date': date,
    'lang': 'mr',
    'rashi': 'mesha',
    'location': 'pune',
    'cards': [
      {
        'type': 'rashi_prediction',
        'version': 1,
        'payload': {'headline': headline, 'overall': 'o'},
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> fetchBundle(BundleQuery q) async {
    bundleCalls++;
    if (fail) throw DioException(requestOptions: RequestOptions());
    final m = make(q.date, 'net-$bundleCalls');
    if (noForecast) m['cards'] = <dynamic>[];
    return m;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchBundles(
    BundleQuery from, {
    int days = 7,
  }) async {
    if (fail) throw DioException(requestOptions: RequestOptions());
    return [
      for (var i = 0; i < days; i++)
        make('2026-12-${(7 + i).toString().padLeft(2, '0')}', 'w$i'),
    ];
  }
}

const today = BundleQuery(
  date: '2026-12-07',
  lang: 'mr',
  rashi: Rashi.mesha,
  location: 'pune',
);

String headline(DailyBundle b) => b.card<RashiPredictionCard>()!.headline;

void main() {
  late FakeApi api;
  late PrefsBundleCache cache;
  late DailyRepository repo;
  var clock = DateTime(2026, 12, 7, 8);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = FakeApi();
    cache = PrefsBundleCache(await SharedPreferences.getInstance());
    clock = DateTime(2026, 12, 7, 8);
    repo = DailyRepository(api: api, cache: cache, now: () => clock);
  });

  test('fetches once, then serves from cache', () async {
    expect(headline(await repo.getBundle(today)), 'net-1');
    expect(headline(await repo.getBundle(today)), 'net-1');
    expect(api.bundleCalls, 1);
  });

  test('a forecast is trusted for hours, then rechecked', () async {
    await repo.getBundle(today);
    clock = clock.add(const Duration(hours: 5));
    expect(headline(await repo.getBundle(today)), 'net-1');
    clock = clock.add(const Duration(hours: 2));
    expect(headline(await repo.getBundle(today)), 'net-2');
  });

  test(
    'a day with no forecast is rechecked soon, offline keeps the cache',
    () async {
      api.noForecast = true;
      await repo.getBundle(today);
      api.noForecast = false;
      clock = clock.add(const Duration(minutes: 5));
      await repo.getBundle(today);
      expect(api.bundleCalls, 1);
      clock = clock.add(const Duration(minutes: 20));
      expect(
        (await repo.getBundle(today)).card<RashiPredictionCard>(),
        isNotNull,
      );
      expect(api.bundleCalls, 2);
      api.fail = true;
      clock = clock.add(const Duration(hours: 9));
      expect(
        (await repo.getBundle(today)).card<RashiPredictionCard>(),
        isNotNull,
      );
    },
  );

  test('forceRefresh hits the network and updates the cache', () async {
    await repo.getBundle(today);
    expect(headline(await repo.getBundle(today, forceRefresh: true)), 'net-2');
    expect(headline(await repo.getBundle(today)), 'net-2');
  });

  test('forceRefresh falls back to cache when offline', () async {
    await repo.getBundle(today);
    api.fail = true;
    final b = await repo.getBundle(today, forceRefresh: true);
    expect(headline(b), 'net-1');
    // The copy says when it was downloaded, so the screen can tell the user.
    expect(b.savedAt, isNotNull);
  });

  test('a copy served while the network works has no saved-at note', () async {
    await repo.getBundle(today);
    expect((await repo.getBundle(today)).savedAt, isNull);
    expect((await repo.getBundle(today, forceRefresh: true)).savedAt, isNull);
  });

  test('offline with empty cache throws', () async {
    api.fail = true;
    expect(repo.getBundle(today), throwsA(isA<DioException>()));
  });

  test('refreshWindow caches the week and prunes older days', () async {
    await cache.write(
      today.onDate('2026-12-01').cacheKey,
      api.make('2026-12-01', 'old'),
    );
    await repo.refreshWindow(today);
    expect(await cache.read(today.onDate('2026-12-01').cacheKey), isNull);
    api.fail = true; // everything below must come from the cache
    expect(headline(await repo.getBundle(today.onDate('2026-12-13'))), 'w6');
  });
}
