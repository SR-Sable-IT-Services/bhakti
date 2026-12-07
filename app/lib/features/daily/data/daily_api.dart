import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:dio/dio.dart';

/// Raw JSON access to the content API. Returns untyped maps so the repository
/// can cache exactly what the server sent.
class DailyApi {
  DailyApi(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> fetchBundle(BundleQuery q) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/v1/bundle',
      queryParameters: q.toParams(),
    );
    return res.data!;
  }

  Future<List<Map<String, dynamic>>> fetchBundles(
    BundleQuery from, {
    int days = 7,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/v1/bundles',
      queryParameters: {...from.toParams(), 'days': days},
    );
    return (res.data!['bundles'] as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
