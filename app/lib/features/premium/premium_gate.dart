import 'package:bhakti/features/premium/entitlements.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [child] when [feature] may be used, otherwise a calm notice that it
/// is part of a plan that does not exist yet. (Nothing can be bought today;
/// this only matters once `PREMIUM_ENFORCED` is on.)
class PremiumGate extends ConsumerWidget {
  const PremiumGate({required this.feature, required this.child, super.key});

  final Feature feature;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(entitlementsProvider).canUse(feature)) return child;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 16),
              Text(
                l10n.premiumLockedTitle,
                key: const ValueKey('premium-locked'),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(l10n.premiumLockedBody, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
