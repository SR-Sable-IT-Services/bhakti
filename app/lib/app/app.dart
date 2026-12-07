import 'dart:async';

import 'package:bhakti/app/router.dart';
import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BhaktiApp extends ConsumerStatefulWidget {
  const BhaktiApp({super.key});

  @override
  ConsumerState<BhaktiApp> createState() => _BhaktiAppState();
}

class _BhaktiAppState extends ConsumerState<BhaktiApp> {
  bool _notificationsReady = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initNotifications());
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
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(lang),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

ThemeData _theme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFFE65100),
    brightness: brightness,
  ),
  useMaterial3: true,
);
