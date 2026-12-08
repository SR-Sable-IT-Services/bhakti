import 'package:bhakti/features/calendar/data/calendar_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Dio dio;
  late CalendarRepository repo;
  var offline = false;

  setUp(() async {
    offline = false;
    SharedPreferences.setMockInitialValues({});
    dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (offline) {
              handler.reject(DioException(requestOptions: options), true);
            } else {
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: {'month': '2026-12', 'days': <Object>[]},
                ),
              );
            }
          },
        ),
      );
    repo = CalendarRepository(
      dio: dio,
      prefs: await SharedPreferences.getInstance(),
    );
  });

  test('online: fresh month, not flagged offline', () async {
    final m = await repo.month('2026-12', lang: 'en', location: 'pune');
    expect(m.offline, isFalse);
  });

  test('offline: the saved month is returned and flagged', () async {
    await repo.month('2026-12', lang: 'en', location: 'pune');
    offline = true;
    final m = await repo.month('2026-12', lang: 'en', location: 'pune');
    expect(m.month, '2026-12');
    expect(m.offline, isTrue);
  });

  test('offline with nothing saved: the error is passed on', () async {
    offline = true;
    expect(
      repo.month('2026-12', lang: 'en', location: 'pune'),
      throwsA(isA<DioException>()),
    );
  });
}
