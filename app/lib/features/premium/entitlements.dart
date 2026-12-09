import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Features that may become part of a paid plan later. Everything is free
/// today: nothing is locked until a build sets `PREMIUM_ENFORCED=true`, and
/// until a purchase flow exists nobody could unlock it, so keep that off.
///
/// The whole free/premium split lives in [premiumFeatures]; to move a feature
/// between tiers, change that one set.
enum Feature { monthlyOutlook, muhurat, familyProfiles }

/// The features a paid plan would unlock when enforcement is on.
const Set<Feature> premiumFeatures = {
  Feature.monthlyOutlook,
  Feature.muhurat,
  Feature.familyProfiles,
};

class Entitlements {
  const Entitlements({required this.enforced, required this.premium});

  /// Whether premium features are actually locked for non-subscribers.
  final bool enforced;

  /// Whether the user has an active subscription (from the purchase flow,
  /// once there is one).
  final bool premium;

  bool canUse(Feature feature) =>
      !enforced || premium || !premiumFeatures.contains(feature);
}

/// Placeholder for the purchase state; the billing integration will set it.
class PremiumState extends Notifier<bool> {
  @override
  bool build() => false;

  // The setter-style method is the whole point of this notifier.
  // ignore: use_setters_to_change_properties
  void set({required bool premium}) => state = premium;
}

final isPremiumProvider = NotifierProvider<PremiumState, bool>(
  PremiumState.new,
);

/// Whether premium features are locked. False unless main.dart overrides it
/// from the build's `PREMIUM_ENFORCED`.
final premiumEnforcedProvider = Provider<bool>((_) => false);

final entitlementsProvider = Provider<Entitlements>(
  (ref) => Entitlements(
    enforced: ref.watch(premiumEnforcedProvider),
    premium: ref.watch(isPremiumProvider),
  ),
);
