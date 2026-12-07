import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;

/// Keeps the next `days` mornings scheduled, from cached bundles. Runs when
/// the app opens and whenever the profile changes, so offline days still get
/// their notification as long as the bundle was downloaded earlier.
class MorningService {
  MorningService({
    required this.repository,
    required this.scheduler,
    required this.clock,
  });

  final DailyRepository repository;
  final NotificationScheduler scheduler;
  final DateTime Function() clock;

  Future<void> reschedule(UserProfile profile, {int days = 14}) async {
    if (!await scheduler.areEnabled()) {
      await scheduler.cancelAll();
      return;
    }
    final now = clock();
    final first = BundleQuery(
      date: formatDate(now),
      lang: profile.lang,
      rashi: profile.rashi,
      location: profile.location,
    );
    try {
      await repository.refreshWindow(first, days: days);
    } on Object {
      // Offline: plan from whatever is already cached.
    }
    final bundles = <DailyBundle>[];
    for (var i = 0; i < days; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      try {
        bundles.add(await repository.getBundle(first.onDate(formatDate(day))));
      } on Object {
        // No data for that day; it simply gets no notification.
      }
    }
    final l10n = lookupAppLocalizations(Locale(profile.lang));
    await scheduler.replaceAll(
      planMorningNotifications(
        bundles: bundles,
        profile: profile,
        now: now,
        l10n: l10n,
      ),
      channelName: l10n.notifChannelName,
      channelDescription: l10n.notifChannelDesc,
    );
  }
}
