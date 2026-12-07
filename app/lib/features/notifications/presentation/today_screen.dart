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
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const ValueKey('voice-toggle'),
                  onPressed: _speaking ? _stop : () => _speak(b),
                  icon: Icon(_speaking ? Icons.stop : Icons.volume_up),
                  label: Text(_speaking ? l10n.todayStop : l10n.todayListen),
                ),
              ),
              if (_voiceMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.voiceUnavailable,
                    key: const ValueKey('voice-missing'),
                  ),
                ),
              const SizedBox(height: 12),
              for (final card in b.cards)
                DailyCardView(card: card, date: b.date, rashi: b.rashi),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.loadError)),
      ),
    );
  }
}
