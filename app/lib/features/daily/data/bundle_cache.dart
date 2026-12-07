import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Stores raw bundle JSON by `BundleQuery.cacheKey`. Bundles are small, so a
/// key-value store is enough for now; swap in SQLite behind this interface if
/// querying across days is ever needed.
abstract class BundleCache {
  Future<Map<String, dynamic>?> read(String key);
  Future<void> write(String key, Map<String, dynamic> json);

  /// Removes bundles whose date (the key's prefix) is before [date].
  Future<void> pruneBefore(String date);
}

class PrefsBundleCache implements BundleCache {
  PrefsBundleCache(this._prefs);

  static const _prefix = 'bundle:';
  final SharedPreferences _prefs;

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final s = _prefs.getString('$_prefix$key');
    if (s == null) return null;
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } on FormatException {
      await _prefs.remove('$_prefix$key');
      return null;
    }
  }

  @override
  Future<void> write(String key, Map<String, dynamic> json) =>
      _prefs.setString('$_prefix$key', jsonEncode(json));

  @override
  Future<void> pruneBefore(String date) async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      final keyDate = k.substring(_prefix.length).split('|').first;
      if (keyDate.compareTo(date) < 0) await _prefs.remove(k);
    }
  }
}
