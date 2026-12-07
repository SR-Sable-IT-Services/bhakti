// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appName => 'भक्ती';

  @override
  String get homeTitle => 'आजचा दिवस';

  @override
  String get panchangTitle => 'पंचांग';

  @override
  String get rashiTitle => 'आजचे राशीभविष्य';

  @override
  String get dinviseshTitle => 'दिनविशेष';

  @override
  String tithi(String value) {
    return 'तिथी: $value';
  }

  @override
  String nakshatra(String value) {
    return 'नक्षत्र: $value';
  }

  @override
  String sunriseSunset(String sunrise, String sunset) {
    return 'सूर्योदय $sunrise · सूर्यास्त $sunset';
  }

  @override
  String luckyColour(String value) {
    return 'शुभ रंग: $value';
  }

  @override
  String luckyNumber(String value) {
    return 'शुभ अंक: $value';
  }

  @override
  String caution(String value) {
    return 'सावधानता: $value';
  }

  @override
  String get loadError => 'माहिती मिळाली नाही. इंटरनेट तपासा.';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';
}
