// Renders the real app against a live backend and saves PNGs for the store listing.
// Opt-in: skipped unless BHAKTI_API and SCREENSHOT_DIR are set, e.g.
//   BHAKTI_API=http://localhost:8787 SCREENSHOT_DIR=../docs/store/screenshots \
//     FONT_DIR=/path/to/fonts flutter test test/screenshots
// FONT_DIR holds Combined-Regular.ttf and Combined-Bold.ttf: Noto Sans merged with Noto Sans
// Devanagari (fontTools: `python3 -m fontTools.merge NotoSans-Regular.ttf
// NotoSansDevanagari-Regular.ttf`), loaded as Roboto so text is not the test's placeholder font.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/router.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

/// flutter_test swaps in a client that answers every request with HTTP 400; the base class
/// creates a real one.
class _RealHttp extends HttpOverrides;

Future<void> _loadFonts(String dir) async {
  final loader = FontLoader('Roboto');
  for (final f in ['Combined-Regular.ttf', 'Combined-Bold.ttf']) {
    final bytes = File('$dir/$f').readAsBytesSync();
    loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
  }
  await loader.load();
  // The app's own Devanagari family (bundled in assets/fonts), loaded from the same files.
  final app = FontLoader('NotoSansDevanagari');
  for (final f in [
    'NotoSansDevanagari-Regular.ttf',
    'NotoSansDevanagari-Bold.ttf',
  ]) {
    final bytes = File('assets/fonts/$f').readAsBytesSync();
    app.addFont(Future.syncValue(ByteData.sublistView(bytes)));
  }
  await app.load();
  // Flutter's icon font, so icons are not drawn as empty boxes in the PNGs.
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.syncValue(
        ByteData.sublistView(
          File(
            '${Platform.environment['FLUTTER_ROOT'] ?? '/root/fl/flutter'}'
            '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
}

void main() {
  final api = Platform.environment['BHAKTI_API'];
  final out = Platform.environment['SCREENSHOT_DIR'];
  final fonts = Platform.environment['FONT_DIR'];
  final skip = api == null || out == null || fonts == null;

  const shots = <(String, String, String, double)>[
    // (language, route, file, scroll offset in logical px)
    ('mr', '/', '01-home', 0),
    ('mr', '/today', '02-your-day', 0),
    ('mr', '/today', '02b-your-day-more', 520),
    ('mr', '/today', '02c-panchang', 1560),
    ('mr', '/calendar', '03-calendar', 0),
    ('en', '/', '04-home-en', 0),
    ('en', '/today', '05-your-day-en', 0),
    ('en', '/today', '05b-your-day-more-en', 520),
    ('en', '/today', '05c-panchang-en', 1560),
    ('en', '/settings', '06-settings-en', 0),
  ];

  for (final (lang, route, name, scroll) in shots) {
    testWidgets('$name ($lang $route)', (tester) async {
      final realClient = HttpOverrides.runWithHttpOverrides(
        HttpClient.new,
        _RealHttp(),
      );
      await _loadFonts(fonts!);
      SharedPreferences.setMockInitialValues({
        'profile':
            '{"lang":"$lang","rashi":"karka","name":"Asha","city":"pune"}',
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view
        ..physicalSize = const Size(1080, 2160)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
            voiceServiceProvider.overrideWithValue(FakeVoice()),
            morningSyncProvider.overrideWithValue(null),
            backgroundSyncProvider.overrideWithValue(null),
            dioProvider.overrideWithValue(
              Dio(BaseOptions(baseUrl: api!))
                ..httpClientAdapter = IOHttpClientAdapter(
                  createHttpClient: () => realClient,
                ),
            ),
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
            appConfigProvider.overrideWithValue(
              AppConfig(flavor: Flavor.dev, apiBaseUrl: api),
            ),
          ],
          child: RepaintBoundary(key: key, child: const BhaktiApp()),
        ),
      );
      await tester.pump();
      if (route != '/') {
        final container = ProviderScope.containerOf(
          tester.element(find.byType(BhaktiApp)),
        );
        container.read(routerProvider).go(route);
        await tester.pump();
      }
      // Real network: wait outside the fake clock, then let the UI catch up.
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(seconds: 1));
      if (scroll > 0) {
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(scroll);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 3);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(out!).createSync(recursive: true);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
      // Let the HTTP client's keep-alive timers (on the fake clock) expire.
      realClient.close(force: true);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    }, skip: skip);
  }
}
