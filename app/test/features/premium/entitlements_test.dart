import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/features/premium/entitlements.dart';
import 'package:bhakti/features/premium/premium_gate.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ProviderContainer _container({required bool enforced, bool premium = false}) {
  final c = ProviderContainer(
    overrides: [premiumEnforcedProvider.overrideWithValue(enforced)],
  );
  addTearDown(c.dispose);
  if (premium) c.read(isPremiumProvider.notifier).set(premium: true);
  return c;
}

void main() {
  test('everything is free while enforcement is off (the shipped default)', () {
    expect(
      const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'x').premiumEnforced,
      isFalse,
    );
    final e = _container(enforced: false).read(entitlementsProvider);
    for (final f in Feature.values) {
      expect(e.canUse(f), isTrue, reason: f.name);
    }
  });

  test('with enforcement on, premium features need a subscription', () {
    final locked = _container(enforced: true).read(entitlementsProvider);
    for (final f in premiumFeatures) {
      expect(locked.canUse(f), isFalse, reason: f.name);
    }
    final paid = _container(
      enforced: true,
      premium: true,
    ).read(entitlementsProvider);
    for (final f in Feature.values) {
      expect(paid.canUse(f), isTrue, reason: f.name);
    }
  });

  Future<void> pump(WidgetTester t, ProviderContainer c) => t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: PremiumGate(feature: Feature.muhurat, child: Text('the feature')),
      ),
    ),
  );

  testWidgets('the gate shows the feature, or a calm notice when locked', (
    t,
  ) async {
    await pump(t, _container(enforced: false));
    expect(find.text('the feature'), findsOneWidget);
    await pump(t, _container(enforced: true));
    await t.pump();
    expect(find.text('the feature'), findsNothing);
    expect(find.byKey(const ValueKey('premium-locked')), findsOneWidget);
    await pump(t, _container(enforced: true, premium: true));
    await t.pump();
    expect(find.text('the feature'), findsOneWidget);
  });
}
