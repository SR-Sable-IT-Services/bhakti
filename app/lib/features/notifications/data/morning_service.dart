import 'package:bhakti/features/calendar/data/calendar_repository.dart';
import 'package:bhakti/features/calendar/domain/calendar_models.dart';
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
    this.calendar,
  });

  final DailyRepository repository;
  final NotificationScheduler scheduler;
  final DateTime Function() clock;

  /// Needed only for festival reminders.
  final CalendarRepository? calendar;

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
    final plan = [
      ...planMorningNotifications(
        bundles: bundles,
        profile: profile,
        now: now,
        l10n: l10n,
      ),
      if (profile.festivalReminders)
        ...planFestivalReminders(
          days: await _calendarDays(profile, now, days),
          now: now,
          l10n: l10n,
        ),
    ];
    await scheduler.replaceAll(
      plan,
      channelName: l10n.notifChannelName,
      channelDescription: l10n.notifChannelDesc,
    );
  }

  /// Calendar days from today to [days] ahead (plus one, so tomorrow's
  /// festival is known when the window ends); months that fail to load are
  /// skipped.
  Future<List<CalendarDay>> _calendarDays(
    UserProfile profile,
    DateTime now,
    int days,
  ) async {
    final repo = calendar;
    if (repo == null) return const [];
    final last = DateTime(now.year, now.month, now.day + days + 1);
    final months = <String>{
      for (
        var d = DateTime(now.year, now.month);
        !d.isAfter(last);
        d = DateTime(d.year, d.month + 1)
      )
        formatDate(d).substring(0, 7),
    };
    final out = <CalendarDay>[];
    for (final m in months) {
      try {
        out.addAll(
          (await repo.month(
            m,
            lang: profile.lang,
            location: profile.location,
          )).days,
        );
      } on Object {
        // Offline and never cached: no reminders for that month.
      }
    }
    return out;
  }
}
