import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main()` with the real values.
final appConfigProvider = Provider<AppConfig>(
  (_) => throw UnimplementedError('appConfigProvider must be overridden'),
);
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (_) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
});

final bundleCacheProvider = Provider<BundleCache>(
  (ref) => PrefsBundleCache(ref.watch(sharedPreferencesProvider)),
);

final dailyRepositoryProvider = Provider<DailyRepository>(
  (ref) => DailyRepository(
    api: DailyApi(ref.watch(dioProvider)),
    cache: ref.watch(bundleCacheProvider),
  ),
);

/// Injectable clock so "today" is testable.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

String formatDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// What to fetch today, from the saved profile (Marathi/Mesha/Pune if the
/// profile is missing, which only happens transiently while resetting).
final bundleQueryProvider = Provider<BundleQuery>((ref) {
  final profile = ref.watch(profileProvider);
  return BundleQuery(
    date: formatDate(ref.watch(clockProvider)()),
    lang: profile?.lang ?? 'mr',
    rashi: profile?.rashi ?? Rashi.mesha,
    location: profile?.location ?? 'pune',
  );
});

final todayBundleProvider = FutureProvider<DailyBundle>(
  (ref) => ref
      .watch(dailyRepositoryProvider)
      .getBundle(ref.watch(bundleQueryProvider)),
  retry: (_, _) => null,
);

/// Any single day's bundle (cache-first), e.g. the one a notification opens.
// ignore: specify_nonobvious_property_types, family type is inferred
final dayBundleProvider = FutureProvider.family<DailyBundle, BundleQuery>(
  (ref, q) => ref.watch(dailyRepositoryProvider).getBundle(q),
  retry: (_, _) => null,
);
