import 'dart:async';

import 'package:bhakti/features/calendar/data/calendar_providers.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/background/background_scheduler.dart';
import 'package:bhakti/features/notifications/data/morning_service.dart';
import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/widget/data/home_widget_publisher.dart';
import 'package:bhakti_speaker/bhakti_speaker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => PluginNotificationScheduler(
    fullScreen: ref.watch(appConfigProvider).fullScreenReminder,
  ),
);

final voiceServiceProvider = Provider<VoiceService>(
  (_) => CompositeVoiceService(
    audio: AudioplayersPlayback(),
    device: TtsVoiceService(),
  ),
);

final morningSpeakerProvider = Provider<MorningSpeaker>(
  (_) => const ChannelMorningSpeaker(),
);

final backgroundRefresherProvider = Provider<BackgroundRefresher>(
  (_) => WorkmanagerRefresher(),
);

final widgetPublisherProvider = Provider<WidgetPublisher>(
  (_) => HomeWidgetPublisher(),
);

final morningServiceProvider = Provider<MorningService>(
  (ref) => MorningService(
    repository: ref.watch(dailyRepositoryProvider),
    scheduler: ref.watch(notificationSchedulerProvider),
    clock: ref.watch(clockProvider),
    calendar: ref.watch(calendarRepositoryProvider),
    widget: ref.watch(widgetPublisherProvider),
    speaker: ref.watch(morningSpeakerProvider),
  ),
);

/// Watch once the scheduler is initialised: re-plans the coming mornings on
/// start and on every profile change, and clears them when data is deleted.
final morningSyncProvider = Provider<void>((ref) {
  final profile = ref.watch(profileProvider);
  final scheduler = ref.read(notificationSchedulerProvider);
  final service = ref.read(morningServiceProvider);
  final job = profile == null
      ? Future.wait([
          scheduler.cancelAll(),
          ref.read(morningSpeakerProvider).cancelAll(),
          ref.read(widgetPublisherProvider).clear(),
        ])
      : service.reschedule(profile);
  unawaited(
    job.catchError((Object e) => debugPrint('Morning schedule failed: $e')),
  );
});

/// Keeps the periodic background top-up registered while there is a profile,
/// and removes it when the data is deleted.
final backgroundSyncProvider = Provider<void>((ref) {
  final onboarded = ref.watch(profileProvider.select((p) => p != null));
  final refresher = ref.read(backgroundRefresherProvider);
  unawaited(onboarded ? refresher.ensureScheduled() : refresher.cancel());
});

/// Opens the system share sheet with the given text; replaced in tests.
final shareProvider = Provider<Future<void> Function(String text)>(
  (_) => (text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  },
);
