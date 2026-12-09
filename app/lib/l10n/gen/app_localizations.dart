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

  /// No description provided for @streakDays.
  ///
  /// In mr, this message translates to:
  /// **'भक्तीसोबत सलग {count} दिवस'**
  String streakDays(int count);

  /// No description provided for @muhuratTitle.
  ///
  /// In mr, this message translates to:
  /// **'मुहूर्त शोधक'**
  String get muhuratTitle;

  /// No description provided for @muhuratVenture.
  ///
  /// In mr, this message translates to:
  /// **'नवीन उपक्रम'**
  String get muhuratVenture;

  /// No description provided for @muhuratVehicle.
  ///
  /// In mr, this message translates to:
  /// **'वाहन'**
  String get muhuratVehicle;

  /// No description provided for @muhuratHome.
  ///
  /// In mr, this message translates to:
  /// **'नवीन घर'**
  String get muhuratHome;

  /// No description provided for @muhuratEducation.
  ///
  /// In mr, this message translates to:
  /// **'शिक्षणारंभ'**
  String get muhuratEducation;

  /// No description provided for @muhuratGoodOnly.
  ///
  /// In mr, this message translates to:
  /// **'फक्त शुभ दिवस दाखवा'**
  String get muhuratGoodOnly;

  /// No description provided for @muhuratNoDays.
  ///
  /// In mr, this message translates to:
  /// **'पुढील ३० दिवसांत स्पष्टपणे शुभ दिवस नाही. सर्व दिवस पाहण्यासाठी स्विच बंद करा.'**
  String get muhuratNoDays;

  /// No description provided for @muhuratLoadError.
  ///
  /// In mr, this message translates to:
  /// **'मुहूर्त लोड करता आला नाही. कनेक्शन तपासा.'**
  String get muhuratLoadError;

  /// No description provided for @muhuratRatingGood.
  ///
  /// In mr, this message translates to:
  /// **'शुभ'**
  String get muhuratRatingGood;

  /// No description provided for @muhuratRatingFair.
  ///
  /// In mr, this message translates to:
  /// **'मध्यम'**
  String get muhuratRatingFair;

  /// No description provided for @muhuratRatingAvoid.
  ///
  /// In mr, this message translates to:
  /// **'टाळावा'**
  String get muhuratRatingAvoid;

  /// No description provided for @muhuratBestTime.
  ///
  /// In mr, this message translates to:
  /// **'चांगली वेळ: {time}'**
  String muhuratBestTime(String time);

  /// No description provided for @muhuratAvoidTimes.
  ///
  /// In mr, this message translates to:
  /// **'टाळा (राहुकाळ, यमगंड, गुलिक): {times}'**
  String muhuratAvoidTimes(String times);

  /// No description provided for @sectionFamily.
  ///
  /// In mr, this message translates to:
  /// **'कुटुंब आणि मित्र'**
  String get sectionFamily;

  /// No description provided for @familyHint.
  ///
  /// In mr, this message translates to:
  /// **'६ व्यक्तींपर्यंत जोडा, म्हणजे मुख्य स्क्रीनवर त्यांचे राशीभविष्य पाहता येईल. फक्त या फोनवर साठवले जाते.'**
  String get familyHint;

  /// No description provided for @familyAdd.
  ///
  /// In mr, this message translates to:
  /// **'व्यक्ती जोडा'**
  String get familyAdd;

  /// No description provided for @familyNameLabel.
  ///
  /// In mr, this message translates to:
  /// **'नाव'**
  String get familyNameLabel;

  /// No description provided for @familyRemove.
  ///
  /// In mr, this message translates to:
  /// **'{name} काढा'**
  String familyRemove(String name);

  /// No description provided for @personMe.
  ///
  /// In mr, this message translates to:
  /// **'मी'**
  String get personMe;

  /// No description provided for @premiumLockedTitle.
  ///
  /// In mr, this message translates to:
  /// **'हे अद्याप उपलब्ध नसलेल्या योजनेचा भाग आहे'**
  String get premiumLockedTitle;

  /// No description provided for @premiumLockedBody.
  ///
  /// In mr, this message translates to:
  /// **'सध्या भक्तीमधील सर्व काही मोफत आहे. हे बदलण्यापूर्वी आम्ही तुम्हाला कळवू.'**
  String get premiumLockedBody;

  /// No description provided for @speakingNotificationTitle.
  ///
  /// In mr, this message translates to:
  /// **'सकाळची माहिती वाचली जात आहे'**
  String get speakingNotificationTitle;

  /// No description provided for @speakModeLabel.
  ///
  /// In mr, this message translates to:
  /// **'आवाज कसा सुरू होईल'**
  String get speakModeLabel;

  /// No description provided for @speakModeTap.
  ///
  /// In mr, this message translates to:
  /// **'मी टॅप केल्यावर'**
  String get speakModeTap;

  /// No description provided for @speakModeAtTime.
  ///
  /// In mr, this message translates to:
  /// **'ठरलेल्या वेळी'**
  String get speakModeAtTime;

  /// No description provided for @speakModeOnUnlock.
  ///
  /// In mr, this message translates to:
  /// **'मी अनलॉक केल्यावर'**
  String get speakModeOnUnlock;

  /// No description provided for @speakModeTapHelp.
  ///
  /// In mr, this message translates to:
  /// **'ठरलेल्या वेळी नोटिफिकेशन येते; ते उघडल्यावर आवाज सुरू होतो.'**
  String get speakModeTapHelp;

  /// No description provided for @speakModeAtTimeHelp.
  ///
  /// In mr, this message translates to:
  /// **'ठरलेल्या वेळी फोन आपोआप वाचून दाखवतो. आवाज वाढवून ठेवा; भाषेचा आवाज (व्हॉइस) इन्स्टॉल नसल्यास तो शांत राहील.'**
  String get speakModeAtTimeHelp;

  /// No description provided for @speakModeOnUnlockHelp.
  ///
  /// In mr, this message translates to:
  /// **'ठरलेल्या वेळेनंतर त्या दिवशी तुम्ही पहिल्यांदा फोन अनलॉक केल्यावर फोन वाचून दाखवतो (फोन वापरात असेल तर लगेच).'**
  String get speakModeOnUnlockHelp;

  /// No description provided for @dinviseshTitle.
  ///
  /// In mr, this message translates to:
  /// **'दिनविशेष'**
  String get dinviseshTitle;

  /// No description provided for @devotionTitleFor.
  ///
  /// In mr, this message translates to:
  /// **'आजची उपासना: {deity}'**
  String devotionTitleFor(String deity);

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

  /// No description provided for @rashi_mesha.
  ///
  /// In mr, this message translates to:
  /// **'मेष'**
  String get rashi_mesha;

  /// No description provided for @rashi_vrishabha.
  ///
  /// In mr, this message translates to:
  /// **'वृषभ'**
  String get rashi_vrishabha;

  /// No description provided for @rashi_mithuna.
  ///
  /// In mr, this message translates to:
  /// **'मिथुन'**
  String get rashi_mithuna;

  /// No description provided for @rashi_karka.
  ///
  /// In mr, this message translates to:
  /// **'कर्क'**
  String get rashi_karka;

  /// No description provided for @rashi_simha.
  ///
  /// In mr, this message translates to:
  /// **'सिंह'**
  String get rashi_simha;

  /// No description provided for @rashi_kanya.
  ///
  /// In mr, this message translates to:
  /// **'कन्या'**
  String get rashi_kanya;

  /// No description provided for @rashi_tula.
  ///
  /// In mr, this message translates to:
  /// **'तूळ'**
  String get rashi_tula;

  /// No description provided for @rashi_vrishchika.
  ///
  /// In mr, this message translates to:
  /// **'वृश्चिक'**
  String get rashi_vrishchika;

  /// No description provided for @rashi_dhanu.
  ///
  /// In mr, this message translates to:
  /// **'धनु'**
  String get rashi_dhanu;

  /// No description provided for @rashi_makara.
  ///
  /// In mr, this message translates to:
  /// **'मकर'**
  String get rashi_makara;

  /// No description provided for @rashi_kumbha.
  ///
  /// In mr, this message translates to:
  /// **'कुंभ'**
  String get rashi_kumbha;

  /// No description provided for @rashi_meena.
  ///
  /// In mr, this message translates to:
  /// **'मीन'**
  String get rashi_meena;

  /// No description provided for @welcomeTitle.
  ///
  /// In mr, this message translates to:
  /// **'स्वागत आहे'**
  String get welcomeTitle;

  /// No description provided for @chooseLanguage.
  ///
  /// In mr, this message translates to:
  /// **'भाषा निवडा'**
  String get chooseLanguage;

  /// No description provided for @languageMarathi.
  ///
  /// In mr, this message translates to:
  /// **'मराठी'**
  String get languageMarathi;

  /// No description provided for @languageEnglish.
  ///
  /// In mr, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @nameLabel.
  ///
  /// In mr, this message translates to:
  /// **'तुमचे नाव (ऐच्छिक)'**
  String get nameLabel;

  /// No description provided for @next.
  ///
  /// In mr, this message translates to:
  /// **'पुढे'**
  String get next;

  /// No description provided for @back.
  ///
  /// In mr, this message translates to:
  /// **'मागे'**
  String get back;

  /// No description provided for @finish.
  ///
  /// In mr, this message translates to:
  /// **'सुरू करा'**
  String get finish;

  /// No description provided for @rashiStepTitle.
  ///
  /// In mr, this message translates to:
  /// **'तुमची रास'**
  String get rashiStepTitle;

  /// No description provided for @iKnowMyRashi.
  ///
  /// In mr, this message translates to:
  /// **'मला माझी रास माहीत आहे'**
  String get iKnowMyRashi;

  /// No description provided for @findMyRashi.
  ///
  /// In mr, this message translates to:
  /// **'जन्मतपशीलावरून शोधा'**
  String get findMyRashi;

  /// No description provided for @birthDate.
  ///
  /// In mr, this message translates to:
  /// **'जन्मतारीख'**
  String get birthDate;

  /// No description provided for @birthTime.
  ///
  /// In mr, this message translates to:
  /// **'जन्मवेळ'**
  String get birthTime;

  /// No description provided for @pickDate.
  ///
  /// In mr, this message translates to:
  /// **'तारीख निवडा'**
  String get pickDate;

  /// No description provided for @pickTime.
  ///
  /// In mr, this message translates to:
  /// **'वेळ निवडा'**
  String get pickTime;

  /// No description provided for @dontKnowTime.
  ///
  /// In mr, this message translates to:
  /// **'जन्मवेळ माहीत नाही'**
  String get dontKnowTime;

  /// No description provided for @findRashi.
  ///
  /// In mr, this message translates to:
  /// **'रास शोधा'**
  String get findRashi;

  /// No description provided for @rashiResult.
  ///
  /// In mr, this message translates to:
  /// **'तुमची रास: {rashi}'**
  String rashiResult(String rashi);

  /// No description provided for @rashiEither.
  ///
  /// In mr, this message translates to:
  /// **'जन्मवेळेनुसार तुमची रास {a} किंवा {b} असू शकते. कृपया निवडा.'**
  String rashiEither(String a, String b);

  /// No description provided for @rashiBorderline.
  ///
  /// In mr, this message translates to:
  /// **'जन्मवेळ राशीबदलाच्या जवळ आहे. कृपया तुमच्या कुंडलीतून खात्री करा.'**
  String get rashiBorderline;

  /// No description provided for @rashiApprox.
  ///
  /// In mr, this message translates to:
  /// **'अंदाजे गणना (भारतीय प्रमाणवेळ गृहीत). रास माहीत असल्यास ती थेट निवडा.'**
  String get rashiApprox;

  /// No description provided for @rashiRequired.
  ///
  /// In mr, this message translates to:
  /// **'पुढे जाण्यासाठी रास निवडा'**
  String get rashiRequired;

  /// No description provided for @notifyStepTitle.
  ///
  /// In mr, this message translates to:
  /// **'सकाळची सूचना'**
  String get notifyStepTitle;

  /// No description provided for @notifyTime.
  ///
  /// In mr, this message translates to:
  /// **'सूचनेची वेळ'**
  String get notifyTime;

  /// No description provided for @voiceMessage.
  ///
  /// In mr, this message translates to:
  /// **'आवाजात सारांश ऐका'**
  String get voiceMessage;

  /// No description provided for @settingsTitle.
  ///
  /// In mr, this message translates to:
  /// **'सेटिंग्ज'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In mr, this message translates to:
  /// **'भाषा'**
  String get settingsLanguage;

  /// No description provided for @settingsRashi.
  ///
  /// In mr, this message translates to:
  /// **'रास'**
  String get settingsRashi;

  /// No description provided for @settingsName.
  ///
  /// In mr, this message translates to:
  /// **'नाव'**
  String get settingsName;

  /// No description provided for @deleteData.
  ///
  /// In mr, this message translates to:
  /// **'माझा डेटा हटवा'**
  String get deleteData;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In mr, this message translates to:
  /// **'सर्व डेटा हटवायचा?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In mr, this message translates to:
  /// **'तुमची रास आणि सेटिंग्ज या फोनवरून हटवली जातील.'**
  String get deleteConfirmBody;

  /// No description provided for @cancel.
  ///
  /// In mr, this message translates to:
  /// **'रद्द करा'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In mr, this message translates to:
  /// **'जतन करा'**
  String get save;

  /// No description provided for @greeting.
  ///
  /// In mr, this message translates to:
  /// **'नमस्कार, {name}'**
  String greeting(String name);

  /// No description provided for @tithiEnds.
  ///
  /// In mr, this message translates to:
  /// **'{time} पर्यंत'**
  String tithiEnds(String time);

  /// No description provided for @tithiEndsTomorrow.
  ///
  /// In mr, this message translates to:
  /// **'उद्या {time} पर्यंत'**
  String tithiEndsTomorrow(String time);

  /// No description provided for @yogaKarana.
  ///
  /// In mr, this message translates to:
  /// **'योग: {yoga} · करण: {karana}'**
  String yogaKarana(String yoga, String karana);

  /// No description provided for @lunarMonth.
  ///
  /// In mr, this message translates to:
  /// **'मास: {value}'**
  String lunarMonth(String value);

  /// No description provided for @rahukaal.
  ///
  /// In mr, this message translates to:
  /// **'राहूकाळ: {value}'**
  String rahukaal(String value);

  /// No description provided for @paksha_shukla.
  ///
  /// In mr, this message translates to:
  /// **'शुक्ल पक्ष'**
  String get paksha_shukla;

  /// No description provided for @paksha_krishna.
  ///
  /// In mr, this message translates to:
  /// **'कृष्ण पक्ष'**
  String get paksha_krishna;

  /// No description provided for @settingsCity.
  ///
  /// In mr, this message translates to:
  /// **'शहर'**
  String get settingsCity;

  /// No description provided for @cityLabel.
  ///
  /// In mr, this message translates to:
  /// **'शहर (पंचांगासाठी)'**
  String get cityLabel;

  /// No description provided for @rashiTitleFor.
  ///
  /// In mr, this message translates to:
  /// **'आजचे राशीभविष्य: {rashi}'**
  String rashiTitleFor(String rashi);

  /// No description provided for @forecastCareer.
  ///
  /// In mr, this message translates to:
  /// **'कामकाज: {value}'**
  String forecastCareer(String value);

  /// No description provided for @forecastMoney.
  ///
  /// In mr, this message translates to:
  /// **'आर्थिक: {value}'**
  String forecastMoney(String value);

  /// No description provided for @forecastHealth.
  ///
  /// In mr, this message translates to:
  /// **'आरोग्य: {value}'**
  String forecastHealth(String value);

  /// No description provided for @forecastRelations.
  ///
  /// In mr, this message translates to:
  /// **'नातेसंबंध: {value}'**
  String forecastRelations(String value);

  /// No description provided for @forecastDisclaimer.
  ///
  /// In mr, this message translates to:
  /// **'हे मार्गदर्शन केवळ सामान्य स्वरूपाचे आहे; निश्चित भाकित नाही.'**
  String get forecastDisclaimer;

  /// No description provided for @kindEvent.
  ///
  /// In mr, this message translates to:
  /// **'घटना'**
  String get kindEvent;

  /// No description provided for @kindBirth.
  ///
  /// In mr, this message translates to:
  /// **'जन्म'**
  String get kindBirth;

  /// No description provided for @kindDeath.
  ///
  /// In mr, this message translates to:
  /// **'निधन'**
  String get kindDeath;

  /// No description provided for @kindFestival.
  ///
  /// In mr, this message translates to:
  /// **'विशेष'**
  String get kindFestival;

  /// No description provided for @dinviseshItem.
  ///
  /// In mr, this message translates to:
  /// **'{kind} · {year}: {text}'**
  String dinviseshItem(String kind, String year, String text);

  /// No description provided for @dinviseshItemNoYear.
  ///
  /// In mr, this message translates to:
  /// **'{kind}: {text}'**
  String dinviseshItemNoYear(String kind, String text);

  /// No description provided for @dinviseshSource.
  ///
  /// In mr, this message translates to:
  /// **'स्रोत: {name} (CC BY-SA 4.0)'**
  String dinviseshSource(String name);

  /// No description provided for @notifChannelName.
  ///
  /// In mr, this message translates to:
  /// **'सकाळची माहिती'**
  String get notifChannelName;

  /// No description provided for @notifChannelDesc.
  ///
  /// In mr, this message translates to:
  /// **'दररोज सकाळी पंचांग आणि राशीभविष्य'**
  String get notifChannelDesc;

  /// No description provided for @voiceGreetingNamed.
  ///
  /// In mr, this message translates to:
  /// **'शुभ प्रभात, {name}.'**
  String voiceGreetingNamed(String name);

  /// No description provided for @voiceGreeting.
  ///
  /// In mr, this message translates to:
  /// **'शुभ प्रभात.'**
  String get voiceGreeting;

  /// No description provided for @voiceTithi.
  ///
  /// In mr, this message translates to:
  /// **'आज {paksha}, {tithi}, {nakshatra} नक्षत्र.'**
  String voiceTithi(String paksha, String tithi, String nakshatra);

  /// No description provided for @voiceSpecials.
  ///
  /// In mr, this message translates to:
  /// **'आजचे विशेष: {names}.'**
  String voiceSpecials(String names);

  /// No description provided for @voiceDinvishesh.
  ///
  /// In mr, this message translates to:
  /// **'दिनविशेष: {text}'**
  String voiceDinvishesh(String text);

  /// No description provided for @todayListen.
  ///
  /// In mr, this message translates to:
  /// **'ऐका'**
  String get todayListen;

  /// No description provided for @todayStop.
  ///
  /// In mr, this message translates to:
  /// **'थांबवा'**
  String get todayStop;

  /// No description provided for @voiceUnavailable.
  ///
  /// In mr, this message translates to:
  /// **'या फोनवर मराठी आवाज उपलब्ध नाही. फोनच्या टेक्स्ट-टू-स्पीच सेटिंग्जमध्ये मराठी आवाज डाउनलोड करा.'**
  String get voiceUnavailable;

  /// No description provided for @notificationsSection.
  ///
  /// In mr, this message translates to:
  /// **'सकाळची सूचना'**
  String get notificationsSection;

  /// No description provided for @notificationsDenied.
  ///
  /// In mr, this message translates to:
  /// **'सूचना बंद आहेत. सकाळची माहिती मिळण्यासाठी त्या सुरू करा.'**
  String get notificationsDenied;

  /// No description provided for @exactAlarmsNeeded.
  ///
  /// In mr, this message translates to:
  /// **'निवडलेल्या वेळेवर नेमके दिवसाचे वाचन ऐकण्यासाठी या अ‍ॅपला \"अलार्म आणि रिमाइंडर\" परवानगी द्या.'**
  String get exactAlarmsNeeded;

  /// No description provided for @allowExactAlarms.
  ///
  /// In mr, this message translates to:
  /// **'अचूक वेळेची परवानगी द्या'**
  String get allowExactAlarms;

  /// No description provided for @sectionPersonal.
  ///
  /// In mr, this message translates to:
  /// **'तुमच्याबद्दल'**
  String get sectionPersonal;

  /// No description provided for @sectionReminders.
  ///
  /// In mr, this message translates to:
  /// **'आठवणी'**
  String get sectionReminders;

  /// No description provided for @sectionPrivacy.
  ///
  /// In mr, this message translates to:
  /// **'गोपनीयता आणि माहिती'**
  String get sectionPrivacy;

  /// No description provided for @sendTestNotification.
  ///
  /// In mr, this message translates to:
  /// **'चाचणी सूचना पाठवा'**
  String get sendTestNotification;

  /// No description provided for @testNotificationTitle.
  ///
  /// In mr, this message translates to:
  /// **'चाचणी सूचना'**
  String get testNotificationTitle;

  /// No description provided for @testNotificationBody.
  ///
  /// In mr, this message translates to:
  /// **'तुमची सकाळची सूचना अशी दिसेल. ऐकण्यासाठी टॅप करा.'**
  String get testNotificationBody;

  /// No description provided for @legendFestival.
  ///
  /// In mr, this message translates to:
  /// **'सण'**
  String get legendFestival;

  /// No description provided for @legendVrat.
  ///
  /// In mr, this message translates to:
  /// **'व्रत'**
  String get legendVrat;

  /// No description provided for @loadErrorHint.
  ///
  /// In mr, this message translates to:
  /// **'इंटरनेट मिळताच दिवसाची माहिती दिसेल.'**
  String get loadErrorHint;

  /// No description provided for @onboardingStep.
  ///
  /// In mr, this message translates to:
  /// **'पायरी {n} / {total}'**
  String onboardingStep(int n, int total);

  /// No description provided for @shareDay.
  ///
  /// In mr, this message translates to:
  /// **'हा दिवस शेअर करा'**
  String get shareDay;

  /// No description provided for @weekScreenTitle.
  ///
  /// In mr, this message translates to:
  /// **'हा आठवडा'**
  String get weekScreenTitle;

  /// No description provided for @prevWeek.
  ///
  /// In mr, this message translates to:
  /// **'मागील आठवडा'**
  String get prevWeek;

  /// No description provided for @nextWeek.
  ///
  /// In mr, this message translates to:
  /// **'पुढील आठवडा'**
  String get nextWeek;

  /// No description provided for @noWeeklyYet.
  ///
  /// In mr, this message translates to:
  /// **'या आठवड्याचे भविष्य अजून तयार नाही. थोड्या वेळाने पुन्हा पाहा.'**
  String get noWeeklyYet;

  /// No description provided for @openSystemSettings.
  ///
  /// In mr, this message translates to:
  /// **'फोनच्या सेटिंग्ज उघडा'**
  String get openSystemSettings;

  /// No description provided for @batteryTips.
  ///
  /// In mr, this message translates to:
  /// **'काही फोनमध्ये बॅटरी बचतीमुळे सूचना उशिरा येऊ शकतात. असे झाल्यास या अ‍ॅपसाठी बॅटरी निर्बंध काढा.'**
  String get batteryTips;

  /// No description provided for @notifTitleSpecial.
  ///
  /// In mr, this message translates to:
  /// **'{special} · {tithi}'**
  String notifTitleSpecial(String special, String tithi);

  /// No description provided for @telemetryConsentTitle.
  ///
  /// In mr, this message translates to:
  /// **'अ‍ॅप सुधारण्यासाठी मदत करा'**
  String get telemetryConsentTitle;

  /// No description provided for @telemetryConsentBody.
  ///
  /// In mr, this message translates to:
  /// **'क्रॅश अहवाल आणि अनामिक वापराची माहिती पाठवा. तुमचे नाव, जन्मतपशील, रास किंवा शहर कधीही पाठवले जात नाही. केव्हाही बंद करता येते.'**
  String get telemetryConsentBody;

  /// No description provided for @yamaganda.
  ///
  /// In mr, this message translates to:
  /// **'यमगंड: {value}'**
  String yamaganda(String value);

  /// No description provided for @gulika.
  ///
  /// In mr, this message translates to:
  /// **'गुलिक काळ: {value}'**
  String gulika(String value);

  /// No description provided for @abhijit.
  ///
  /// In mr, this message translates to:
  /// **'अभिजित मुहूर्त: {value}'**
  String abhijit(String value);

  /// No description provided for @brahmaMuhurta.
  ///
  /// In mr, this message translates to:
  /// **'ब्रह्म मुहूर्त: {value}'**
  String brahmaMuhurta(String value);

  /// No description provided for @moonRashi.
  ///
  /// In mr, this message translates to:
  /// **'चंद्र रास: {value}'**
  String moonRashi(String value);

  /// No description provided for @weeklyTitleFor.
  ///
  /// In mr, this message translates to:
  /// **'या आठवड्याचे भविष्य: {rashi}'**
  String weeklyTitleFor(String rashi);

  /// No description provided for @monthlyTitleFor.
  ///
  /// In mr, this message translates to:
  /// **'या महिन्याचे भविष्य: {rashi}'**
  String monthlyTitleFor(String rashi);

  /// No description provided for @weekRange.
  ///
  /// In mr, this message translates to:
  /// **'{start} ते {end}'**
  String weekRange(String start, String end);

  /// No description provided for @lastRefresh.
  ///
  /// In mr, this message translates to:
  /// **'शेवटचे पार्श्वभूमी अपडेट: {time}'**
  String lastRefresh(String time);

  /// No description provided for @neverRefreshed.
  ///
  /// In mr, this message translates to:
  /// **'पार्श्वभूमी अपडेट अजून झालेले नाही.'**
  String get neverRefreshed;

  /// No description provided for @aboutTitle.
  ///
  /// In mr, this message translates to:
  /// **'माहिती'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In mr, this message translates to:
  /// **'आवृत्ती {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutDisclaimer.
  ///
  /// In mr, this message translates to:
  /// **'भविष्य आणि पंचांग सांस्कृतिक व मनोरंजनासाठी आहे; ते वैद्यकीय, कायदेशीर, आर्थिक किंवा इतर व्यावसायिक सल्ला नाही. भविष्य AI च्या मदतीने तयार केले जाते आणि प्रकाशनापूर्वी व्यक्तीकडून तपासले जाते.'**
  String get aboutDisclaimer;

  /// No description provided for @aboutDinvishesh.
  ///
  /// In mr, this message translates to:
  /// **'दिनविशेषातील काही माहिती विकिपीडियावरून (CC BY-SA 4.0) घेतलेली असू शकते.'**
  String get aboutDinvishesh;

  /// No description provided for @privacyPolicy.
  ///
  /// In mr, this message translates to:
  /// **'गोपनीयता धोरण'**
  String get privacyPolicy;

  /// No description provided for @sendFeedback.
  ///
  /// In mr, this message translates to:
  /// **'अभिप्राय पाठवा'**
  String get sendFeedback;

  /// No description provided for @openSourceLicenses.
  ///
  /// In mr, this message translates to:
  /// **'ओपन-सोर्स परवाने'**
  String get openSourceLicenses;

  /// No description provided for @aboutRow.
  ///
  /// In mr, this message translates to:
  /// **'अ‍ॅपविषयी'**
  String get aboutRow;

  /// No description provided for @calendarTitle.
  ///
  /// In mr, this message translates to:
  /// **'सण-उत्सव दिनदर्शिका'**
  String get calendarTitle;

  /// No description provided for @calendarPrevMonth.
  ///
  /// In mr, this message translates to:
  /// **'मागील महिना'**
  String get calendarPrevMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In mr, this message translates to:
  /// **'पुढील महिना'**
  String get calendarNextMonth;

  /// No description provided for @calendarThisMonth.
  ///
  /// In mr, this message translates to:
  /// **'सण आणि व्रते'**
  String get calendarThisMonth;

  /// No description provided for @calendarNone.
  ///
  /// In mr, this message translates to:
  /// **'या महिन्यात सण किंवा व्रते नाहीत.'**
  String get calendarNone;

  /// No description provided for @calendarLoadError.
  ///
  /// In mr, this message translates to:
  /// **'दिनदर्शिका लोड करता आली नाही. कनेक्शन तपासा.'**
  String get calendarLoadError;

  /// No description provided for @calendarFestivalMark.
  ///
  /// In mr, this message translates to:
  /// **'सण'**
  String get calendarFestivalMark;

  /// No description provided for @calendarVratMark.
  ///
  /// In mr, this message translates to:
  /// **'व्रत'**
  String get calendarVratMark;

  /// No description provided for @festivalRemindersTitle.
  ///
  /// In mr, this message translates to:
  /// **'सणांची आठवण'**
  String get festivalRemindersTitle;

  /// No description provided for @festivalRemindersBody.
  ///
  /// In mr, this message translates to:
  /// **'मोठ्या सणांच्या आदल्या संध्याकाळी आठवण.'**
  String get festivalRemindersBody;

  /// No description provided for @vratRemindersTitle.
  ///
  /// In mr, this message translates to:
  /// **'व्रतांची आठवण'**
  String get vratRemindersTitle;

  /// No description provided for @vratRemindersBody.
  ///
  /// In mr, this message translates to:
  /// **'एकादशी, संकष्टी, प्रदोष, अमावस्या आणि पौर्णिमेच्या आदल्या संध्याकाळी आठवण.'**
  String get vratRemindersBody;

  /// No description provided for @festivalReminderTitle.
  ///
  /// In mr, this message translates to:
  /// **'उद्या: {names}'**
  String festivalReminderTitle(String names);

  /// No description provided for @festivalReminderBody.
  ///
  /// In mr, this message translates to:
  /// **'उद्याची तिथी: {tithi}'**
  String festivalReminderBody(String tithi);

  /// No description provided for @widgetNextFestival.
  ///
  /// In mr, this message translates to:
  /// **'पुढील: {name}, {date}'**
  String widgetNextFestival(String name, String date);

  /// No description provided for @widgetEmpty.
  ///
  /// In mr, this message translates to:
  /// **'आजचे पाहण्यासाठी भक्ती उघडा'**
  String get widgetEmpty;

  /// No description provided for @widgetDescription.
  ///
  /// In mr, this message translates to:
  /// **'आजची तिथी, भविष्य आणि पुढील सण'**
  String get widgetDescription;

  /// No description provided for @devServerTitle.
  ///
  /// In mr, this message translates to:
  /// **'सर्व्हर पत्ता (फक्त चाचणी आवृत्ती)'**
  String get devServerTitle;

  /// No description provided for @devServerHint.
  ///
  /// In mr, this message translates to:
  /// **'http://192.168.1.20:8787'**
  String get devServerHint;

  /// No description provided for @devServerSave.
  ///
  /// In mr, this message translates to:
  /// **'जतन करा'**
  String get devServerSave;

  /// No description provided for @devServerInvalid.
  ///
  /// In mr, this message translates to:
  /// **'असा पत्ता द्या: http://192.168.1.20:8787'**
  String get devServerInvalid;

  /// No description provided for @devServerSaved.
  ///
  /// In mr, this message translates to:
  /// **'जतन केले. मजकूर पुन्हा लोड होईल.'**
  String get devServerSaved;

  /// No description provided for @labelNakshatra.
  ///
  /// In mr, this message translates to:
  /// **'नक्षत्र'**
  String get labelNakshatra;

  /// No description provided for @labelYoga.
  ///
  /// In mr, this message translates to:
  /// **'योग'**
  String get labelYoga;

  /// No description provided for @labelKarana.
  ///
  /// In mr, this message translates to:
  /// **'करण'**
  String get labelKarana;

  /// No description provided for @labelMonth.
  ///
  /// In mr, this message translates to:
  /// **'मास'**
  String get labelMonth;

  /// No description provided for @labelMoonSign.
  ///
  /// In mr, this message translates to:
  /// **'चंद्र रास'**
  String get labelMoonSign;

  /// No description provided for @labelSunrise.
  ///
  /// In mr, this message translates to:
  /// **'सूर्योदय'**
  String get labelSunrise;

  /// No description provided for @labelSunset.
  ///
  /// In mr, this message translates to:
  /// **'सूर्यास्त'**
  String get labelSunset;

  /// No description provided for @labelBrahma.
  ///
  /// In mr, this message translates to:
  /// **'ब्रह्म मुहूर्त'**
  String get labelBrahma;

  /// No description provided for @labelAbhijit.
  ///
  /// In mr, this message translates to:
  /// **'अभिजित मुहूर्त'**
  String get labelAbhijit;

  /// No description provided for @labelRahu.
  ///
  /// In mr, this message translates to:
  /// **'राहूकाळ'**
  String get labelRahu;

  /// No description provided for @labelYamaganda.
  ///
  /// In mr, this message translates to:
  /// **'यमगंड'**
  String get labelYamaganda;

  /// No description provided for @labelGulika.
  ///
  /// In mr, this message translates to:
  /// **'गुलिक काळ'**
  String get labelGulika;

  /// No description provided for @groupGoodTimes.
  ///
  /// In mr, this message translates to:
  /// **'शुभ वेळा'**
  String get groupGoodTimes;

  /// No description provided for @groupAvoidTimes.
  ///
  /// In mr, this message translates to:
  /// **'टाळण्याच्या वेळा'**
  String get groupAvoidTimes;

  /// No description provided for @labelCareer.
  ///
  /// In mr, this message translates to:
  /// **'कामकाज'**
  String get labelCareer;

  /// No description provided for @labelMoney.
  ///
  /// In mr, this message translates to:
  /// **'आर्थिक'**
  String get labelMoney;

  /// No description provided for @labelHealth.
  ///
  /// In mr, this message translates to:
  /// **'आरोग्य'**
  String get labelHealth;

  /// No description provided for @labelRelations.
  ///
  /// In mr, this message translates to:
  /// **'नातेसंबंध'**
  String get labelRelations;

  /// No description provided for @labelLuckyColour.
  ///
  /// In mr, this message translates to:
  /// **'शुभ रंग'**
  String get labelLuckyColour;

  /// No description provided for @labelLuckyNumber.
  ///
  /// In mr, this message translates to:
  /// **'शुभ अंक'**
  String get labelLuckyNumber;

  /// No description provided for @labelCaution.
  ///
  /// In mr, this message translates to:
  /// **'सावधानता'**
  String get labelCaution;

  /// No description provided for @todayListenLong.
  ///
  /// In mr, this message translates to:
  /// **'आजचे मार्गदर्शन ऐका'**
  String get todayListenLong;

  /// No description provided for @todayStopLong.
  ///
  /// In mr, this message translates to:
  /// **'ऐकणे थांबवा'**
  String get todayStopLong;

  /// No description provided for @todayPlaying.
  ///
  /// In mr, this message translates to:
  /// **'ऐकवत आहे…'**
  String get todayPlaying;

  /// No description provided for @dayToday.
  ///
  /// In mr, this message translates to:
  /// **'आज'**
  String get dayToday;

  /// No description provided for @dayTomorrow.
  ///
  /// In mr, this message translates to:
  /// **'उद्या'**
  String get dayTomorrow;

  /// No description provided for @dayYesterday.
  ///
  /// In mr, this message translates to:
  /// **'काल'**
  String get dayYesterday;

  /// No description provided for @prevDay.
  ///
  /// In mr, this message translates to:
  /// **'मागील दिवस'**
  String get prevDay;

  /// No description provided for @nextDay.
  ///
  /// In mr, this message translates to:
  /// **'पुढील दिवस'**
  String get nextDay;

  /// No description provided for @rashiPicker.
  ///
  /// In mr, this message translates to:
  /// **'राशी निवडा'**
  String get rashiPicker;

  /// No description provided for @noForecastYet.
  ///
  /// In mr, this message translates to:
  /// **'या दिवसाचे राशीभविष्य अजून तयार नाही. दिवसाचे पंचांग खाली दिले आहे.'**
  String get noForecastYet;

  /// No description provided for @voiceTithiOnDay.
  ///
  /// In mr, this message translates to:
  /// **'या दिवशी {paksha}, {tithi}, नक्षत्र {nakshatra} आहे.'**
  String voiceTithiOnDay(String paksha, String tithi, String nakshatra);

  /// No description provided for @voiceSpecialsOnDay.
  ///
  /// In mr, this message translates to:
  /// **'विशेष: {names}.'**
  String voiceSpecialsOnDay(String names);

  /// No description provided for @textSizeLabel.
  ///
  /// In mr, this message translates to:
  /// **'अक्षरांचा आकार'**
  String get textSizeLabel;

  /// No description provided for @textSizeNormal.
  ///
  /// In mr, this message translates to:
  /// **'सामान्य'**
  String get textSizeNormal;

  /// No description provided for @textSizeLarge.
  ///
  /// In mr, this message translates to:
  /// **'मोठा'**
  String get textSizeLarge;

  /// No description provided for @textSizeExtraLarge.
  ///
  /// In mr, this message translates to:
  /// **'अतिमोठा'**
  String get textSizeExtraLarge;

  /// No description provided for @appearanceLabel.
  ///
  /// In mr, this message translates to:
  /// **'दिसण्याची पद्धत'**
  String get appearanceLabel;

  /// No description provided for @appearanceSystem.
  ///
  /// In mr, this message translates to:
  /// **'फोनप्रमाणे'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In mr, this message translates to:
  /// **'उजळ'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In mr, this message translates to:
  /// **'गडद'**
  String get appearanceDark;

  /// No description provided for @offlineSavedData.
  ///
  /// In mr, this message translates to:
  /// **'तुम्ही ऑफलाइन आहात. {when} रोजी साठवलेली माहिती दाखवली आहे.'**
  String offlineSavedData(String when);

  /// No description provided for @calendarOffline.
  ///
  /// In mr, this message translates to:
  /// **'तुम्ही ऑफलाइन आहात. हे कॅलेंडर आधी साठवलेले आहे आणि कदाचित जुने असू शकते.'**
  String get calendarOffline;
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
