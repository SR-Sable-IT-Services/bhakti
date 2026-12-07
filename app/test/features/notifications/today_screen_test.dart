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
}
