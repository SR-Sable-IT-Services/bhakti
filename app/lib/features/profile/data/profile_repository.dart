import 'dart:convert';

import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileRepository {
  const ProfileRepository(this._prefs);

  static const _key = 'profile';
  final SharedPreferences _prefs;

  /// Returns null when there is no (readable) profile.
  UserProfile? load() {
    final s = _prefs.getString(_key);
    if (s == null) return null;
    try {
      return UserProfile.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  Future<void> save(UserProfile p) =>
      _prefs.setString(_key, jsonEncode(p.toJson()));

  /// Removes the profile and every cached bundle.
  Future<void> deleteAll() async {
    await _prefs.remove(_key);
    for (final k in _prefs.getKeys().where(
      (k) => k.startsWith('bundle:') || k.startsWith('calendar:'),
    )) {
      await _prefs.remove(k);
    }
  }
}
