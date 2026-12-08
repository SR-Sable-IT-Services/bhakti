import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';

/// Cache-first access to daily bundles.
class DailyRepository {
  DailyRepository({
    required this.api,
    required this.cache,
    this.now = DateTime.now,
  });

  final DailyApi api;
  final BundleCache cache;
  final DateTime Function() now;

  static const _stampKey = '_cachedAt';

  /// A day without a forecast is checked again after this long (the forecast
  /// may have been approved since); a day with one, after [_maxAge].
  static const _recheck = Duration(minutes: 15);
  static const _maxAge = Duration(hours: 6);

  Map<String, dynamic> _stamped(Map<String, dynamic> json) => {
    ...json,
    _stampKey: now().toIso8601String(),
  };

  bool _stale(Map<String, dynamic> cached) {
    final at = DateTime.tryParse('${cached[_stampKey]}');
    if (at == null) return true;
    final age = now().difference(at);
    final cards = cached['cards'];
    final hasForecast =
        cards is List &&
        cards.any((c) => c is Map && c['type'] == 'rashi_prediction');
    return age > (hasForecast ? _maxAge : _recheck);
  }

  /// Returns the cached bundle while it is fresh; otherwise fetches and
  /// caches. With [forceRefresh], or when the cached copy is stale (e.g. it had
  /// no forecast yet), the network is tried first and the cache is only a
  /// fallback if the request fails, so offline use still works.
  Future<DailyBundle> getBundle(
    BundleQuery q, {
    bool forceRefresh = false,
  }) async {
    final cached = await cache.read(q.cacheKey);
    if (cached != null && !forceRefresh && !_stale(cached)) {
      return DailyBundle.fromJson(cached);
    }
    try {
      final json = await api.fetchBundle(q);
      await cache.write(q.cacheKey, _stamped(json));
      return DailyBundle.fromJson(json);
    } on Object {
      if (cached != null) {
        return DailyBundle.fromJson(
          cached,
          savedAt: DateTime.tryParse('${cached[_stampKey]}'),
        );
      }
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
      await cache.write(from.onDate(b.date).cacheKey, _stamped(json));
    }
    await cache.pruneBefore(from.date);
  }
}
