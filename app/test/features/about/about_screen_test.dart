import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/about/presentation/about_screen.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<Uri>> _pump(WidgetTester tester, AppConfig config) async {
  final opened = <Uri>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appVersionProvider.overrideWith((_) async => '1.2.3 (4)'),
        linkOpenerProvider.overrideWithValue((uri) async => opened.add(uri)),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AboutScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  testWidgets('shows version, disclaimer, and opens policy and feedback', (
    tester,
  ) async {
    final opened = await _pump(
      tester,
      const AppConfig(
        flavor: Flavor.dev,
        apiBaseUrl: 'http://x',
        privacyPolicyUrl: 'https://example.org/privacy',
        supportEmail: 'help@example.org',
      ),
    );
    expect(find.text('Version 1.2.3 (4)'), findsOneWidget);
    expect(find.textContaining('not medical, legal'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('about-privacy')));
    await tester.tap(find.byKey(const ValueKey('about-feedback')));
    expect(opened.first.toString(), 'https://example.org/privacy');
    expect(opened.last.scheme, 'mailto');
    expect(opened.last.path, 'help@example.org');
  });

  testWidgets('hides policy and feedback rows until configured', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'http://x'),
    );
    expect(find.byKey(const ValueKey('about-privacy')), findsNothing);
    expect(find.byKey(const ValueKey('about-feedback')), findsNothing);
    expect(find.byKey(const ValueKey('about-licenses')), findsOneWidget);
  });
}
