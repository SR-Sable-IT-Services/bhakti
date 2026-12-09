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
  String streakDays(int count) {
    return 'भक्तीसोबत सलग $count दिवस';
  }

  @override
  String get muhuratTitle => 'मुहूर्त शोधक';

  @override
  String get muhuratVenture => 'नवीन उपक्रम';

  @override
  String get muhuratVehicle => 'वाहन';

  @override
  String get muhuratHome => 'नवीन घर';

  @override
  String get muhuratEducation => 'शिक्षणारंभ';

  @override
  String get muhuratGoodOnly => 'फक्त शुभ दिवस दाखवा';

  @override
  String get muhuratNoDays =>
      'पुढील ३० दिवसांत स्पष्टपणे शुभ दिवस नाही. सर्व दिवस पाहण्यासाठी स्विच बंद करा.';

  @override
  String get muhuratLoadError => 'मुहूर्त लोड करता आला नाही. कनेक्शन तपासा.';

  @override
  String get muhuratRatingGood => 'शुभ';

  @override
  String get muhuratRatingFair => 'मध्यम';

  @override
  String get muhuratRatingAvoid => 'टाळावा';

  @override
  String muhuratBestTime(String time) {
    return 'चांगली वेळ: $time';
  }

  @override
  String muhuratAvoidTimes(String times) {
    return 'टाळा (राहुकाळ, यमगंड, गुलिक): $times';
  }

  @override
  String get sectionFamily => 'कुटुंब आणि मित्र';

  @override
  String get familyHint =>
      '६ व्यक्तींपर्यंत जोडा, म्हणजे मुख्य स्क्रीनवर त्यांचे राशीभविष्य पाहता येईल. फक्त या फोनवर साठवले जाते.';

  @override
  String get familyAdd => 'व्यक्ती जोडा';

  @override
  String get familyNameLabel => 'नाव';

  @override
  String familyRemove(String name) {
    return '$name काढा';
  }

  @override
  String get personMe => 'मी';

  @override
  String get premiumLockedTitle => 'हे अद्याप उपलब्ध नसलेल्या योजनेचा भाग आहे';

  @override
  String get premiumLockedBody =>
      'सध्या भक्तीमधील सर्व काही मोफत आहे. हे बदलण्यापूर्वी आम्ही तुम्हाला कळवू.';

  @override
  String get speakingNotificationTitle => 'सकाळची माहिती वाचली जात आहे';

  @override
  String get speakModeLabel => 'आवाज कसा सुरू होईल';

  @override
  String get speakModeTap => 'मी टॅप केल्यावर';

  @override
  String get speakModeAtTime => 'ठरलेल्या वेळी';

  @override
  String get speakModeOnUnlock => 'मी अनलॉक केल्यावर';

  @override
  String get speakModeTapHelp =>
      'ठरलेल्या वेळी नोटिफिकेशन येते; ते उघडल्यावर आवाज सुरू होतो.';

  @override
  String get speakModeAtTimeHelp =>
      'ठरलेल्या वेळी फोन आपोआप वाचून दाखवतो. आवाज वाढवून ठेवा; भाषेचा आवाज (व्हॉइस) इन्स्टॉल नसल्यास तो शांत राहील.';

  @override
  String get speakModeOnUnlockHelp =>
      'ठरलेल्या वेळेनंतर त्या दिवशी तुम्ही पहिल्यांदा फोन अनलॉक केल्यावर फोन वाचून दाखवतो (फोन वापरात असेल तर लगेच).';

  @override
  String get dinviseshTitle => 'दिनविशेष';

  @override
  String devotionTitleFor(String deity) {
    return 'आजची उपासना: $deity';
  }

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

  @override
  String get rashi_mesha => 'मेष';

  @override
  String get rashi_vrishabha => 'वृषभ';

  @override
  String get rashi_mithuna => 'मिथुन';

  @override
  String get rashi_karka => 'कर्क';

  @override
  String get rashi_simha => 'सिंह';

  @override
  String get rashi_kanya => 'कन्या';

  @override
  String get rashi_tula => 'तूळ';

  @override
  String get rashi_vrishchika => 'वृश्चिक';

  @override
  String get rashi_dhanu => 'धनु';

  @override
  String get rashi_makara => 'मकर';

  @override
  String get rashi_kumbha => 'कुंभ';

  @override
  String get rashi_meena => 'मीन';

  @override
  String get welcomeTitle => 'स्वागत आहे';

  @override
  String get chooseLanguage => 'भाषा निवडा';

  @override
  String get languageMarathi => 'मराठी';

  @override
  String get languageEnglish => 'English';

  @override
  String get nameLabel => 'तुमचे नाव (ऐच्छिक)';

  @override
  String get next => 'पुढे';

  @override
  String get back => 'मागे';

  @override
  String get finish => 'सुरू करा';

  @override
  String get rashiStepTitle => 'तुमची रास';

  @override
  String get iKnowMyRashi => 'मला माझी रास माहीत आहे';

  @override
  String get findMyRashi => 'जन्मतपशीलावरून शोधा';

  @override
  String get birthDate => 'जन्मतारीख';

  @override
  String get birthTime => 'जन्मवेळ';

  @override
  String get pickDate => 'तारीख निवडा';

  @override
  String get pickTime => 'वेळ निवडा';

  @override
  String get dontKnowTime => 'जन्मवेळ माहीत नाही';

  @override
  String get findRashi => 'रास शोधा';

  @override
  String rashiResult(String rashi) {
    return 'तुमची रास: $rashi';
  }

  @override
  String rashiEither(String a, String b) {
    return 'जन्मवेळेनुसार तुमची रास $a किंवा $b असू शकते. कृपया निवडा.';
  }

  @override
  String get rashiBorderline =>
      'जन्मवेळ राशीबदलाच्या जवळ आहे. कृपया तुमच्या कुंडलीतून खात्री करा.';

  @override
  String get rashiApprox =>
      'अंदाजे गणना (भारतीय प्रमाणवेळ गृहीत). रास माहीत असल्यास ती थेट निवडा.';

  @override
  String get rashiRequired => 'पुढे जाण्यासाठी रास निवडा';

  @override
  String get notifyStepTitle => 'सकाळची सूचना';

  @override
  String get notifyTime => 'सूचनेची वेळ';

  @override
  String get voiceMessage => 'आवाजात सारांश ऐका';

  @override
  String get settingsTitle => 'सेटिंग्ज';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsRashi => 'रास';

  @override
  String get settingsName => 'नाव';

  @override
  String get deleteData => 'माझा डेटा हटवा';

  @override
  String get deleteConfirmTitle => 'सर्व डेटा हटवायचा?';

  @override
  String get deleteConfirmBody =>
      'तुमची रास आणि सेटिंग्ज या फोनवरून हटवली जातील.';

  @override
  String get cancel => 'रद्द करा';

  @override
  String get save => 'जतन करा';

  @override
  String greeting(String name) {
    return 'नमस्कार, $name';
  }

  @override
  String tithiEnds(String time) {
    return '$time पर्यंत';
  }

  @override
  String tithiEndsTomorrow(String time) {
    return 'उद्या $time पर्यंत';
  }

  @override
  String yogaKarana(String yoga, String karana) {
    return 'योग: $yoga · करण: $karana';
  }

  @override
  String lunarMonth(String value) {
    return 'मास: $value';
  }

  @override
  String rahukaal(String value) {
    return 'राहूकाळ: $value';
  }

  @override
  String get paksha_shukla => 'शुक्ल पक्ष';

  @override
  String get paksha_krishna => 'कृष्ण पक्ष';

  @override
  String get settingsCity => 'शहर';

  @override
  String get cityLabel => 'शहर (पंचांगासाठी)';

  @override
  String rashiTitleFor(String rashi) {
    return 'आजचे राशीभविष्य: $rashi';
  }

  @override
  String forecastCareer(String value) {
    return 'कामकाज: $value';
  }

  @override
  String forecastMoney(String value) {
    return 'आर्थिक: $value';
  }

  @override
  String forecastHealth(String value) {
    return 'आरोग्य: $value';
  }

  @override
  String forecastRelations(String value) {
    return 'नातेसंबंध: $value';
  }

  @override
  String get forecastDisclaimer =>
      'हे मार्गदर्शन केवळ सामान्य स्वरूपाचे आहे; निश्चित भाकित नाही.';

  @override
  String get kindEvent => 'घटना';

  @override
  String get kindBirth => 'जन्म';

  @override
  String get kindDeath => 'निधन';

  @override
  String get kindFestival => 'विशेष';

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
    return 'स्रोत: $name (CC BY-SA 4.0)';
  }

  @override
  String get notifChannelName => 'सकाळची माहिती';

  @override
  String get notifChannelDesc => 'दररोज सकाळी पंचांग आणि राशीभविष्य';

  @override
  String voiceGreetingNamed(String name) {
    return 'शुभ प्रभात, $name.';
  }

  @override
  String get voiceGreeting => 'शुभ प्रभात.';

  @override
  String voiceTithi(String paksha, String tithi, String nakshatra) {
    return 'आज $paksha, $tithi, $nakshatra नक्षत्र.';
  }

  @override
  String voiceSpecials(String names) {
    return 'आजचे विशेष: $names.';
  }

  @override
  String voiceDinvishesh(String text) {
    return 'दिनविशेष: $text';
  }

  @override
  String get todayListen => 'ऐका';

  @override
  String get todayStop => 'थांबवा';

  @override
  String get voiceUnavailable =>
      'या फोनवर मराठी आवाज उपलब्ध नाही. फोनच्या टेक्स्ट-टू-स्पीच सेटिंग्जमध्ये मराठी आवाज डाउनलोड करा.';

  @override
  String get notificationsSection => 'सकाळची सूचना';

  @override
  String get notificationsDenied =>
      'सूचना बंद आहेत. सकाळची माहिती मिळण्यासाठी त्या सुरू करा.';

  @override
  String get exactAlarmsNeeded =>
      'निवडलेल्या वेळेवर नेमके दिवसाचे वाचन ऐकण्यासाठी या अ‍ॅपला \"अलार्म आणि रिमाइंडर\" परवानगी द्या.';

  @override
  String get allowExactAlarms => 'अचूक वेळेची परवानगी द्या';

  @override
  String get sectionPersonal => 'तुमच्याबद्दल';

  @override
  String get sectionReminders => 'आठवणी';

  @override
  String get sectionPrivacy => 'गोपनीयता आणि माहिती';

  @override
  String get sendTestNotification => 'चाचणी सूचना पाठवा';

  @override
  String get testNotificationTitle => 'चाचणी सूचना';

  @override
  String get testNotificationBody =>
      'तुमची सकाळची सूचना अशी दिसेल. ऐकण्यासाठी टॅप करा.';

  @override
  String get legendFestival => 'सण';

  @override
  String get legendVrat => 'व्रत';

  @override
  String get loadErrorHint => 'इंटरनेट मिळताच दिवसाची माहिती दिसेल.';

  @override
  String onboardingStep(int n, int total) {
    return 'पायरी $n / $total';
  }

  @override
  String get shareDay => 'हा दिवस शेअर करा';

  @override
  String get weekScreenTitle => 'हा आठवडा';

  @override
  String get prevWeek => 'मागील आठवडा';

  @override
  String get nextWeek => 'पुढील आठवडा';

  @override
  String get noWeeklyYet =>
      'या आठवड्याचे भविष्य अजून तयार नाही. थोड्या वेळाने पुन्हा पाहा.';

  @override
  String get openSystemSettings => 'फोनच्या सेटिंग्ज उघडा';

  @override
  String get batteryTips =>
      'काही फोनमध्ये बॅटरी बचतीमुळे सूचना उशिरा येऊ शकतात. असे झाल्यास या अ‍ॅपसाठी बॅटरी निर्बंध काढा.';

  @override
  String notifTitleSpecial(String special, String tithi) {
    return '$special · $tithi';
  }

  @override
  String get telemetryConsentTitle => 'अ‍ॅप सुधारण्यासाठी मदत करा';

  @override
  String get telemetryConsentBody =>
      'क्रॅश अहवाल आणि अनामिक वापराची माहिती पाठवा. तुमचे नाव, जन्मतपशील, रास किंवा शहर कधीही पाठवले जात नाही. केव्हाही बंद करता येते.';

  @override
  String yamaganda(String value) {
    return 'यमगंड: $value';
  }

  @override
  String gulika(String value) {
    return 'गुलिक काळ: $value';
  }

  @override
  String abhijit(String value) {
    return 'अभिजित मुहूर्त: $value';
  }

  @override
  String brahmaMuhurta(String value) {
    return 'ब्रह्म मुहूर्त: $value';
  }

  @override
  String moonRashi(String value) {
    return 'चंद्र रास: $value';
  }

  @override
  String weeklyTitleFor(String rashi) {
    return 'या आठवड्याचे भविष्य: $rashi';
  }

  @override
  String monthlyTitleFor(String rashi) {
    return 'या महिन्याचे भविष्य: $rashi';
  }

  @override
  String weekRange(String start, String end) {
    return '$start ते $end';
  }

  @override
  String lastRefresh(String time) {
    return 'शेवटचे पार्श्वभूमी अपडेट: $time';
  }

  @override
  String get neverRefreshed => 'पार्श्वभूमी अपडेट अजून झालेले नाही.';

  @override
  String get aboutTitle => 'माहिती';

  @override
  String aboutVersion(String version) {
    return 'आवृत्ती $version';
  }

  @override
  String get aboutDisclaimer =>
      'भविष्य आणि पंचांग सांस्कृतिक व मनोरंजनासाठी आहे; ते वैद्यकीय, कायदेशीर, आर्थिक किंवा इतर व्यावसायिक सल्ला नाही. भविष्य AI च्या मदतीने तयार केले जाते आणि प्रकाशनापूर्वी व्यक्तीकडून तपासले जाते.';

  @override
  String get aboutDinvishesh =>
      'दिनविशेषातील काही माहिती विकिपीडियावरून (CC BY-SA 4.0) घेतलेली असू शकते.';

  @override
  String get privacyPolicy => 'गोपनीयता धोरण';

  @override
  String get sendFeedback => 'अभिप्राय पाठवा';

  @override
  String get openSourceLicenses => 'ओपन-सोर्स परवाने';

  @override
  String get aboutRow => 'अ‍ॅपविषयी';

  @override
  String get calendarTitle => 'सण-उत्सव दिनदर्शिका';

  @override
  String get calendarPrevMonth => 'मागील महिना';

  @override
  String get calendarNextMonth => 'पुढील महिना';

  @override
  String get calendarThisMonth => 'सण आणि व्रते';

  @override
  String get calendarNone => 'या महिन्यात सण किंवा व्रते नाहीत.';

  @override
  String get calendarLoadError =>
      'दिनदर्शिका लोड करता आली नाही. कनेक्शन तपासा.';

  @override
  String get calendarFestivalMark => 'सण';

  @override
  String get calendarVratMark => 'व्रत';

  @override
  String get festivalRemindersTitle => 'सणांची आठवण';

  @override
  String get festivalRemindersBody => 'मोठ्या सणांच्या आदल्या संध्याकाळी आठवण.';

  @override
  String get vratRemindersTitle => 'व्रतांची आठवण';

  @override
  String get vratRemindersBody =>
      'एकादशी, संकष्टी, प्रदोष, अमावस्या आणि पौर्णिमेच्या आदल्या संध्याकाळी आठवण.';

  @override
  String festivalReminderTitle(String names) {
    return 'उद्या: $names';
  }

  @override
  String festivalReminderBody(String tithi) {
    return 'उद्याची तिथी: $tithi';
  }

  @override
  String widgetNextFestival(String name, String date) {
    return 'पुढील: $name, $date';
  }

  @override
  String get widgetEmpty => 'आजचे पाहण्यासाठी भक्ती उघडा';

  @override
  String get widgetDescription => 'आजची तिथी, भविष्य आणि पुढील सण';

  @override
  String get devServerTitle => 'सर्व्हर पत्ता (फक्त चाचणी आवृत्ती)';

  @override
  String get devServerHint => 'http://192.168.1.20:8787';

  @override
  String get devServerSave => 'जतन करा';

  @override
  String get devServerInvalid => 'असा पत्ता द्या: http://192.168.1.20:8787';

  @override
  String get devServerSaved => 'जतन केले. मजकूर पुन्हा लोड होईल.';

  @override
  String get labelNakshatra => 'नक्षत्र';

  @override
  String get labelYoga => 'योग';

  @override
  String get labelKarana => 'करण';

  @override
  String get labelMonth => 'मास';

  @override
  String get labelMoonSign => 'चंद्र रास';

  @override
  String get labelSunrise => 'सूर्योदय';

  @override
  String get labelSunset => 'सूर्यास्त';

  @override
  String get labelBrahma => 'ब्रह्म मुहूर्त';

  @override
  String get labelAbhijit => 'अभिजित मुहूर्त';

  @override
  String get labelRahu => 'राहूकाळ';

  @override
  String get labelYamaganda => 'यमगंड';

  @override
  String get labelGulika => 'गुलिक काळ';

  @override
  String get groupGoodTimes => 'शुभ वेळा';

  @override
  String get groupAvoidTimes => 'टाळण्याच्या वेळा';

  @override
  String get labelCareer => 'कामकाज';

  @override
  String get labelMoney => 'आर्थिक';

  @override
  String get labelHealth => 'आरोग्य';

  @override
  String get labelRelations => 'नातेसंबंध';

  @override
  String get labelLuckyColour => 'शुभ रंग';

  @override
  String get labelLuckyNumber => 'शुभ अंक';

  @override
  String get labelCaution => 'सावधानता';

  @override
  String get todayListenLong => 'आजचे मार्गदर्शन ऐका';

  @override
  String get todayStopLong => 'ऐकणे थांबवा';

  @override
  String get todayPlaying => 'ऐकवत आहे…';

  @override
  String get dayToday => 'आज';

  @override
  String get dayTomorrow => 'उद्या';

  @override
  String get dayYesterday => 'काल';

  @override
  String get prevDay => 'मागील दिवस';

  @override
  String get nextDay => 'पुढील दिवस';

  @override
  String get rashiPicker => 'राशी निवडा';

  @override
  String get noForecastYet =>
      'या दिवसाचे राशीभविष्य अजून तयार नाही. दिवसाचे पंचांग खाली दिले आहे.';

  @override
  String voiceTithiOnDay(String paksha, String tithi, String nakshatra) {
    return 'या दिवशी $paksha, $tithi, नक्षत्र $nakshatra आहे.';
  }

  @override
  String voiceSpecialsOnDay(String names) {
    return 'विशेष: $names.';
  }

  @override
  String get textSizeLabel => 'अक्षरांचा आकार';

  @override
  String get textSizeNormal => 'सामान्य';

  @override
  String get textSizeLarge => 'मोठा';

  @override
  String get textSizeExtraLarge => 'अतिमोठा';

  @override
  String get appearanceLabel => 'दिसण्याची पद्धत';

  @override
  String get appearanceSystem => 'फोनप्रमाणे';

  @override
  String get appearanceLight => 'उजळ';

  @override
  String get appearanceDark => 'गडद';

  @override
  String offlineSavedData(String when) {
    return 'तुम्ही ऑफलाइन आहात. $when रोजी साठवलेली माहिती दाखवली आहे.';
  }

  @override
  String get calendarOffline =>
      'तुम्ही ऑफलाइन आहात. हे कॅलेंडर आधी साठवलेले आहे आणि कदाचित जुने असू शकते.';
}
