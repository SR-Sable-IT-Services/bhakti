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
  String streakDays(int count) {
    return '$count days with Bhakti in a row';
  }

  @override
  String get muhuratTitle => 'Muhurat finder';

  @override
  String get muhuratVenture => 'New venture';

  @override
  String get muhuratVehicle => 'Vehicle';

  @override
  String get muhuratHome => 'New home';

  @override
  String get muhuratEducation => 'Start study';

  @override
  String get muhuratGoodOnly => 'Show only favourable days';

  @override
  String get muhuratNoDays =>
      'No clearly favourable day in the next 30 days. Turn the switch off to see all days.';

  @override
  String get muhuratLoadError =>
      'Couldn\'t load the muhurat. Check your connection.';

  @override
  String get muhuratRatingGood => 'Favourable';

  @override
  String get muhuratRatingFair => 'Average';

  @override
  String get muhuratRatingAvoid => 'Better avoided';

  @override
  String muhuratBestTime(String time) {
    return 'Good time: $time';
  }

  @override
  String muhuratAvoidTimes(String times) {
    return 'Avoid (Rahu Kaal, Yamaganda, Gulika): $times';
  }

  @override
  String get sectionFamily => 'Family and friends';

  @override
  String get familyHint =>
      'Add up to 6 people to read their rashi forecast from the Home screen. Saved on this phone only.';

  @override
  String get familyAdd => 'Add a person';

  @override
  String get familyNameLabel => 'Name';

  @override
  String familyRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get personMe => 'Me';

  @override
  String get premiumLockedTitle =>
      'This is part of a plan that is not available yet';

  @override
  String get premiumLockedBody =>
      'Everything in Bhakti stays free for now. We will tell you before that changes.';

  @override
  String get speakingNotificationTitle => 'Reading your morning update';

  @override
  String get speakModeLabel => 'How the voice starts';

  @override
  String get speakModeTap => 'When I tap';

  @override
  String get speakModeAtTime => 'At the set time';

  @override
  String get speakModeOnUnlock => 'When I unlock';

  @override
  String get speakModeTapHelp =>
      'A notification arrives at the set time; the voice plays when you open it.';

  @override
  String get speakModeAtTimeHelp =>
      'The phone speaks by itself at the set time. Turn the sound up; it stays silent if the language voice is not installed.';

  @override
  String get speakModeOnUnlockHelp =>
      'From the set time, the phone speaks the first time you unlock it that day (at once if you are already using it).';

  @override
  String get dinviseshTitle => 'Dinvishesh';

  @override
  String devotionTitleFor(String deity) {
    return 'Today\'s prayer: $deity';
  }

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

  @override
  String get rashi_mesha => 'Mesha (Aries)';

  @override
  String get rashi_vrishabha => 'Vrishabha (Taurus)';

  @override
  String get rashi_mithuna => 'Mithuna (Gemini)';

  @override
  String get rashi_karka => 'Karka (Cancer)';

  @override
  String get rashi_simha => 'Simha (Leo)';

  @override
  String get rashi_kanya => 'Kanya (Virgo)';

  @override
  String get rashi_tula => 'Tula (Libra)';

  @override
  String get rashi_vrishchika => 'Vrishchika (Scorpio)';

  @override
  String get rashi_dhanu => 'Dhanu (Sagittarius)';

  @override
  String get rashi_makara => 'Makara (Capricorn)';

  @override
  String get rashi_kumbha => 'Kumbha (Aquarius)';

  @override
  String get rashi_meena => 'Meena (Pisces)';

  @override
  String get welcomeTitle => 'Welcome';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get languageMarathi => 'मराठी';

  @override
  String get languageEnglish => 'English';

  @override
  String get nameLabel => 'Your name (optional)';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get finish => 'Start';

  @override
  String get rashiStepTitle => 'Your rashi';

  @override
  String get iKnowMyRashi => 'I know my rashi';

  @override
  String get findMyRashi => 'Find it from birth details';

  @override
  String get birthDate => 'Birth date';

  @override
  String get birthTime => 'Birth time';

  @override
  String get pickDate => 'Choose a date';

  @override
  String get pickTime => 'Choose time';

  @override
  String get dontKnowTime => 'I don\'t know the birth time';

  @override
  String get findRashi => 'Find my rashi';

  @override
  String rashiResult(String rashi) {
    return 'Your rashi: $rashi';
  }

  @override
  String rashiEither(String a, String b) {
    return 'Depending on birth time, your rashi could be $a or $b. Please choose.';
  }

  @override
  String get rashiBorderline =>
      'Your birth time is close to a sign change. Please check against your kundali.';

  @override
  String get rashiApprox =>
      'Approximate calculation (IST assumed). If you know your rashi, choose it directly.';

  @override
  String get rashiRequired => 'Choose your rashi to continue';

  @override
  String get notifyStepTitle => 'Morning update';

  @override
  String get notifyTime => 'Notification time';

  @override
  String get voiceMessage => 'Play a spoken summary';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsRashi => 'Rashi';

  @override
  String get settingsName => 'Name';

  @override
  String get deleteData => 'Delete my data';

  @override
  String get deleteConfirmTitle => 'Delete all your data?';

  @override
  String get deleteConfirmBody =>
      'Your rashi and settings will be removed from this phone.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String greeting(String name) {
    return 'Namaste, $name';
  }

  @override
  String tithiEnds(String time) {
    return 'until $time';
  }

  @override
  String tithiEndsTomorrow(String time) {
    return 'until $time tomorrow';
  }

  @override
  String yogaKarana(String yoga, String karana) {
    return 'Yoga: $yoga · Karana: $karana';
  }

  @override
  String lunarMonth(String value) {
    return 'Month: $value';
  }

  @override
  String rahukaal(String value) {
    return 'Rahu Kaal: $value';
  }

  @override
  String get paksha_shukla => 'Shukla paksha';

  @override
  String get paksha_krishna => 'Krishna paksha';

  @override
  String get settingsCity => 'City';

  @override
  String get cityLabel => 'City (for Panchang)';

  @override
  String rashiTitleFor(String rashi) {
    return 'Today\'s forecast: $rashi';
  }

  @override
  String forecastCareer(String value) {
    return 'Work: $value';
  }

  @override
  String forecastMoney(String value) {
    return 'Money: $value';
  }

  @override
  String forecastHealth(String value) {
    return 'Wellbeing: $value';
  }

  @override
  String forecastRelations(String value) {
    return 'Relationships: $value';
  }

  @override
  String get forecastDisclaimer =>
      'General guidance only, not a firm prediction.';

  @override
  String get kindEvent => 'Event';

  @override
  String get kindBirth => 'Birth';

  @override
  String get kindDeath => 'Death';

  @override
  String get kindFestival => 'Observance';

  @override
  String dinviseshItem(String kind, String year, String text) {
    return '$kind · $year: $text';
  }

  @override
  String dinviseshItemNoYear(String kind, String text) {
    return '$kind: $text';
  }

  @override
  String dinviseshSource(String name) {
    return 'Source: $name (CC BY-SA 4.0)';
  }

  @override
  String get notifChannelName => 'Morning update';

  @override
  String get notifChannelDesc => 'Daily Panchang and forecast each morning';

  @override
  String voiceGreetingNamed(String name) {
    return 'Good morning, $name.';
  }

  @override
  String get voiceGreeting => 'Good morning.';

  @override
  String voiceTithi(String paksha, String tithi, String nakshatra) {
    return 'Today is $paksha, $tithi, nakshatra $nakshatra.';
  }

  @override
  String voiceSpecials(String names) {
    return 'Today\'s special: $names.';
  }

  @override
  String voiceDinvishesh(String text) {
    return 'On this day: $text';
  }

  @override
  String get todayListen => 'Listen';

  @override
  String get todayStop => 'Stop';

  @override
  String get voiceUnavailable =>
      'No Marathi voice is installed on this phone. Download one in the phone\'s text-to-speech settings.';

  @override
  String get notificationsSection => 'Morning notification';

  @override
  String get notificationsDenied =>
      'Notifications are off. Turn them on to get the morning update.';

  @override
  String get exactAlarmsNeeded =>
      'To read your day aloud at exactly the chosen time, allow \"Alarms & reminders\" for this app.';

  @override
  String get allowExactAlarms => 'Allow exact time';

  @override
  String get sectionPersonal => 'You';

  @override
  String get sectionReminders => 'Reminders';

  @override
  String get sectionPrivacy => 'Privacy and data';

  @override
  String get sendTestNotification => 'Send a test notification';

  @override
  String get testNotificationTitle => 'Test notification';

  @override
  String get testNotificationBody =>
      'This is how your morning update will look. Tap to hear it.';

  @override
  String get legendFestival => 'Festival';

  @override
  String get legendVrat => 'Observance';

  @override
  String get loadErrorHint =>
      'The day will appear as soon as you are online again.';

  @override
  String onboardingStep(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get shareDay => 'Share this day';

  @override
  String get weekScreenTitle => 'This week';

  @override
  String get prevWeek => 'Previous week';

  @override
  String get nextWeek => 'Next week';

  @override
  String get noWeeklyYet =>
      'This week\'s outlook is not ready yet. Check again soon.';

  @override
  String get openSystemSettings => 'Open phone settings';

  @override
  String get batteryTips =>
      'On some phones, battery saving can delay notifications. If that happens, remove battery restrictions for this app.';

  @override
  String notifTitleSpecial(String special, String tithi) {
    return '$special · $tithi';
  }

  @override
  String get telemetryConsentTitle => 'Help improve the app';

  @override
  String get telemetryConsentBody =>
      'Send crash reports and anonymous usage counts. Your name, birth details, rashi and city are never sent. You can turn this off any time.';

  @override
  String yamaganda(String value) {
    return 'Yamaganda: $value';
  }

  @override
  String gulika(String value) {
    return 'Gulika kaal: $value';
  }

  @override
  String abhijit(String value) {
    return 'Abhijit muhurta: $value';
  }

  @override
  String brahmaMuhurta(String value) {
    return 'Brahma muhurta: $value';
  }

  @override
  String moonRashi(String value) {
    return 'Moon sign: $value';
  }

  @override
  String weeklyTitleFor(String rashi) {
    return 'This week: $rashi';
  }

  @override
  String monthlyTitleFor(String rashi) {
    return 'This month: $rashi';
  }

  @override
  String weekRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String lastRefresh(String time) {
    return 'Last background update: $time';
  }

  @override
  String get neverRefreshed => 'No background update has run yet.';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutDisclaimer =>
      'Forecasts and Panchang are for culture and entertainment, not medical, legal, financial or other professional advice. Forecasts are drafted with AI and reviewed by a person before publication.';

  @override
  String get aboutDinvishesh =>
      'Dinvishesh items may come from Wikipedia (CC BY-SA 4.0).';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get openSourceLicenses => 'Open-source licences';

  @override
  String get aboutRow => 'About this app';

  @override
  String get calendarTitle => 'Festival calendar';

  @override
  String get calendarPrevMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarThisMonth => 'Festivals and observances';

  @override
  String get calendarNone => 'No festivals or observances this month.';

  @override
  String get calendarLoadError =>
      'Couldn\'t load the calendar. Check your connection.';

  @override
  String get calendarFestivalMark => 'Festival';

  @override
  String get calendarVratMark => 'Observance';

  @override
  String get festivalRemindersTitle => 'Festival reminders';

  @override
  String get festivalRemindersBody =>
      'An evening reminder the day before major festivals.';

  @override
  String get vratRemindersTitle => 'Vrat reminders';

  @override
  String get vratRemindersBody =>
      'An evening reminder the day before Ekadashi, Sankashti, Pradosh, Amavasya and Purnima.';

  @override
  String festivalReminderTitle(String names) {
    return 'Tomorrow: $names';
  }

  @override
  String festivalReminderBody(String tithi) {
    return 'Tithi tomorrow: $tithi';
  }

  @override
  String widgetNextFestival(String name, String date) {
    return 'Next: $name, $date';
  }

  @override
  String get widgetEmpty => 'Open Bhakti to load today';

  @override
  String get widgetDescription =>
      'Today\'s tithi, forecast and the next festival';

  @override
  String get devServerTitle => 'Server address (test builds only)';

  @override
  String get devServerHint => 'http://192.168.1.20:8787';

  @override
  String get devServerSave => 'Save';

  @override
  String get devServerInvalid =>
      'Enter an address like http://192.168.1.20:8787';

  @override
  String get devServerSaved => 'Saved. Content will reload.';

  @override
  String get labelNakshatra => 'Nakshatra';

  @override
  String get labelYoga => 'Yoga';

  @override
  String get labelKarana => 'Karana';

  @override
  String get labelMonth => 'Month';

  @override
  String get labelMoonSign => 'Moon sign';

  @override
  String get labelSunrise => 'Sunrise';

  @override
  String get labelSunset => 'Sunset';

  @override
  String get labelBrahma => 'Brahma muhurta';

  @override
  String get labelAbhijit => 'Abhijit muhurta';

  @override
  String get labelRahu => 'Rahu Kaal';

  @override
  String get labelYamaganda => 'Yamaganda';

  @override
  String get labelGulika => 'Gulika kaal';

  @override
  String get groupGoodTimes => 'Good times';

  @override
  String get groupAvoidTimes => 'Times to avoid';

  @override
  String get labelCareer => 'Work';

  @override
  String get labelMoney => 'Money';

  @override
  String get labelHealth => 'Wellbeing';

  @override
  String get labelRelations => 'Relationships';

  @override
  String get labelLuckyColour => 'Lucky colour';

  @override
  String get labelLuckyNumber => 'Lucky number';

  @override
  String get labelCaution => 'Caution';

  @override
  String get todayListenLong => 'Listen to today\'s guidance';

  @override
  String get todayStopLong => 'Stop listening';

  @override
  String get todayPlaying => 'Playing…';

  @override
  String get dayToday => 'Today';

  @override
  String get dayTomorrow => 'Tomorrow';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get prevDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get rashiPicker => 'Choose a rashi';

  @override
  String get noForecastYet =>
      'The forecast for this date is not ready yet. The Panchang for the day is shown below.';

  @override
  String voiceTithiOnDay(String paksha, String tithi, String nakshatra) {
    return 'On this day it is $paksha, $tithi, nakshatra $nakshatra.';
  }

  @override
  String voiceSpecialsOnDay(String names) {
    return 'Special: $names.';
  }

  @override
  String get textSizeLabel => 'Text size';

  @override
  String get textSizeNormal => 'Normal';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeExtraLarge => 'Extra large';

  @override
  String get appearanceLabel => 'Appearance';

  @override
  String get appearanceSystem => 'Same as phone';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String offlineSavedData(String when) {
    return 'You are offline. Showing information saved on $when.';
  }

  @override
  String get calendarOffline =>
      'You are offline. This calendar was saved earlier and may be out of date.';
}
