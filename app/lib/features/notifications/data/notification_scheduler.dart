import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Port for local notifications, so logic and UI are testable without the
/// platform plugin.
abstract class NotificationScheduler {
  /// Call once at startup. [onTap] receives the payload route of a tapped
  /// notification (also when the tap launched the app).
  Future<void> init({required void Function(String route) onTap});

  /// Re-reads the device time zone; true when it differs from the one the
  /// current schedule was planned in (so the caller must re-plan).
  Future<bool> refreshTimeZone();

  /// Asks the OS for permission; returns whether notifications may be shown.
  Future<bool> requestPermission();
  Future<bool> areEnabled();

  /// Whether reminders fire at the exact minute (Android 12+ needs the
  /// user's "Alarms & reminders" permission; other platforms: always).
  Future<bool> canScheduleExact();

  /// Opens the system screen where the user allows exact reminders.
  Future<void> requestExactAlarms();

  /// Replaces everything scheduled so far with [plan].
  Future<void> replaceAll(
    List<PlannedNotification> plan, {
    required String channelName,
    required String channelDescription,
  });
  Future<void> cancelAll();

  /// Shows a notification right now, so the user can see what it looks like.
  Future<void> showTest({
    required String title,
    required String body,
    required String route,
    required String channelName,
    required String channelDescription,
  });
}

class PluginNotificationScheduler implements NotificationScheduler {
  PluginNotificationScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    this.fullScreen = true,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Spoken reminders open over the lock screen (see AppConfig).
  final bool fullScreen;

  final FlutterLocalNotificationsPlugin _plugin;
  static const channelId = 'morning_update';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init({required void Function(String route) onTap}) async {
    tzdata.initializeTimeZones();
    await refreshTimeZone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is requested explicitly, after we have explained why.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final route = r.payload;
        if (route != null) onTap(route);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final route = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) && route != null) {
      onTap(route);
    }
  }

  @override
  Future<bool> refreshTimeZone() async {
    final before = tz.local.name;
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object catch (e) {
      // Keeps the previous zone; times could be off, so make it visible.
      debugPrint('Could not resolve local time zone: $e');
    }
    return tz.local.name != before;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> areEnabled() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final p = await _ios?.checkPermissions();
    return p?.isEnabled ?? false;
  }

  @override
  Future<bool> canScheduleExact() async {
    final android = _android;
    if (android == null) return true;
    return await android.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExactAlarms() async {
    await _android?.requestExactAlarmsPermission();
    if (fullScreen) await _android?.requestFullScreenIntentPermission();
  }

  @override
  Future<void> replaceAll(
    List<PlannedNotification> plan, {
    required String channelName,
    required String channelDescription,
  }) async {
    await _plugin.cancelAllPendingNotifications();
    final exact = await canScheduleExact();
    for (final n in plan) {
      // A spoken morning update opens the app over the lock screen at the
      // chosen time, so the voice starts without a tap (Android decides
      // whether to show it full-screen or as a heads-up).
      final details = NotificationDetails(
        android: reminderAndroidDetails(
          spoken: n.payload.contains('autoplay=1'),
          fullScreen: fullScreen,
          channelName: channelName,
          channelDescription: channelDescription,
        ),
        iOS: const DarwinNotificationDetails(),
      );
      await _plugin.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body,
        payload: n.payload,
        scheduledDate: zonedInstant(n.at, tz.local),
        notificationDetails: details,
        // Exact when the user allowed it; otherwise inexact (a few minutes'
        // drift) so scheduling never throws.
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> showTest({
    required String title,
    required String body,
    required String route,
    required String channelName,
    required String channelDescription,
  }) => _plugin.show(
    id: 1,
    title: title,
    body: body,
    payload: route,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.max,
      ),
      iOS: const DarwinNotificationDetails(),
    ),
  );
}

/// The wall-clock time [at] in [zone]. A time that does not exist that day
/// (spring-forward gap) moves forward; one that happens twice (fall-back)
/// takes the first occurrence, so the notification never fires twice.
tz.TZDateTime zonedInstant(DateTime at, tz.Location zone) =>
    tz.TZDateTime(zone, at.year, at.month, at.day, at.hour, at.minute);

/// How a morning notification looks on Android. A spoken one is an alarm-style
/// notification, and opens full-screen only when [fullScreen] is allowed.
AndroidNotificationDetails reminderAndroidDetails({
  required bool spoken,
  required bool fullScreen,
  required String channelName,
  required String channelDescription,
}) => AndroidNotificationDetails(
  PluginNotificationScheduler.channelId,
  channelName,
  channelDescription: channelDescription,
  importance: Importance.max,
  priority: Priority.max,
  category: spoken ? AndroidNotificationCategory.alarm : null,
  fullScreenIntent: spoken && fullScreen,
);
