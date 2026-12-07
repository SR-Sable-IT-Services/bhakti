import 'dart:async';

import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:bhakti/features/notifications/presentation/today_screen.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

const _bundle = DailyBundle(
  audioUrl: 'https://audio.test/a.mp3',
  date: '2026-12-08',
  lang: 'mr',
  rashi: Rashi.mesha,
  location: 'pune',
  cards: [RashiPredictionCard(headline: 'शुभ दिवस', overall: 'सर्व ठीक')],
);

/// Keeps "speaking" until the test finishes it.
class _SlowVoice implements VoiceService {
  final done = Completer<VoiceResult>();
  int stops = 0;

  @override
  Future<VoiceResult> speak(
    String text, {
    required String lang,
    String? audioUrl,
  }) => done.future;

  @override
  Future<void> stop() async => stops++;
}

Future<FakeVoice> pump(
  WidgetTester tester, {
  required bool autoplay,
  VoiceStatus status = VoiceStatus.done,
}) async {
  SharedPreferences.setMockInitialValues({
    'profile': '{"lang":"mr","rashi":"mesha"}',
  });
  final prefs = await SharedPreferences.getInstance();
  final voice = FakeVoice(status);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        voiceServiceProvider.overrideWithValue(voice),
        dayBundleProvider.overrideWith((ref, q) async => _bundle),
      ],
      child: MaterialApp(
        locale: const Locale('mr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TodayScreen(date: '2026-12-08', autoplay: autoplay),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return voice;
}

void main() {
  testWidgets('leaving without speaking does not touch ref in dispose', (
    tester,
  ) async {
    await pump(tester, autoplay: false);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('autoplay speaks the summary once', (tester) async {
    final voice = await pump(tester, autoplay: true);
    expect(voice.spoken, hasLength(1));
    expect(voice.spoken.single, contains('सर्व ठीक'));
    // The server's audio URL is handed to the voice service (which prefers it).
    expect(voice.audioUrls.single, 'https://audio.test/a.mp3');
  });

  testWidgets('no autoplay until the user taps Listen', (tester) async {
    final voice = await pump(tester, autoplay: false);
    expect(voice.spoken, isEmpty);
    await tester.tap(find.byKey(const ValueKey('voice-toggle')));
    await tester.pumpAndSettle();
    expect(voice.spoken, hasLength(1));
  });

  testWidgets('missing Marathi voice shows guidance instead of silence', (
    tester,
  ) async {
    await pump(tester, autoplay: true, status: VoiceStatus.languageMissing);
    expect(find.byKey(const ValueKey('voice-missing')), findsOneWidget);
  });

  testWidgets(
    'Listen is a big labelled button; while playing it says so and offers Stop',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'profile': '{"lang":"mr","rashi":"mesha"}',
      });
      final prefs = await SharedPreferences.getInstance();
      final voice = _SlowVoice();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            voiceServiceProvider.overrideWithValue(voice),
            dayBundleProvider.overrideWith((ref, q) async => _bundle),
          ],
          child: const MaterialApp(
            locale: Locale('mr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TodayScreen(date: '2026-12-08'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final button = find.byKey(const ValueKey('voice-toggle'));
      expect(find.text('आजचे मार्गदर्शन ऐका'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-playing')), findsNothing);
      // At least 56dp tall and nearly the full width.
      final size = tester.getSize(button);
      expect(size.height, greaterThanOrEqualTo(56));
      expect(size.width, greaterThan(300));

      await tester.tap(button);
      await tester.pump();
      expect(find.text('ऐकणे थांबवा'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-playing')), findsOneWidget);

      await tester.tap(button); // Stop
      await tester.pump();
      expect(voice.stops, 1);
      expect(find.text('आजचे मार्गदर्शन ऐका'), findsOneWidget);

      voice.done.complete(
        const VoiceResult(VoiceStatus.done, VoiceSource.device),
      );
      await tester.pumpAndSettle();
    },
  );
}
