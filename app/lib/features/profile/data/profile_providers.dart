import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/profile/data/profile_repository.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(sharedPreferencesProvider)),
);

/// The signed-off profile, or null before onboarding is finished.
final profileProvider = NotifierProvider<ProfileController, UserProfile?>(
  ProfileController.new,
);

class ProfileController extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => ref.read(profileRepositoryProvider).load();

  Future<void> save(UserProfile profile) async {
    await ref.read(profileRepositoryProvider).save(profile);
    state = profile;
  }

  Future<void> deleteAll() async {
    await ref.read(profileRepositoryProvider).deleteAll();
    await ref.read(telemetryConsentProvider.notifier).set(enabled: false);
    state = null;
  }
}
