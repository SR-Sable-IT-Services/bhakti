import 'dart:async';

import 'package:bhakti/app/router.dart';
import 'package:bhakti/app/text_scale.dart';
import 'package:bhakti/app/theme.dart';
import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BhaktiApp extends ConsumerStatefulWidget {
  const BhaktiApp({super.key});

  @override
  ConsumerState<BhaktiApp> createState() => _BhaktiAppState();
}

class _BhaktiAppState extends ConsumerState<BhaktiApp>
    with WidgetsBindingObserver {
  bool _notificationsReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initNotifications());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Travelling across time zones while the app stays in memory: planned
  // notifications are absolute instants, so re-plan when the zone changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = ref.read(clockProvider)();
    if (state == AppLifecycleState.paused) _pausedAt = now;
    if (state != AppLifecycleState.resumed) return;
    // Back after a while: the content may have changed on the server (a
    // forecast approved meanwhile). The repository only re-fetches what is
    // stale, so this is cheap.
    final away = _pausedAt == null ? Duration.zero : now.difference(_pausedAt!);
    _pausedAt = null;
    if (away >= resumeRefreshAfter) {
      ref
        ..invalidate(dayBundleProvider)
        ..invalidate(morningSyncProvider);
    }
    if (_notificationsReady) unawaited(_replanIfZoneChanged());
  }

  DateTime? _pausedAt;

  /// How long the app must have been in the background before a return
  /// re-checks the shown day.
  static const resumeRefreshAfter = Duration(minutes: 10);

  Future<void> _replanIfZoneChanged() async {
    try {
      if (await ref.read(notificationSchedulerProvider).refreshTimeZone() &&
          mounted) {
        ref.invalidate(morningSyncProvider);
      }
    } on Object catch (e) {
      debugPrint('Time zone check failed: $e');
    }
  }

  Future<void> _initNotifications() async {
    try {
      await ref
          .read(notificationSchedulerProvider)
          .init(
            onTap: (route) {
              ref.read(telemetryProvider).logEvent(AppEvent.notificationOpened);
              unawaited(ref.read(routerProvider).push(route));
            },
          );
      if (mounted) setState(() => _notificationsReady = true);
    } on Object catch (e) {
      // The app works without notifications; just don't schedule.
      debugPrint('Notifications unavailable: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_notificationsReady) {
      ref
        ..watch(morningSyncProvider)
        ..watch(backgroundSyncProvider);
    }
    final lang = ref.watch(profileProvider.select((p) => p?.lang)) ?? 'mr';
    final appearance =
        ref.watch(profileProvider.select((p) => p?.appearance)) ??
        Appearance.system;
    final textSize =
        ref.watch(profileProvider.select((p) => p?.textSize)) ??
        TextSize.normal;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (appearance) {
        Appearance.system => ThemeMode.system,
        Appearance.light => ThemeMode.light,
        Appearance.dark => ThemeMode.dark,
      },
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(lang),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        if (textSize == TextSize.normal) return child!;
        // Multiplies the phone's own setting, so both preferences count.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: ExtraTextScaler(mq.textScaler, textSize.factor),
          ),
          child: child!,
        );
      },
    );
  }
}
