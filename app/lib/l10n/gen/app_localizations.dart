import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('mr'),
  ];

  /// No description provided for @appName.
  ///
  /// In mr, this message translates to:
  /// **'भक्ती'**
  String get appName;

  /// No description provided for @homeTitle.
  ///
  /// In mr, this message translates to:
  /// **'आजचा दिवस'**
  String get homeTitle;

  /// No description provided for @panchangTitle.
  ///
  /// In mr, this message translates to:
  /// **'पंचांग'**
  String get panchangTitle;

  /// No description provided for @rashiTitle.
  ///
  /// In mr, this message translates to:
  /// **'आजचे राशीभविष्य'**
  String get rashiTitle;

  /// No description provided for @dinviseshTitle.
  ///
  /// In mr, this message translates to:
  /// **'दिनविशेष'**
  String get dinviseshTitle;

  /// No description provided for @tithi.
  ///
  /// In mr, this message translates to:
  /// **'तिथी: {value}'**
  String tithi(String value);

  /// No description provided for @nakshatra.
  ///
  /// In mr, this message translates to:
  /// **'नक्षत्र: {value}'**
  String nakshatra(String value);

  /// No description provided for @sunriseSunset.
  ///
  /// In mr, this message translates to:
  /// **'सूर्योदय {sunrise} · सूर्यास्त {sunset}'**
  String sunriseSunset(String sunrise, String sunset);

  /// No description provided for @luckyColour.
  ///
  /// In mr, this message translates to:
  /// **'शुभ रंग: {value}'**
  String luckyColour(String value);

  /// No description provided for @luckyNumber.
  ///
  /// In mr, this message translates to:
  /// **'शुभ अंक: {value}'**
  String luckyNumber(String value);

  /// No description provided for @caution.
  ///
  /// In mr, this message translates to:
  /// **'सावधानता: {value}'**
  String caution(String value);

  /// No description provided for @loadError.
  ///
  /// In mr, this message translates to:
  /// **'माहिती मिळाली नाही. इंटरनेट तपासा.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In mr, this message translates to:
  /// **'पुन्हा प्रयत्न करा'**
  String get retry;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
