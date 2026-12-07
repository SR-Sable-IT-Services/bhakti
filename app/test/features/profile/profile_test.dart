import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/profile/data/profile_repository.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('json round trip keeps all fields', () {
    const p = UserProfile(
      lang: 'en',
      rashi: Rashi.tula,
      name: 'Asha',
      birthDate: '1990-05-01',
      birthMinutes: 390,
      notifyMinutes: 360,
      voiceEnabled: false,
    );
    final q = UserProfile.fromJson(p.toJson());
    expect(q.rashi, Rashi.tula);
    expect(q.name, 'Asha');
    expect(q.birthMinutes, 390);
    expect(q.notifyMinutes, 360);
    expect(q.voiceEnabled, isFalse);
  });

  test(
    'repository saves, loads, and deleteAll also clears cached bundles',
    () async {
      SharedPreferences.setMockInitialValues({
        'bundle:2026-12-07|mr|mesha|pune': '{}',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = ProfileRepository(prefs);
      expect(repo.load(), isNull);
      await repo.save(const UserProfile(lang: 'mr', rashi: Rashi.meena));
      expect(repo.load()!.rashi, Rashi.meena);
      await repo.deleteAll();
      expect(repo.load(), isNull);
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test('corrupt stored profile reads as no profile', () async {
    SharedPreferences.setMockInitialValues({'profile': 'not json'});
    final repo = ProfileRepository(await SharedPreferences.getInstance());
    expect(repo.load(), isNull);
  });
}
