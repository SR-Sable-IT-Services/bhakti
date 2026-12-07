// Guards the two translations against drifting apart: same keys, same
// placeholders, and Marathi that is actually Marathi.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _strings(String file) {
  final json = jsonDecode(
    File('lib/l10n/$file').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
}

final _devanagari = RegExp('[\u0900-\u097F]');
final _placeholder = RegExp(r'\{(\w+)');

List<String> _placeholders(String s) =>
    _placeholder.allMatches(s).map((m) => m.group(1)!).toList()..sort();

void main() {
  final en = _strings('app_en.arb');
  final mr = _strings('app_mr.arb');

  // Strings that are legitimately the same, or Latin, in both languages
  // (placeholders only, language names, example addresses).
  const sameOrLatinInMarathi = {
    'dinviseshItem',
    'dinviseshItemNoYear',
    'languageEnglish',
    'notifTitleSpecial',
    'devServerHint',
  };

  test('both languages define the same keys', () {
    expect(mr.keys.toSet().difference(en.keys.toSet()), isEmpty);
    expect(en.keys.toSet().difference(mr.keys.toSet()), isEmpty);
  });

  test('placeholders match between languages', () {
    for (final k in en.keys) {
      expect(_placeholders(mr[k]!), _placeholders(en[k]!), reason: k);
    }
  });

  test('Marathi strings are Devanagari unless allow-listed', () {
    for (final k in mr.keys.where((k) => !sameOrLatinInMarathi.contains(k))) {
      expect(_devanagari.hasMatch(mr[k]!), isTrue, reason: '$k is not Marathi');
    }
  });

  test('English strings contain no Devanagari except the language name', () {
    for (final k in en.keys.where((k) => k != 'languageMarathi')) {
      expect(_devanagari.hasMatch(en[k]!), isFalse, reason: k);
    }
  });
}
