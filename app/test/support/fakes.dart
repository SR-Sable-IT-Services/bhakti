import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';

class FakeScheduler implements NotificationScheduler {
  FakeScheduler({this.enabled = true});

  bool enabled;
  bool permissionRequested = false;
  int permissionRequests = 0;
  bool cancelled = false;
  List<PlannedNotification> scheduled = const [];
  void Function(String route)? onTap;

  @override
  Future<void> init({required void Function(String route) onTap}) async {
    this.onTap = onTap;
  }

  /// What the next [refreshTimeZone] reports.
  bool zoneChanged = false;
  int zoneChecks = 0;

  @override
  Future<bool> refreshTimeZone() async {
    zoneChecks++;
    final changed = zoneChanged;
    zoneChanged = false;
    return changed;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    permissionRequests++;
    return enabled;
  }

  @override
  Future<bool> areEnabled() async => enabled;

  final tests = <String>[];

  @override
  Future<void> showTest({
    required String title,
    required String body,
    required String route,
    required String channelName,
    required String channelDescription,
  }) async => tests.add(route);

  bool exact = true;
  bool exactRequested = false;

  @override
  Future<bool> canScheduleExact() async => exact;

  @override
  Future<void> requestExactAlarms() async => exactRequested = true;

  @override
  Future<void> replaceAll(
    List<PlannedNotification> plan, {
    required String channelName,
    required String channelDescription,
  }) async => scheduled = plan;

  @override
  Future<void> cancelAll() async {
    cancelled = true;
    scheduled = const [];
  }
}

class FakeVoice implements VoiceService {
  FakeVoice([this.status = VoiceStatus.done]);

  final VoiceStatus status;
  final spoken = <String>[];
  final audioUrls = <String?>[];
  int stops = 0;

  @override
  Future<VoiceResult> speak(
    String text, {
    required String lang,
    String? audioUrl,
  }) async {
    spoken.add(text);
    audioUrls.add(audioUrl);
    return VoiceResult(
      status,
      audioUrl == null ? VoiceSource.device : VoiceSource.server,
    );
  }

  @override
  Future<void> stop() async => stops++;
}
