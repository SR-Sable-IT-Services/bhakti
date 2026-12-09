import 'dart:async';

import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/day_picker.dart';
import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:bhakti/features/home/presentation/offline_notice.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/premium/entitlements.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/features/streak/streak.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One day's details for the profile's rashi (or another one picked here):
/// Panchang and the reviewed forecast from the backend, a spoken summary, and
/// controls to move to another date. Used by Home (today) and by the screen a
/// morning notification or a calendar day opens.
class DayView extends ConsumerStatefulWidget {
  const DayView({this.date, this.autoplay = false, super.key});

  /// `YYYY-MM-DD`; null means today.
  final String? date;

  /// Speak the summary as soon as the day has loaded (tapped notification).
  final bool autoplay;

  @override
  ConsumerState<DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<DayView> {
  late String _date;
  Rashi? _rashi;

  /// 0 = me, 1.. = a family member, -1 = a rashi picked by hand.
  int _person = 0;
  bool _speaking = false;
  bool _voiceMissing = false;
  bool _autoplayed = false;

  // Read up front: a lazy read first happening in dispose() would use `ref`
  // while the element is being unmounted.
  late final VoiceService _voice;

  String get _today => formatDate(ref.read(clockProvider)());

  @override
  void initState() {
    super.initState();
    _voice = ref.read(voiceServiceProvider);
    _date = widget.date ?? _today;
  }

  @override
  void dispose() {
    unawaited(_voice.stop());
    super.dispose();
  }

  void _setDate(String date) {
    unawaited(_voice.stop());
    setState(() {
      _date = date;
      _speaking = false;
      _voiceMissing = false;
    });
  }

  void _shiftDate(int days) =>
      _setDate(formatDate(DateTime.parse(_date).add(Duration(days: days))));

  void _setRashi(Rashi rashi) {
    unawaited(_voice.stop());
    setState(() {
      _rashi = rashi;
      _person = -1;
      _speaking = false;
      _voiceMissing = false;
    });
  }

  void _setPerson(int i, UserProfile profile) {
    unawaited(_voice.stop());
    setState(() {
      _person = i;
      _rashi = i == 0 ? null : profile.family[i - 1].rashi;
      _speaking = false;
      _voiceMissing = false;
    });
  }

  /// Whose name the greeting uses: mine, a family member's, or nobody's.
  String? _greetingName(UserProfile profile) {
    final p = _person > profile.family.length ? 0 : _person;
    if (p == 0) return profile.name;
    return p > 0 ? profile.family[p - 1].name : null;
  }

  Future<void> _speak(DailyBundle b) async {
    final profile = ref.read(profileProvider);
    if (profile == null) return;
    final l10n = AppLocalizations.of(context);
    final onToday = b.date == _today;
    setState(() {
      _speaking = true;
      _voiceMissing = false;
    });
    final result = await _voice.speak(
      voiceScript(l10n, b, name: _greetingName(profile), today: onToday),
      lang: profile.lang,
      audioUrl: b.audioUrl,
    );
    final status = result.status;
    ref
        .read(telemetryProvider)
        .logEvent(
          status == VoiceStatus.languageMissing
              ? AppEvent.voiceUnavailable
              : AppEvent.voicePlayed,
          params: {'lang': profile.lang, 'source': result.source.name},
        );
    if (!mounted) return;
    setState(() {
      _speaking = false;
      _voiceMissing = status == VoiceStatus.languageMissing;
    });
  }

  Future<void> _stop() async {
    await _voice.stop();
    if (mounted) setState(() => _speaking = false);
  }

  /// Pull to refresh: asks the server again, keeping what is shown when
  /// offline.
  Future<void> _refresh(BundleQuery query) async {
    try {
      await ref
          .read(dailyRepositoryProvider)
          .getBundle(query, forceRefresh: true);
    } on Object {
      // Offline: the cached copy stays on screen.
    }
    ref.invalidate(dayBundleProvider(query));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider);
    final base = ref.watch(bundleQueryProvider);
    final family = profile?.family ?? const <FamilyMember>[];
    // The list can shrink in Settings while this screen stays open.
    final person = _person > family.length ? 0 : _person;
    final rashi = person > 0
        ? family[person - 1].rashi
        : (_rashi ?? base.rashi);
    final query = base.onDate(_date).withRashi(rashi);
    final bundle = ref.watch(dayBundleProvider(query));
    final picker = DayPicker(
      date: _date,
      today: _today,
      rashi: rashi,
      onDate: _setDate,
      onShift: _shiftDate,
      onRashi: _setRashi,
      family: family,
      person: person,
      onPerson: profile == null ? null : (i) => _setPerson(i, profile),
    );
    return bundle.when(
      skipLoadingOnReload: true,
      data: (b) {
        if (widget.autoplay && !_autoplayed) {
          _autoplayed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_speak(b));
          });
        }
        final hasForecast = b.card<RashiPredictionCard>() != null;
        final isToday = _date == _today;
        if (isToday) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              unawaited(ref.read(streakProvider.notifier).markToday());
            }
          });
        }
        final streak = ref.watch(streakProvider);
        return RefreshIndicator(
          onRefresh: () => _refresh(query),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              picker,
              ...dayWidgets(
                b,
                showMonthly: ref
                    .watch(entitlementsProvider)
                    .canUse(Feature.monthlyOutlook),
                afterHero: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListenButton(
                        speaking: _speaking,
                        onPressed: _speaking ? _stop : () => _speak(b),
                      ),
                      TextButton.icon(
                        key: const ValueKey('share-day'),
                        onPressed: () => ref.read(shareProvider)(
                          shareText(l10n, b, date: _date),
                        ),
                        icon: const Icon(Icons.share_outlined),
                        label: Text(l10n.shareDay),
                      ),
                      if (isToday && streak >= 2)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            l10n.streakDays(streak),
                            key: const ValueKey('streak'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      if (b.savedAt != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: OfflineNotice(savedAt: b.savedAt!),
                        ),
                      if (_voiceMissing)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            l10n.voiceUnavailable,
                            key: const ValueKey('voice-missing'),
                          ),
                        ),
                      if (!hasForecast)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            l10n.noForecastYet,
                            key: const ValueKey('no-forecast'),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          picker,
          const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (_, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          picker,
          const SizedBox(height: 32),
          ExcludeSemantics(
            child: Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.loadError,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.loadErrorHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(
              onPressed: () => ref.invalidate(dayBundleProvider(query)),
              child: Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big, full-width and labelled: the main action. While the summary plays it
/// turns into a Stop button and says so (no animation, so it never keeps the
/// screen busy).
class ListenButton extends StatelessWidget {
  const ListenButton({
    required this.speaking,
    required this.onPressed,
    super.key,
  });

  final bool speaking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const ValueKey('voice-toggle'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: theme.textTheme.titleMedium,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(32),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(
            speaking ? Icons.stop_circle_outlined : Icons.volume_up,
            size: 30,
          ),
          label: Text(speaking ? l10n.todayStopLong : l10n.todayListenLong),
        ),
        if (speaking)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.graphic_eq,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.todayPlaying,
                    key: const ValueKey('voice-playing'),
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
