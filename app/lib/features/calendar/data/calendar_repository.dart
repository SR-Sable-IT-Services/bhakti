import 'dart:convert';

import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Month calendars from `/v1/calendar`. The server result is cheap to compute
/// and can be corrected after astrologer review, so the network is tried
/// first and the last good copy is the offline fallback.
class CalendarRepository {
  CalendarRepository({required this.dio, required this.prefs});

  static const _prefix = 'calendar:';
  final Dio dio;
  final SharedPreferences prefs;

  Future<CalendarMonth> month(
    String month, {
    required String lang,
    required String location,
  }) async {
    final key = '$_prefix$month|$lang|$location';
    try {
      final res = await dio.get<Map<String, dynamic>>(
        '/v1/calendar',
        queryParameters: {'month': month, 'lang': lang, 'location': location},
      );
      final parsed = CalendarMonth.fromJson(res.data!);
      await prefs.setString(key, jsonEncode(res.data));
      return parsed;
    } on Object {
      final cached = prefs.getString(key);
      if (cached == null) rethrow;
      return CalendarMonth.fromJson(
        jsonDecode(cached) as Map<String, dynamic>,
        offline: true,
      );
    }
  }

  /// Drops cached months other than the ones in [keep] (`YYYY-MM`).
  Future<void> prune(Set<String> keep) async {
    for (final k in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      if (!keep.contains(k.substring(_prefix.length).split('|').first)) {
        await prefs.remove(k);
      }
    }
  }
}
