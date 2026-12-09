import 'dart:ui' show DartPluginRegistrant;

import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/config/server_override.dart';
import 'package:bhakti/features/calendar/data/calendar_repository.dart';
import 'package:bhakti/features/daily/data/bundle_cache.dart';
import 'package:bhakti/features/daily/data/daily_api.dart';
import 'package:bhakti/features/daily/data/daily_repository.dart';
import 'package:bhakti/features/notifications/data/morning_service.dart';
import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:bhakti/features/profile/data/profile_repository.dart';
import 'package:bhakti/features/widget/data/home_widget_publisher.dart';
import 'package:bhakti_speaker/bhakti_speaker.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// Unique name of the periodic job. On iOS this is also the BGTaskScheduler
/// identifier, so it must match Info.plist and AppDelegate.swift.
const refreshUniqueName = 'com.sablesit.bhakti.refresh';
const refreshTaskName = 'bhakti.refresh';
const refreshEvery = Duration(hours: 12);

/// Prefs key holding the ISO time of the last successful background refresh.
const lastRefreshKey = 'bg_last_refresh';

/// Downloads the next days' bundles and re-plans the morning notifications,
/// without the UI. Returns false only when work should be retried (an
/// unexpected failure); being offline is not a failure, because the plan is
/// then rebuilt from the cache.
Future<bool> runBackgroundRefresh({
  required SharedPreferences prefs,
  required AppConfig config,
  required NotificationScheduler scheduler,
  Dio? dio,
  DateTime Function()? clock,
  WidgetPublisher? widget,
  MorningSpeaker? speaker,
}) async {
  try {
    await prefs
        .reload(); // the app may have changed it since this isolate started
    final profile = ProfileRepository(prefs).load();
    if (profile == null) return true; // not onboarded, or data deleted
    await scheduler.init(onTap: (_) {});
    final http =
        dio ??
        Dio(
          BaseOptions(
            baseUrl: effectiveApiBaseUrl(config, prefs),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );
    final now = clock ?? DateTime.now;
    await MorningService(
      repository: DailyRepository(
        api: DailyApi(http),
        cache: PrefsBundleCache(prefs),
      ),
      scheduler: scheduler,
      clock: now,
      calendar: CalendarRepository(dio: http, prefs: prefs),
      widget: widget ?? HomeWidgetPublisher(),
      speaker: speaker,
    ).reschedule(profile);
    await prefs.setString(lastRefreshKey, now().toIso8601String());
    return true;
  } on Object catch (e) {
    debugPrint('Background refresh failed: $e');
    return false;
  }
}

/// Entry point run by WorkManager / BGTaskScheduler in a background isolate.
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    final config = AppConfig.fromEnvironment();
    final ok = await runBackgroundRefresh(
      prefs: prefs,
      config: config,
      scheduler: PluginNotificationScheduler(
        fullScreen: config.fullScreenReminder,
      ),
      speaker: const ChannelMorningSpeaker(),
    );
    return ok;
  });
}
