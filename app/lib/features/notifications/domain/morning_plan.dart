import 'package:bhakti/features/calendar/domain/calendar_models.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:bhakti_speaker/bhakti_speaker.dart';
import 'package:intl/intl.dart';

/// One scheduled morning notification.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  /// Stable per date (`yyyymmdd`), so re-planning replaces, never duplicates.
  final int id;

  /// Local wall-clock time to fire.
  final DateTime at;
  final String title;
  final String body;

  /// In-app route opened when the notification is tapped.
  final String payload;
}

/// Route for the "Your Day" screen of [date]; [autoplay] speaks the summary.
String todayRoute(String date, {required bool autoplay}) =>
    '/today?date=$date&autoplay=${autoplay ? 1 : 0}';

/// Text for the notification itself: festival or tithi as the title, the
/// forecast headline (or the nakshatra) as the body.
({String title, String body}) notificationText(
  AppLocalizations l10n,
  DailyBundle b,
) {
  final p = b.card<PanchangCard>();
  final r = b.card<RashiPredictionCard>();
  final tithi = p == null ? l10n.homeTitle : _tithiLine(l10n, p);
  final special = (p?.specials.isNotEmpty ?? false)
      ? p!.specials.first.name
      : null;
  return (
    title: special == null ? tithi : l10n.notifTitleSpecial(special, tithi),
    body: r?.headline ?? (p == null ? '' : l10n.nakshatra(p.nakshatra)),
  );
}

/// What is spoken: greeting, tithi/nakshatra, specials, forecast, Dinvishesh.
/// For a day other than today ([today] false) there is no "good morning" and the
/// wording says "on this day" instead of "today".
String voiceScript(
  AppLocalizations l10n,
  DailyBundle b, {
  String? name,
  bool today = true,
}) {
  final p = b.card<PanchangCard>();
  final r = b.card<RashiPredictionCard>();
  final d = b.card<DinviseshCard>();
  final who = name?.trim();
  return [
    if (today)
      if (who != null && who.isNotEmpty)
        l10n.voiceGreetingNamed(who)
      else
        l10n.voiceGreeting,
    if (p != null) ...[
      if (today)
        l10n.voiceTithi(_paksha(l10n, p), p.tithi, p.nakshatra)
      else
        l10n.voiceTithiOnDay(_paksha(l10n, p), p.tithi, p.nakshatra),
      if (p.specials.isNotEmpty)
        (today ? l10n.voiceSpecials : l10n.voiceSpecialsOnDay)(
          p.specials.map((s) => s.name).join(', '),
        ),
    ],
    if (r != null) ...[r.headline, r.overall],
    if (d != null && d.items.isNotEmpty)
      l10n.voiceDinvishesh(d.items.first.text),
  ].join(' ');
}

String _paksha(AppLocalizations l10n, PanchangCard p) =>
    p.paksha == 'shukla' ? l10n.paksha_shukla : l10n.paksha_krishna;

String _tithiLine(AppLocalizations l10n, PanchangCard p) =>
    '${_paksha(l10n, p)}, ${p.tithi}';

/// The days the phone should speak by itself: one entry per bundle whose
/// start time is still ahead. Empty unless the voice is on and the mode asks
/// for it.
List<SpeakEntry> planSpoken({
  required List<DailyBundle> bundles,
  required UserProfile profile,
  required DateTime now,
  required AppLocalizations l10n,
}) {
  if (!profile.voiceEnabled || profile.speakMode == SpeakMode.tap) return [];
  final out = <SpeakEntry>[];
  for (final b in bundles) {
    final day = DateTime.tryParse(b.date);
    if (day == null) continue;
    final at = DateTime(
      day.year,
      day.month,
      day.day,
      profile.notifyMinutes ~/ 60,
      profile.notifyMinutes % 60,
    );
    if (!at.isAfter(now)) continue;
    out.add(
      SpeakEntry(
        date: b.date,
        at: at,
        text: voiceScript(l10n, b, name: profile.name),
        lang: profile.lang,
        title: l10n.speakingNotificationTitle,
        waitForUnlock: profile.speakMode == SpeakMode.onUnlock,
      ),
    );
  }
  return out;
}

/// Plans one notification per bundle whose fire time is still in the future.
List<PlannedNotification> planMorningNotifications({
  required List<DailyBundle> bundles,
  required UserProfile profile,
  required DateTime now,
  required AppLocalizations l10n,
}) {
  final plan = <PlannedNotification>[];
  for (final b in bundles) {
    final day = DateTime.tryParse(b.date);
    if (day == null) continue;
    final at = DateTime(
      day.year,
      day.month,
      day.day,
      profile.notifyMinutes ~/ 60,
      profile.notifyMinutes % 60,
    );
    if (!at.isAfter(now)) continue;
    final text = notificationText(l10n, b);
    plan.add(
      PlannedNotification(
        id: day.year * 10000 + day.month * 100 + day.day,
        at: at,
        title: text.title,
        body: text.body,
        // With a self-speaking mode the phone speaks on its own; the tap only opens the day.
        payload: todayRoute(
          b.date,
          autoplay: profile.voiceEnabled && profile.speakMode == SpeakMode.tap,
        ),
      ),
    );
  }
  return plan;
}

/// Evening reminder hour for festivals (local time, the day before).
const festivalReminderHour = 20;

/// Plans "tomorrow is ..." reminders, 20:00 the evening before: for festival
/// days when [festivals] is true and for recurring vrats (Ekadashi, Sankashti,
/// ...) when [vrats] is true. A day with both gets one reminder naming all.
/// Ids are offset from the morning ids so the two never collide.
List<PlannedNotification> planFestivalReminders({
  required Iterable<CalendarDay> days,
  required DateTime now,
  required AppLocalizations l10n,
  bool festivals = true,
  bool vrats = false,
}) {
  final plan = <PlannedNotification>[];
  for (final d in days) {
    final named = d.specials
        .where((s) => s.festival ? festivals : vrats)
        .toList();
    final day = DateTime.tryParse(d.date);
    if (named.isEmpty || day == null) continue;
    final at = DateTime(day.year, day.month, day.day - 1, festivalReminderHour);
    if (!at.isAfter(now)) continue;
    plan.add(
      PlannedNotification(
        id: 1000000000 + day.year * 10000 + day.month * 100 + day.day,
        at: at,
        title: l10n.festivalReminderTitle(named.map((s) => s.name).join(', ')),
        body: l10n.festivalReminderBody(d.tithi),
        payload: '/calendar?month=${d.date.substring(0, 7)}',
      ),
    );
  }
  return plan;
}

/// Plain text of a day for sharing: date, tithi, special days, Rahu Kaal and
/// the forecast headline.
String shareText(AppLocalizations l10n, DailyBundle b, {required String date}) {
  final p = b.card<PanchangCard>();
  final r = b.card<RashiPredictionCard>();
  final day = DateTime.tryParse(date);
  return [
    '${l10n.appName} · ${day == null ? date : DateFormat('EEEE, d MMMM', l10n.localeName).format(day)}',
    if (p != null) _tithiLine(l10n, p),
    if (p != null && p.specials.isNotEmpty)
      p.specials.map((s) => s.name).join(', '),
    if (p?.rahukaal != null) l10n.rahukaal(p!.rahukaal!),
    if (r != null) ...[r.headline, r.overall],
  ].join('\n');
}
