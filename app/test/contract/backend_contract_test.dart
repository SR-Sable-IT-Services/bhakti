// Contract test: the app's own API client and parsers against a running
// backend (Node `backend/api` or Spring `backend/spring`). Skipped unless
// BHAKTI_API is set, e.g.
//   BHAKTI_API=http://localhost:8787 flutter test test/contract
// Set BHAKTI_EXPECT_FORECASTS=1 when the backend has approved forecasts for the
// dates used (the Spring dev profile does); a strict backend with no reviewed
// content correctly omits the forecast card.
import 'dart:io';

import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = Platform.environment['BHAKTI_API'];
  final skip = base == null ? 'set BHAKTI_API to run' : false;
  final expectForecasts =
      Platform.environment['BHAKTI_EXPECT_FORECASTS'] == '1';
  late Dio dio;
  late DailyApi api;

  setUpAll(() {
    dio = Dio(BaseOptions(baseUrl: base ?? ''));
    api = DailyApi(dio);
  });

  test('every rashi, language and city parses into typed cards', () async {
    for (final lang in ['mr', 'en']) {
      for (final city in ['pune', 'mumbai', 'nagpur']) {
        for (final rashi in Rashi.values) {
          final q = BundleQuery(
            date: '2026-12-08',
            lang: lang,
            rashi: rashi,
            location: city,
          );
          final b = DailyBundle.fromJson(await api.fetchBundle(q));
          expect(b.date, '2026-12-08', reason: q.cacheKey);
          expect(
            b.cards.whereType<PanchangCard>(),
            hasLength(1),
            reason: q.cacheKey,
          );
          expect(
            b.cards.whereType<RashiPredictionCard>(),
            hasLength(expectForecasts ? 1 : lessThanOrEqualTo(1)),
            reason: q.cacheKey,
          );
        }
      }
    }
  }, skip: skip);

  test('a week of bundles for the notification window', () async {
    const q = BundleQuery(
      date: '2026-12-07',
      lang: 'mr',
      rashi: Rashi.karka,
      location: 'pune',
    );
    final all = await api.fetchBundles(q);
    expect(all, hasLength(7));
    final dates = [for (final j in all) DailyBundle.fromJson(j).date];
    expect(dates.first, '2026-12-07');
    expect(dates.last, '2026-12-13');
  }, skip: skip);

  test('calendar months parse, with special days present', () async {
    var specials = 0;
    for (var m = 1; m <= 12; m++) {
      final month = '2026-${m.toString().padLeft(2, '0')}';
      final res = await dio.get<Map<String, dynamic>>(
        '/v1/calendar',
        queryParameters: {'month': month, 'lang': 'mr', 'location': 'pune'},
      );
      final cal = CalendarMonth.fromJson(res.data!);
      expect(cal.month, month);
      expect(cal.days.length, inInclusiveRange(28, 31));
      specials += cal.days.where((d) => d.specials.isNotEmpty).length;
    }
    expect(specials, greaterThan(40));
  }, skip: skip);
}
