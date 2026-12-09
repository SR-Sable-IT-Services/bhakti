package com.sablesit.bhakti;

import com.fasterxml.jackson.databind.JsonNode;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Development forecasts: facts from the Panchang plus the fixed template wording
 * (backend/content/providers/template.mjs). In this dev service every date is
 * treated as already reviewed. Production content goes through human review
 * (see backend/firebase); this class is the "template provider" only.
 */
public final class Forecasts {
    private Forecasts() {}

    public static final List<String> RASHIS = List.of("mesha", "vrishabha", "mithuna", "karka", "simha",
        "kanya", "tula", "vrishchika", "dhanu", "makara", "kumbha", "meena");
    private static final List<Integer> FAVOURABLE_HOUSES = List.of(1, 3, 6, 7, 10, 11);
    private static final String[] WEEKDAY = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"};
    private static final Map<String, String> WEEKDAY_MR = Map.of(
        "Sunday", "रविवार", "Monday", "सोमवार", "Tuesday", "मंगळवार", "Wednesday", "बुधवार",
        "Thursday", "गुरुवार", "Friday", "शुक्रवार", "Saturday", "शनिवार");
    /**
     * Forecasts are keyed by (date, rashi), not city, so their facts always use this
     * reference city (as the content pipeline does); only Panchang varies by city.
     */
    static final String REFERENCE_CITY = "pune";

    /** Grounding facts for one (date, rashi). */
    record Facts(String date, String weekday, int rashiIndex, int moonHouse, String chandraBala,
                 List<String> specialsEn, List<String> specialsMr) {}

    @SuppressWarnings("unchecked")
    static Facts facts(String date, String rashi) {
        String location = REFERENCE_CITY;
        int rashiIndex = RASHIS.indexOf(rashi);
        LocalDate ld = LocalDate.parse(date);
        Data.Location loc = Data.findLocation(location).orElseThrow();
        double sunrise = Astro.sunriseSunset(ld.getYear(), ld.getMonthValue(), ld.getDayOfMonth(),
            loc.lat(), loc.lon()).sunrise();
        int morningSign = (int) Math.floor(Astro.moonSidereal(sunrise) / 30);
        int house = ((morningSign - rashiIndex + 12) % 12) + 1;
        Map<String, Object> en = Panchang.compute(date, location, "en");
        Map<String, Object> mr = Panchang.compute(date, location, "mr");
        return new Facts(date, WEEKDAY[ld.getDayOfWeek().getValue() % 7], rashiIndex, house,
            FAVOURABLE_HOUSES.contains(house) ? "favourable" : "challenging",
            names((List<Map<String, Object>>) en.get("specials")),
            names((List<Map<String, Object>>) mr.get("specials")));
    }

    private static List<String> names(List<Map<String, Object>> specials) {
        List<String> out = new ArrayList<>();
        for (Map<String, Object> s : specials) out.add((String) s.get("name"));
        return out;
    }

    private static JsonNode t(String table, String lang) {
        return Data.TEMPLATES.get(table).get(lang);
    }

    /** The rashi_prediction payload for one language. */
    public static Map<String, Object> daily(String date, String rashi, String lang) {
        Facts f = facts(date, rashi);
        int day = Integer.parseInt(date.substring(8, 10));
        String bala = f.chandraBala();
        Map<String, Object> out = new LinkedHashMap<>();
        List<String> names = lang.equals("mr") ? f.specialsMr() : f.specialsEn();
        String special = names.isEmpty() ? null : names.get(0);
        String theme = Data.TEMPLATES.get("THEME").get(lang).get(f.moonHouse() - 1).asText();
        out.put("headline", Data.TEMPLATES.get("FRAME").get(bala).get(lang).get(day % 2).asText());
        out.put("overall", special == null ? theme : special + ". " + theme);
        putPool(out, bala, lang);
        out.put("luckyColour", Data.TEMPLATES.get("COLOURS").get(lang).get(f.weekday()).asText());
        out.put("luckyNumber", ((f.rashiIndex() + day) % 9) + 1);
        return out;
    }

    private static void putPool(Map<String, Object> out, String bala, String lang) {
        Iterator<Map.Entry<String, JsonNode>> it = Data.TEMPLATES.get("POOL").get(bala).get(lang).properties().iterator();
        while (it.hasNext()) {
            Map.Entry<String, JsonNode> e = it.next();
            out.put(e.getKey(), e.getValue().asText());
        }
    }

    /** The rashi_weekly payload (without weekStart/weekEnd) for the Monday-based week. */
    public static Map<String, Object> weekly(String weekStart, String rashi, String lang) {
        List<Facts> days = new ArrayList<>();
        for (int i = 0; i < 7; i++) {
            days.add(facts(Weeks.addDays(weekStart, i), rashi));
        }
        List<String> favourable = new ArrayList<>();
        List<String> challenging = new ArrayList<>();
        for (Facts f : days) (f.chandraBala().equals("favourable") ? favourable : challenging).add(f.weekday());
        boolean good = favourable.size() >= 4;
        String spWeekday = null;
        String spName = null;
        String spNameMr = null;
        for (Facts f : days) {
            if (!f.specialsEn().isEmpty()) {
                spWeekday = f.weekday();
                spName = f.specialsEn().get(0);
                spNameMr = f.specialsMr().isEmpty() ? spName : f.specialsMr().get(0);
                break;
            }
        }
        boolean mr = lang.equals("mr");
        String headline = good ? (mr ? "सुखद आठवडा" : "A supportive week")
            : (mr ? "संयमाचा आठवडा" : "A week for patience");
        String overall;
        if (mr) {
            overall = "सक्रिय कामासाठी योग्य दिवस: " + joinMr(favourable) + ". विश्रांतीसाठी: " + joinMr(challenging) + "."
                + (spWeekday == null ? "" : " " + WEEKDAY_MR.get(spWeekday) + ": " + spNameMr + ".");
        } else {
            overall = "Better for active work: " + String.join(", ", favourable) + ". Better for rest: "
                + String.join(", ", challenging) + "." + (spWeekday == null ? "" : " " + spWeekday + ": " + spName + ".");
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("headline", headline);
        out.put("overall", overall);
        putPool(out, good ? "favourable" : "challenging", lang);
        out.put("luckyColour", Data.TEMPLATES.get("COLOURS").get(lang).get(days.get(0).weekday()).asText());
        out.put("luckyNumber", (RASHIS.indexOf(rashi) % 9) + 1);
        return out;
    }

    /** The rashi_monthly payload (without month) for the calendar month of {@code monthStart} (YYYY-MM-01). */
    public static Map<String, Object> monthly(String monthStart, String rashi, String lang) {
        LocalDate first = LocalDate.parse(monthStart);
        int length = first.lengthOfMonth();
        int favourable = 0;
        List<String> notable = new ArrayList<>();
        for (int i = 0; i < length; i++) {
            Facts f = facts(first.plusDays(i).toString(), rashi);
            if (f.chandraBala().equals("favourable")) favourable++;
            List<String> names = lang.equals("mr") ? f.specialsMr() : f.specialsEn();
            if (!names.isEmpty() && notable.size() < 5) notable.add((i + 1) + ": " + names.get(0));
        }
        boolean good = favourable * 2 >= length;
        boolean mr = lang.equals("mr");
        String headline = good ? (mr ? "सुखद महिना" : "A supportive month") : (mr ? "संयमाचा महिना" : "A month for patience");
        String overall = mr
            ? "या महिन्यातील " + length + " दिवसांपैकी " + favourable + " दिवस सक्रिय कामासाठी अनुकूल आहेत; बाकी दिवस शांतपणे आणि संयमाने घ्यावेत."
            : favourable + " of the " + length + " days this month suit active work; take the others calmly and patiently.";
        if (!notable.isEmpty()) {
            overall += (mr ? " विशेष दिवस: " : " Notable days: ") + String.join(", ", notable) + ".";
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("headline", headline);
        out.put("overall", overall);
        putPool(out, good ? "favourable" : "challenging", lang);
        out.put("luckyColour", Data.TEMPLATES.get("COLOURS").get(lang).get(facts(monthStart, rashi).weekday()).asText());
        out.put("luckyNumber", (RASHIS.indexOf(rashi) + first.getMonthValue()) % 9 + 1);
        return out;
    }

    private static String joinMr(List<String> weekdays) {
        List<String> out = new ArrayList<>();
        for (String w : weekdays) out.add(WEEKDAY_MR.get(w));
        return String.join(", ", out);
    }

}
