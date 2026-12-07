import 'dart:convert';
import 'dart:io';

import 'package:bhakti/features/location/domain/city.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('city list matches backend/panchang/locations.json', () {
    final file = File('../backend/panchang/locations.json');
    final json = (jsonDecode(file.readAsStringSync()) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(
      [for (final c in cities) (c.key, c.mr, c.en)],
      [for (final j in json) (j['key'], j['mr'], j['en'])],
    );
  });

  test('cityByKey falls back to the first city', () {
    expect(cityByKey('kolhapur').en, 'Kolhapur');
    expect(cityByKey('nowhere').key, cities.first.key);
  });
}
