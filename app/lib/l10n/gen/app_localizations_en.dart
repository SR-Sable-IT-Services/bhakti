// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Bhakti';

  @override
  String get homeTitle => 'Your Day';

  @override
  String get panchangTitle => 'Panchang';

  @override
  String get rashiTitle => 'Today\'s forecast';

  @override
  String get dinviseshTitle => 'Dinvishesh';

  @override
  String tithi(String value) {
    return 'Tithi: $value';
  }

  @override
  String nakshatra(String value) {
    return 'Nakshatra: $value';
  }

  @override
  String sunriseSunset(String sunrise, String sunset) {
    return 'Sunrise $sunrise · Sunset $sunset';
  }

  @override
  String luckyColour(String value) {
    return 'Lucky colour: $value';
  }

  @override
  String luckyNumber(String value) {
    return 'Lucky number: $value';
  }

  @override
  String caution(String value) {
    return 'Caution: $value';
  }

  @override
  String get loadError =>
      'Couldn\'t load today\'s content. Check your connection.';

  @override
  String get retry => 'Try again';
}
