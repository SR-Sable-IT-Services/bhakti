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
    return make(q.date, 'net-$bundleCalls');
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

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = FakeApi();
    cache = PrefsBundleCache(await SharedPreferences.getInstance());
    repo = DailyRepository(api: api, cache: cache);
  });

  test('fetches once, then serves from cache', () async {
    expect(headline(await repo.getBundle(today)), 'net-1');
    expect(headline(await repo.getBundle(today)), 'net-1');
    expect(api.bundleCalls, 1);
  });

  test('forceRefresh hits the network and updates the cache', () async {
    await repo.getBundle(today);
    expect(headline(await repo.getBundle(today, forceRefresh: true)), 'net-2');
    expect(headline(await repo.getBundle(today)), 'net-2');
  });

  test('forceRefresh falls back to cache when offline', () async {
    await repo.getBundle(today);
    api.fail = true;
    expect(headline(await repo.getBundle(today, forceRefresh: true)), 'net-1');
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
