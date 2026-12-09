package com.sablesit.bhakti;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Panchang for one local date and city: a port of backend/panchang/panchang.mjs.
 * Conventions (which instant a tithi must prevail at for a festival) are the
 * same as the Node service and need astrologer review before release.
 */
public final class Panchang {
    private Panchang() {}

    private static final long IST_MINUTES = 330;
    private static final double DAY = 86400000.0;
    // Rahu / Yamaganda / Gulika: 0-based eighth of daylight by weekday, Sunday = 0.
    private static final int[] RAHU_SLOT = {7, 1, 6, 4, 5, 3, 2};
    private static final int[] YAMAGANDA_SLOT = {4, 3, 2, 1, 0, 6, 5};
    private static final int[] GULIKA_SLOT = {6, 5, 4, 3, 2, 1, 0};

    private static final DateTimeFormatter HHMM = DateTimeFormatter.ofPattern("HH:mm").withZone(ZoneOffset.UTC);
    private static final DateTimeFormatter ISO_MIN =
        DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm").withZone(ZoneOffset.UTC);

    /** A named special day; kind is "vrat" or "festival". */
    record Special(String mr, String en, String kind) {
        String name(String lang) {
            return "mr".equals(lang) ? mr : en;
        }
    }

    private static Special vrat(String mr, String en) {
        return new Special(mr, en, "vrat");
    }

    private static Special festival(String mr, String en) {
        return new Special(mr, en, "festival");
    }

    // JavaScript's Date truncates fractional milliseconds toward zero.
    private static Instant instant(double ms) {
        return Instant.ofEpochMilli((long) (ms + IST_MINUTES * 60000));
    }

    static String hhmm(double ms) {
        return HHMM.format(instant(ms));
    }

    static String localIso(double ms) {
        return ISO_MIN.format(instant(ms));
    }

    /** Tithi number 1..30 (1-15 shukla, 16-30 krishna) at an instant. */
    static int tithiNumber(double ms) {
        return (int) Math.floor(Astro.elongation(ms) / 12) + 1;
    }

    record LunarMonth(int index, boolean adhik) {}

    /** Amanta month index (0 = Chaitra) and adhik flag at ms. */
    static LunarMonth lunarMonth(double ms) {
        double start = Astro.previousNewMoon(ms);
        double end = Astro.nextNewMoon(ms);
        int signStart = (int) Math.floor(Astro.sunSidereal(start) / 30);
        int signEnd = (int) Math.floor(Astro.sunSidereal(end) / 30);
        return new LunarMonth((signStart + 1) % 12, signStart == signEnd);
    }

    private static String karanaName(double elong, String lang) {
        int k = (int) Math.floor(elong / 6);
        if (k == 0 || k >= 57) return Data.NAMES.get("KARANA_FIXED").get(lang).get(String.valueOf(k)).asText();
        return Data.name("KARANA_MOVABLE", lang, (k - 1) % 7);
    }

    private static double[] day(int[] ymd, int offset) {
        LocalDate d = LocalDate.of(ymd[0], ymd[1], ymd[2]).plusDays(offset);
        return new double[] {d.getYear(), d.getMonthValue(), d.getDayOfMonth()};
    }

    private record Times(double sunrise, double sunset, double midday, double evening, double midnight,
                         double nextSunrise, double prevSunset) {}

    /** Special days for the date; see the long comment in panchang.mjs for the rules. */
    private static List<Special> specials(Times t, int weekday) {
        List<Special> out = new ArrayList<>();
        // monthAt: festivals never fall in an adhik month.
        java.util.function.DoubleToIntFunction monthAt = ms -> {
            LunarMonth m = lunarMonth(ms);
            return m.adhik() ? -1 : m.index();
        };
        java.util.function.Function<int[], Double> sunriseRule = set -> {
            if (contains(set, tithiNumber(t.sunrise()))) return t.sunrise();
            if (contains(set, tithiNumber(t.midday())) && !contains(set, tithiNumber(t.nextSunrise()))) {
                return t.midday();
            }
            return null;
        };

        Double ekadashi = sunriseRule.apply(new int[] {11, 26});
        if (ekadashi != null) {
            int m = monthAt.applyAsInt(ekadashi);
            boolean shukla = tithiNumber(ekadashi) == 11;
            if (m == 3 && shukla) out.add(vrat("देवशयनी (आषाढी) एकादशी", "Devshayani (Ashadhi) Ekadashi"));
            else if (m == 7 && shukla) out.add(vrat("प्रबोधिनी (कार्तिकी) एकादशी", "Prabodhini (Kartiki) Ekadashi"));
            else out.add(vrat("एकादशी", "Ekadashi"));
        }
        if (tithiNumber(t.evening()) == 19) {
            out.add(weekday == 2 ? vrat("अंगारकी संकष्टी चतुर्थी", "Angarki Sankashti Chaturthi")
                : vrat("संकष्टी चतुर्थी", "Sankashti Chaturthi"));
        }
        if (tithiNumber(t.midday()) == 4) {
            out.add(monthAt.applyAsInt(t.midday()) == 5 ? vrat("गणेश चतुर्थी", "Ganesh Chaturthi")
                : vrat("विनायकी चतुर्थी", "Vinayaki Chaturthi"));
        }
        int atSunset = tithiNumber(t.sunset());
        if (atSunset == 13 || atSunset == 28) out.add(vrat("प्रदोष", "Pradosh"));
        Double purnima = sunriseRule.apply(new int[] {15});
        if (purnima != null) {
            out.add(monthAt.applyAsInt(purnima) == 3 ? vrat("गुरुपौर्णिमा", "Guru Purnima")
                : vrat("पौर्णिमा", "Purnima"));
        }
        if (sunriseRule.apply(new int[] {30}) != null) out.add(vrat("अमावस्या", "Amavasya"));
        if (tithiNumber(t.midday()) == 1 && monthAt.applyAsInt(t.midday()) == 0) {
            out.add(vrat("गुढीपाडवा", "Gudi Padwa"));
        }
        if (tithiNumber(t.midday()) == 9 && monthAt.applyAsInt(t.midday()) == 0) {
            out.add(vrat("रामनवमी", "Ram Navami"));
        }
        if (tithiNumber(t.midnight()) == 29 && monthAt.applyAsInt(t.midnight()) == 10) {
            out.add(vrat("महाशिवरात्री", "Maha Shivaratri"));
        }

        // Festivals (amanta months: 0 Chaitra ... 11 Phalguna). Tithi numbers 1-30.
        festival(out, monthAt, t.sunset(), new int[] {15}, 11, festival("होळी (होलिका दहन)", "Holi (Holika Dahan)"));
        festival(out, monthAt, sunriseRule.apply(new int[] {15}), new int[] {15}, 0,
            festival("हनुमान जयंती", "Hanuman Jayanti"));
        festival(out, monthAt, t.midday(), new int[] {3}, 1, festival("अक्षय्य तृतीया", "Akshaya Tritiya"));
        festival(out, monthAt, t.midday(), new int[] {5}, 4, festival("नागपंचमी", "Nag Panchami"));
        festival(out, monthAt, sunriseRule.apply(new int[] {15}), new int[] {15}, 4,
            festival("नारळी पौर्णिमा / रक्षाबंधन", "Narali Purnima / Raksha Bandhan"));
        festival(out, monthAt, t.midnight(), new int[] {23}, 4, festival("गोकुळाष्टमी", "Janmashtami"));
        festival(out, monthAt, t.midday(), new int[] {14}, 5, festival("अनंत चतुर्दशी", "Anant Chaturdashi"));
        festival(out, monthAt, sunriseRule.apply(new int[] {1}), new int[] {1}, 6,
            festival("नवरात्र प्रारंभ (घटस्थापना)", "Navratri begins (Ghatasthapana)"));
        festival(out, monthAt, t.midday(), new int[] {10}, 6, festival("दसरा (विजयादशमी)", "Dussehra (Vijayadashami)"));
        festival(out, monthAt, t.sunset(), new int[] {27}, 6, festival("वसुबारस", "Vasubaras"));
        festival(out, monthAt, t.sunset(), new int[] {28}, 6, festival("धनत्रयोदशी", "Dhantrayodashi"));
        festival(out, monthAt, t.sunrise(), new int[] {29}, 6, festival("नरक चतुर्दशी", "Narak Chaturdashi"));
        festival(out, monthAt, t.sunset(), new int[] {30}, 6, festival("लक्ष्मीपूजन", "Lakshmi Pujan"));
        festival(out, monthAt, t.sunrise(), new int[] {1}, 7,
            festival("दिवाळी पाडवा (बलिप्रतिपदा)", "Diwali Padwa (Balipratipada)"));
        festival(out, monthAt, t.midday(), new int[] {2}, 7, festival("भाऊबीज", "Bhaubeej"));
        // Makar Sankranti: the sun enters sidereal Makara (270 deg) after the
        // previous sunset and up to this sunset.
        if (Astro.sunSidereal(t.prevSunset()) < 270 && Astro.sunSidereal(t.sunset()) >= 270) {
            out.add(festival("मकरसंक्रांती", "Makar Sankranti"));
        }
        return out;
    }

    private static void festival(List<Special> out, java.util.function.DoubleToIntFunction monthAt,
                                 Double ms, int[] tithis, int month, Special name) {
        if (ms != null && contains(tithis, tithiNumber(ms)) && monthAt.applyAsInt(ms) == month) out.add(name);
    }

    private static boolean contains(int[] set, int v) {
        for (int s : set) if (s == v) return true;
        return false;
    }

    /** The numbers the muhurat rules need for one day (at sunrise): tithi 1..30, nakshatra 0..26, weekday (Sunday = 0). */
    public record DayNumbers(int tithi, int nakshatra, int weekday) {}

    public static DayNumbers dayNumbers(String date, String location) {
        Data.Location loc = Data.findLocation(location)
            .orElseThrow(() -> new IllegalArgumentException("unknown location: " + location));
        LocalDate ld = LocalDate.parse(date);
        double sunrise = Astro.sunriseSunset(ld.getYear(), ld.getMonthValue(), ld.getDayOfMonth(), loc.lat(), loc.lon()).sunrise();
        int tithi = (int) Math.floor(Astro.elongation(sunrise) / 12) + 1;
        int nakshatra = (int) Math.floor(Astro.moonSidereal(sunrise) / (360.0 / 27));
        return new DayNumbers(tithi, nakshatra, ld.getDayOfWeek().getValue() % 7);
    }

    /** Payload of the API's panchang card (version 1). Key order matches the Node service. */
    public static Map<String, Object> compute(String date, String location, String lang) {
        Data.Location loc = Data.findLocation(location)
            .orElseThrow(() -> new IllegalArgumentException("unknown location: " + location));
        LocalDate ld = LocalDate.parse(date);
        int y = ld.getYear();
        int mo = ld.getMonthValue();
        int d = ld.getDayOfMonth();
        double midnightLocal = Astro.utcMs(y, mo, d) - IST_MINUTES * 60000;

        Astro.SunTimes sun = Astro.sunriseSunset(y, mo, d, loc.lat(), loc.lon());
        double sunrise = sun.sunrise();
        double sunset = sun.sunset();
        int weekday = ld.getDayOfWeek().getValue() % 7; // Sunday = 0

        double e = Astro.elongation(sunrise);
        int num = (int) Math.floor(e / 12) + 1;
        String paksha = num <= 15 ? "shukla" : "krishna";
        int inPaksha = ((num - 1) % 15) + 1;
        String tithi = inPaksha == 15 ? (num == 15 ? Data.name("PURNIMA", lang) : Data.name("AMAVASYA", lang))
            : Data.name("TITHI", lang, inPaksha - 1);

        double moonSid = Astro.moonSidereal(sunrise);
        String nakshatra = Data.name("NAKSHATRA", lang, (int) Math.floor(moonSid / (360.0 / 27)));
        int yogaIdx = (int) Math.floor(((moonSid + Astro.sunSidereal(sunrise)) % 360) / (360.0 / 27));

        LunarMonth month = lunarMonth(sunrise);
        String monthName = (month.adhik() ? Data.name("ADHIK", lang) + " " : "") + Data.name("MONTH", lang, month.index());

        double part = (sunset - sunrise) / 8;
        double rahuStart = sunrise + RAHU_SLOT[weekday] * part;

        double[] next = day(new int[] {y, mo, d}, 1);
        double[] prev = day(new int[] {y, mo, d}, -1);
        Times times = new Times(
            sunrise, sunset,
            midnightLocal + 12 * 60 * 60000.0,
            midnightLocal + (21 * 60 + 30) * 60000.0,
            midnightLocal + (23 * 60 + 59) * 60000.0,
            Astro.sunriseSunset((int) next[0], (int) next[1], (int) next[2], loc.lat(), loc.lon()).sunrise(),
            Astro.sunriseSunset((int) prev[0], (int) prev[1], (int) prev[2], loc.lat(), loc.lon()).sunset());
        List<Special> found = specials(times, weekday);

        double mid = (sunrise + sunset) / 2;
        double thirtieth = (sunset - sunrise) / 30;

        Map<String, Object> out = new LinkedHashMap<>();
        out.put("tithi", tithi);
        out.put("paksha", paksha);
        out.put("nakshatra", nakshatra);
        out.put("yoga", Data.name("YOGA", lang, yogaIdx));
        out.put("karana", karanaName(e, lang));
        out.put("marathiMonth", monthName);
        out.put("sunrise", hhmm(sunrise));
        out.put("sunset", hhmm(sunset));
        out.put("rahukaal", hhmm(rahuStart) + "-" + hhmm(rahuStart + part));
        out.put("yamaganda", hhmm(sunrise + YAMAGANDA_SLOT[weekday] * part) + "-"
            + hhmm(sunrise + (YAMAGANDA_SLOT[weekday] + 1) * part));
        out.put("gulika", hhmm(sunrise + GULIKA_SLOT[weekday] * part) + "-"
            + hhmm(sunrise + (GULIKA_SLOT[weekday] + 1) * part));
        out.put("abhijit", hhmm(mid - thirtieth) + "-" + hhmm(mid + thirtieth));
        out.put("brahmaMuhurta", hhmm(sunrise - 96 * 60000.0) + "-" + hhmm(sunrise - 48 * 60000.0));
        out.put("moonRashi", Data.name("RASHI", lang, (int) Math.floor(moonSid / 30)));
        out.put("tithiEndsAt", localIso(Astro.tithiEnd(sunrise)));
        List<Map<String, Object>> sp = new ArrayList<>();
        for (Special s : found) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", s.name(lang));
            m.put("kind", s.kind());
            sp.add(m);
        }
        out.put("specials", sp);
        return out;
    }
}
