package com.sablesit.bhakti;

import com.fasterxml.jackson.databind.JsonNode;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Rates days for starting something (data/muhurat.json: simplified general rules, to be reviewed by
 * an astrologer) and suggests a time window that avoids Rahu Kaal, Yamaganda and Gulika.
 */
public final class Muhurat {
    private Muhurat() {}

    public static boolean knownActivity(String activity) {
        return Data.MUHURAT.get("activities").has(activity);
    }

    private static Set<Integer> set(String key) {
        Set<Integer> out = new java.util.HashSet<>();
        Data.MUHURAT.get(key).forEach(n -> out.add(n.asInt()));
        return out;
    }

    private static String t(String key, String lang) {
        return Data.MUHURAT.get("text").get(key).get(lang).asText();
    }

    /** One day's rating: "good", "fair" or "avoid", the reasons in the language, and the best time window. */
    public static Map<String, Object> rateDay(String date, String activity, String lang, String location) {
        Panchang.DayNumbers n = Panchang.dayNumbers(date, location);
        boolean amavasya = n.tithi() == 30;
        int inPaksha = amavasya ? 15 : ((n.tithi() - 1) % 15) + 1;
        Set<Integer> goodWeekdays = new java.util.HashSet<>();
        Data.MUHURAT.get("activities").get(activity).get("goodWeekdays").forEach(w -> goodWeekdays.add(w.asInt()));

        List<String> good = new ArrayList<>();
        List<String> bad = new ArrayList<>();
        if (amavasya) bad.add(t("amavasya", lang));
        else if (set("goodTithis").contains(inPaksha)) good.add(t("tithiGood", lang));
        else if (set("avoidTithis").contains(inPaksha)) bad.add(t("tithiAvoid", lang));
        if (set("goodNakshatras").contains(n.nakshatra())) good.add(t("nakshatraGood", lang));
        else if (set("avoidNakshatras").contains(n.nakshatra())) bad.add(t("nakshatraAvoid", lang));
        if (set("avoidWeekdays").contains(n.weekday())) bad.add(t("weekdayAvoid", lang));
        else if (goodWeekdays.contains(n.weekday())) good.add(t("weekdayGood", lang));

        String rating = bad.size() >= 2 ? "avoid" : bad.isEmpty() && good.size() >= 2 ? "good" : "fair";
        Map<String, Object> panchang = Panchang.compute(date, location, lang);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("date", date);
        out.put("rating", rating);
        out.put("tithi", panchang.get("tithi"));
        out.put("nakshatra", panchang.get("nakshatra"));
        List<String> reasons = new ArrayList<>(good);
        reasons.addAll(bad);
        out.put("reasons", reasons);
        out.put("avoidTimes", List.of(panchang.get("rahukaal"), panchang.get("yamaganda"), panchang.get("gulika")));
        out.put("bestTime", bestWindow(panchang));
        return out;
    }

    /** Abhijit if it is clear of the bad periods, else the first clear hour between sunrise+1h and sunset-1h; null if none. */
    static String bestWindow(Map<String, Object> panchang) {
        int[][] bad = {range((String) panchang.get("rahukaal")), range((String) panchang.get("yamaganda")),
            range((String) panchang.get("gulika"))};
        int[] abhijit = range((String) panchang.get("abhijit"));
        if (clear(abhijit[0], abhijit[1], bad)) return fmt(abhijit[0]) + "-" + fmt(abhijit[1]);
        int from = minutes((String) panchang.get("sunrise")) + 60;
        int to = minutes((String) panchang.get("sunset")) - 60;
        for (int s = from; s + 60 <= to; s += 15) {
            if (clear(s, s + 60, bad)) return fmt(s) + "-" + fmt(s + 60);
        }
        return null;
    }

    private static boolean clear(int start, int end, int[][] bad) {
        for (int[] b : bad) if (start < b[1] && b[0] < end) return false;
        return true;
    }

    private static int minutes(String hhmm) {
        return Integer.parseInt(hhmm.substring(0, 2)) * 60 + Integer.parseInt(hhmm.substring(3, 5));
    }

    private static int[] range(String r) {
        return new int[] {minutes(r.substring(0, 5)), minutes(r.substring(6, 11))};
    }

    private static String fmt(int m) {
        return String.format("%02d:%02d", m / 60, m % 60);
    }

    /** The whole response for [days] days from [from]. */
    public static Map<String, Object> find(String from, int days, String activity, String lang, String location) {
        List<Map<String, Object>> list = new ArrayList<>();
        LocalDate start = LocalDate.parse(from);
        for (int i = 0; i < days; i++) list.add(rateDay(start.plusDays(i).toString(), activity, lang, location));
        JsonNode a = Data.MUHURAT.get("activities").get(activity);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("activity", activity);
        out.put("activityName", a.get("name").get(lang).asText());
        out.put("from", from);
        out.put("lang", lang);
        out.put("location", location);
        out.put("disclaimer", t("disclaimer", lang));
        out.put("days", list);
        return out;
    }
}
