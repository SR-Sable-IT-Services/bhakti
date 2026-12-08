import 'package:bhakti/app/app.dart';
import 'package:bhakti/app/text_scale.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:flutter/widgets.dart' show MediaQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show Brightness, Icons, Scaffold, Size, TextScaler, Theme;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

void main() {
  test('scaler multiplies the system setting but stops at 2x', () {
    const none = TextScaler.noScaling;
    expect(const ExtraTextScaler(none, 1.2).scale(10), closeTo(12, 1e-9));
    expect(const ExtraTextScaler(none, 1.4).scale(10), closeTo(14, 1e-9));
    // 1.5x system * 1.4 would be 2.1x: held at 2x.
    expect(
      const ExtraTextScaler(TextScaler.linear(1.5), 1.4).scale(10),
      closeTo(20, 1e-9),
    );
    // A phone already above 2x is left alone.
    expect(
      const ExtraTextScaler(TextScaler.linear(2.5), 1.4).scale(10),
      closeTo(25, 1e-9),
    );
  });

  test('profile keeps the choice and tolerates old data', () {
    const p = UserProfile(
      lang: 'mr',
      rashi: Rashi.mesha,
      textSize: TextSize.large,
    );
    expect(UserProfile.fromJson(p.toJson()).textSize, TextSize.large);
    expect(
      UserProfile.fromJson({'lang': 'mr', 'rashi': 'mesha'}).textSize,
      TextSize.normal,
    );
    expect(
      UserProfile.fromJson({
        'lang': 'mr',
        'rashi': 'mesha',
        'textSize': 'bogus',
      }).textSize,
      TextSize.normal,
    );
  });

  testWidgets('choosing a text size in Settings enlarges the whole app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile': '{"lang":"en","rashi":"karka"}',
    });
    final sp = await SharedPreferences.getInstance();
    tester.view
      ..physicalSize = const Size(800, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        dayBundleProvider.overrideWith(
          (ref, q) async => const DailyBundle(
            date: '2026-12-07',
            lang: 'en',
            rashi: Rashi.karka,
            location: 'pune',
            cards: [],
          ),
        ),
        notificationSchedulerProvider.overrideWithValue(FakeScheduler()),
        appConfigProvider.overrideWithValue(
          const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://api.test'),
        ),
        morningSyncProvider.overrideWithValue(null),
        backgroundSyncProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const BhaktiApp()),
    );
    await tester.pumpAndSettle();

    double scale() =>
        MediaQuery.of(tester.element(find.byType(Scaffold).first)).textScaler
            .scale(10) /
        10;
    expect(scale(), 1);

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Extra large'));
    await tester.pumpAndSettle();

    expect(container.read(profileProvider)!.textSize, TextSize.extraLarge);
    expect(scale(), closeTo(1.4, 1e-9));
    expect(sp.getString('profile'), contains('"textSize":"extraLarge"'));

    // Appearance: forcing dark mode overrides a light phone.
    Brightness theme() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
    expect(theme(), Brightness.light);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(profileProvider)!.appearance, Appearance.dark);
    expect(theme(), Brightness.dark);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(theme(), Brightness.light);
  });
}
