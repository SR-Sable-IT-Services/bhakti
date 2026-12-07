import 'package:bhakti/features/calendar/data/calendar_repository.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => CalendarRepository(
    dio: ref.watch(dioProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  ),
);

/// Calendar for a `YYYY-MM` month in the profile's language and city.
// ignore: specify_nonobvious_property_types, family type is inferred
final calendarMonthProvider = FutureProvider.family<CalendarMonth, String>((
  ref,
  month,
) {
  final profile = ref.watch(profileProvider);
  return ref
      .watch(calendarRepositoryProvider)
      .month(
        month,
        lang: profile?.lang ?? 'mr',
        location: profile?.location ?? 'pune',
      );
}, retry: (_, _) => null);
