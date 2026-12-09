import 'dart:convert';

import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/muhurat/domain/muhurat_models.dart';
import 'package:bhakti/features/muhurat/presentation/muhurat_screen.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _day(String date, String rating) => {
  'date': date,
  'rating': rating,
  'tithi': 'Panchami',
  'nakshatra': 'Rohini',
  'reasons': ['Auspicious tithi', 'Favourable weekday'],
  'avoidTimes': ['07:30-09:00', '12:00-13:30', '15:00-16:30'],
  'bestTime': rating == 'good' ? '11:50-12:38' : null,
};

class _Server implements HttpClientAdapter {
  _Server({this.fail = false});
  final bool fail;
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    if (fail) return ResponseBody.fromString('no', 500);
    final body = {
      'activity': options.uri.queryParameters['activity'],
      'activityName': 'Starting a new venture',
      'from': '2026-12-08',
      'disclaimer': 'General guidance only.',
      'days': [
        _day('2026-12-08', 'good'),
        _day('2026-12-09', 'avoid'),
        _day('2026-12-10', 'fair'),
      ],
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<_Server> _pump(WidgetTester t, {bool fail = false}) async {
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"en","rashi":"mesha"}',
  });
  final prefs = await SharedPreferences.getInstance();
  final server = _Server(fail: fail);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 9)),
        dioProvider.overrideWithValue(
          Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server,
        ),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: MuhuratScreen(),
      ),
    ),
  );
  await t.pumpAndSettle();
  return server;
}

void main() {
  test('parses the API response', () {
    final r = MuhuratResult.fromJson({
      'activityName': 'x',
      'disclaimer': 'd',
      'days': [_day('2026-12-08', 'good'), _day('2026-12-09', 'weird')],
    });
    expect(r.days.first.bestTime, '11:50-12:38');
    expect(r.days.last.rating, MuhuratRating.fair); // unknown -> fair
    expect(r.days.last.bestTime, isNull);
  });

  testWidgets('shows favourable days first and always the disclaimer', (
    t,
  ) async {
    final server = await _pump(t);
    expect(server.requests.single.queryParameters, {
      'date': '2026-12-08',
      'activity': 'venture',
      'days': '30',
      'lang': 'en',
      'location': 'pune',
    });
    expect(
      find.byKey(const ValueKey('muhurat-day-2026-12-08')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('muhurat-day-2026-12-09')), findsNothing);
    expect(find.text('General guidance only.'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('muhurat-good-only')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('muhurat-day-2026-12-09')),
      findsOneWidget,
    );
    expect(find.textContaining('Better avoided'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('muhurat-day-2026-12-08')));
    await t.pumpAndSettle();
    expect(find.text('Good time: 11:50-12:38'), findsOneWidget);
    expect(find.textContaining('Avoid (Rahu Kaal'), findsOneWidget);
  });

  testWidgets('another activity asks the server again', (t) async {
    final server = await _pump(t);
    await t.tap(find.byKey(const ValueKey('muhurat-vehicle')));
    await t.pumpAndSettle();
    expect(server.requests.last.queryParameters['activity'], 'vehicle');
  });

  testWidgets('offline shows an error with retry', (t) async {
    await _pump(t, fail: true);
    expect(find.byKey(const ValueKey('muhurat-error')), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
