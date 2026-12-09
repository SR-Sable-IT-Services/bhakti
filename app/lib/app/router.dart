import 'package:bhakti/features/about/presentation/about_screen.dart';
import 'package:bhakti/features/calendar/presentation/calendar_screen.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:bhakti/features/home/presentation/week_screen.dart';
import 'package:bhakti/features/muhurat/presentation/muhurat_screen.dart';
import 'package:bhakti/features/notifications/presentation/today_screen.dart';
import 'package:bhakti/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bhakti/features/premium/entitlements.dart';
import 'package:bhakti/features/premium/premium_gate.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/settings/presentation/settings_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One router for the app's lifetime; it re-evaluates redirects whenever the
/// profile appears (onboarding finished) or disappears (data deleted).
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(profileProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final onboarded = ref.read(profileProvider) != null;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarded) return atOnboarding ? null : '/onboarding';
      return atOnboarding ? '/' : null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/today',
        builder: (_, state) => TodayScreen(
          date:
              state.uri.queryParameters['date'] ??
              formatDate(ref.read(clockProvider)()),
          autoplay: state.uri.queryParameters['autoplay'] == '1',
        ),
      ),
      GoRoute(
        path: '/calendar',
        builder: (_, state) =>
            CalendarScreen(month: state.uri.queryParameters['month']),
      ),
      GoRoute(
        path: '/week',
        builder: (_, state) =>
            WeekScreen(date: state.uri.queryParameters['date']),
      ),
      GoRoute(
        path: '/muhurat',
        builder: (_, _) =>
            const PremiumGate(feature: Feature.muhurat, child: MuhuratScreen()),
      ),
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
