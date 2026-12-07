import 'dart:convert';
import 'dart:typed_data';

import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/notifications/background/background_refresh.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

/// Answers `/v1/bundles` with `days` simple bundles starting at the query date.
class _Server implements HttpClientAdapter {
  _Server({this.offline = false});

  final bool offline;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final start = DateTime.parse(options.queryParameters['date'] as String);
    final days = options.queryParameters['days'] as int;
    final bundles = [
      for (var i = 0; i < days; i++)
        {
          'date': _fmt(start.add(Duration(days: i))),
          'lang': 'mr',
          'rashi': 'mesha',
          'location': 'pune',
          'cards': [
            {
              'type': 'rashi_prediction',
              'version': 1,
              'payload': {'headline': 'h$i', 'overall': 'o'},
            },
          ],
        },
    ];
    return ResponseBody.fromString(
      jsonEncode({'bundles': bundles}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String _fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _config = AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://api.test');

Dio _dio(_Server s) =>
    Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = s;

Future<SharedPreferences> _prefs({bool onboarded = true}) {
  SharedPreferences.setMockInitialValues({
    if (onboarded) 'profile': '{"lang":"mr","rashi":"mesha"}',
  });
  return SharedPreferences.getInstance();
}

void main() {
  final now = DateTime(2026, 12, 7, 8);

  test('tops up the cache and re-plans the coming mornings', () async {
    final prefs = await _prefs();
    final scheduler = FakeScheduler();
    final server = _Server();
    final ok = await runBackgroundRefresh(
      prefs: prefs,
      config: _config,
      scheduler: scheduler,
      dio: _dio(server),
      clock: () => now,
    );
    expect(ok, isTrue);
    expect(server.calls, greaterThan(0));
    // 14 days requested; today's 07:00 has passed, so 13 remain.
    expect(scheduler.scheduled, hasLength(13));
    expect(scheduler.scheduled.first.id, 20261208);
    expect(prefs.getString(lastRefreshKey), now.toIso8601String());
  });

  test(
    'offline: still re-plans from the cache and counts as success',
    () async {
      final prefs = await _prefs();
      // A previous online run filled the cache.
      await runBackgroundRefresh(
        prefs: prefs,
        config: _config,
        scheduler: FakeScheduler(),
        dio: _dio(_Server()),
        clock: () => now,
      );
      final scheduler = FakeScheduler();
      final ok = await runBackgroundRefresh(
        prefs: prefs,
        config: _config,
        scheduler: scheduler,
        dio: _dio(_Server(offline: true)),
        clock: () => now,
      );
      expect(ok, isTrue);
      expect(scheduler.scheduled, hasLength(13));
    },
  );

  test('no profile (not onboarded or data deleted): does nothing', () async {
    final scheduler = FakeScheduler();
    final server = _Server();
    final ok = await runBackgroundRefresh(
      prefs: await _prefs(onboarded: false),
      config: _config,
      scheduler: scheduler,
      dio: _dio(server),
      clock: () => now,
    );
    expect(ok, isTrue);
    expect(server.calls, 0);
    expect(scheduler.scheduled, isEmpty);
  });

  test('notifications turned off: cancels instead of scheduling', () async {
    final scheduler = FakeScheduler(enabled: false);
    final ok = await runBackgroundRefresh(
      prefs: await _prefs(),
      config: _config,
      scheduler: scheduler,
      dio: _dio(_Server()),
      clock: () => now,
    );
    expect(ok, isTrue);
    expect(scheduler.cancelled, isTrue);
  });

  test('unexpected failure asks for a retry', () async {
    final scheduler = _ThrowingScheduler();
    final ok = await runBackgroundRefresh(
      prefs: await _prefs(),
      config: _config,
      scheduler: scheduler,
      dio: _dio(_Server()),
      clock: () => now,
    );
    expect(ok, isFalse);
  });
}

class _ThrowingScheduler extends FakeScheduler {
  @override
  Future<bool> areEnabled() async => throw StateError('boom');
}
