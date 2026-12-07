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

  /// Replaces everything scheduled so far with [plan].
  Future<void> replaceAll(
    List<PlannedNotification> plan, {
    required String channelName,
    required String channelDescription,
  });
  Future<void> cancelAll();
}

class PluginNotificationScheduler implements NotificationScheduler {
  PluginNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  static const _channelId = 'morning_update';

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
  Future<void> replaceAll(
    List<PlannedNotification> plan, {
    required String channelName,
    required String channelDescription,
  }) async {
    await _plugin.cancelAllPendingNotifications();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final n in plan) {
      await _plugin.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body,
        payload: n.payload,
        scheduledDate: zonedInstant(n.at, tz.local),
        notificationDetails: details,
        // Inexact needs no exact-alarm permission; a few minutes' drift is
        // fine for a morning update.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();
}

/// The wall-clock time [at] in [zone]. A time that does not exist that day
/// (spring-forward gap) moves forward; one that happens twice (fall-back)
/// takes the first occurrence, so the notification never fires twice.
tz.TZDateTime zonedInstant(DateTime at, tz.Location zone) =>
    tz.TZDateTime(zone, at.year, at.month, at.day, at.hour, at.minute);
