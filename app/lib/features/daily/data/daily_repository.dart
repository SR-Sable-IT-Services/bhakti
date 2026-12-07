import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';

/// Cache-first access to daily bundles.
class DailyRepository {
  DailyRepository({required this.api, required this.cache});

  final DailyApi api;
  final BundleCache cache;

  /// Returns the cached bundle if there is one; otherwise fetches and caches.
  /// With [forceRefresh] the network is tried first and the cache is only a
  /// fallback if the request fails.
  Future<DailyBundle> getBundle(
    BundleQuery q, {
    bool forceRefresh = false,
  }) async {
    final cached = await cache.read(q.cacheKey);
    if (cached != null && !forceRefresh) return DailyBundle.fromJson(cached);
    try {
      final json = await api.fetchBundle(q);
      await cache.write(q.cacheKey, json);
      return DailyBundle.fromJson(json);
    } on Object {
      if (cached != null) return DailyBundle.fromJson(cached);
      rethrow;
    }
  }

  /// Downloads [days] days starting at [from] into the cache (for offline use
  /// and for scheduling morning notifications) and drops bundles older than
  /// [from]'s date.
  Future<void> refreshWindow(BundleQuery from, {int days = 7}) async {
    final bundles = await api.fetchBundles(from, days: days);
    for (final json in bundles) {
      final b = DailyBundle.fromJson(json);
      await cache.write(from.onDate(b.date).cacheKey, json);
    }
    await cache.pruneBefore(from.date);
  }
}
