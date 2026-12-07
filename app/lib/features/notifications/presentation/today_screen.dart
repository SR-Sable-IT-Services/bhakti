import 'dart:async';

import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opened from the morning notification: the day's cards plus a spoken
/// summary, played automatically when the notification asked for it.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({required this.date, this.autoplay = false, super.key});

  final String date;
  final bool autoplay;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  bool _speaking = false;
  bool _voiceMissing = false;
  bool _autoplayed = false;

  // Read up front: a lazy read first happening in dispose() would use `ref`
  // while the element is being unmounted (a StateError when the user leaves
  // the screen without ever having used the voice).
  late final VoiceService _voice;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(voiceServiceProvider);
  }

  @override
  void dispose() {
    unawaited(_voice.stop());
    super.dispose();
  }

  Future<void> _speak(DailyBundle b) async {
    final profile = ref.read(profileProvider);
    if (profile == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _speaking = true;
      _voiceMissing = false;
    });
    final result = await _voice.speak(
      voiceScript(l10n, b, name: profile.name),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final base = ref.watch(bundleQueryProvider);
    final bundle = ref.watch(dayBundleProvider(base.onDate(widget.date)));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: bundle.when(
        data: (b) {
          if (widget.autoplay && !_autoplayed) {
            _autoplayed = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) unawaited(_speak(b));
            });
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: dayWidgets(
              b,
              afterHero: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ListenButton(
                      speaking: _speaking,
                      onPressed: _speaking ? _stop : () => _speak(b),
                    ),
                    if (_voiceMissing)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.voiceUnavailable,
                          key: const ValueKey('voice-missing'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.loadError)),
      ),
    );
  }
}

/// Big, full-width and labelled: the main action of this screen. While the
/// summary plays it turns into a Stop button and says so (no animation, so it
/// never keeps the screen busy).
class _ListenButton extends StatelessWidget {
  const _ListenButton({required this.speaking, required this.onPressed});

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
