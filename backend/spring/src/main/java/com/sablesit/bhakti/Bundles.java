package com.sablesit.bhakti;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Builds the API's JSON documents (docs/api/openapi.yaml). Mirrors backend/api/handler.mjs. */
public final class Bundles {
    private Bundles() {}

    private static final Map<String, Integer> KIND_ORDER = Map.of("festival", 0, "event", 1, "birth", 2, "death", 3);

    private static Map<String, Object> card(String type, Object payload) {
        Map<String, Object> c = new LinkedHashMap<>();
        c.put("type", type);
        c.put("version", 1);
        c.put("payload", payload);
        return c;
    }

    /** Curated Dinvishesh for the date's month-day, best first, at most five. */
    static List<Map<String, Object>> dinvishesh(String date, String lang) {
        String monthDay = date.substring(5);
        List<JsonNode> rows = new ArrayList<>();
        for (JsonNode r : Data.DINVISHESH) {
            if (monthDay.equals(r.get("monthDay").asText()) && r.hasNonNull(lang)) rows.add(r);
        }
        rows.sort(Comparator
            .<JsonNode>comparingInt(r -> KIND_ORDER.get(r.get("kind").asText()))
            .thenComparing(Comparator.<JsonNode>comparingInt(r -> r.path("year").asInt(0)).reversed()));
        List<Map<String, Object>> items = new ArrayList<>();
        for (JsonNode r : rows.subList(0, Math.min(5, rows.size()))) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("kind", r.get("kind").asText());
            if (r.path("year").asInt(0) != 0) item.put("year", r.get("year").asInt());
            item.put("text", r.get(lang).asText());
            items.add(item);
        }
        return items;
    }

    public static Map<String, Object> bundle(String date, String lang, String rashi, String location) {
        List<Map<String, Object>> cards = new ArrayList<>();
        cards.add(card("panchang", Panchang.compute(date, location, lang)));
        cards.add(card("rashi_prediction", Forecasts.daily(date, rashi, lang)));
        String weekStart = Weeks.weekStartOf(date);
        Map<String, Object> weekly = new LinkedHashMap<>();
        weekly.put("weekStart", weekStart);
        weekly.put("weekEnd", Weeks.weekEndOf(weekStart));
        weekly.putAll(Forecasts.weekly(weekStart, rashi, lang));
        cards.add(card("rashi_weekly", weekly));
        List<Map<String, Object>> items = dinvishesh(date, lang);
        if (!items.isEmpty()) cards.add(card("dinvishesh", Map.of("items", items)));

        Map<String, Object> b = new LinkedHashMap<>();
        b.put("date", date);
        b.put("lang", lang);
        b.put("rashi", rashi);
        b.put("location", location);
        b.put("cards", cards);
        return b;
    }

    /** Month calendar: tithi and special days for every day of month (YYYY-MM). */
    @SuppressWarnings("unchecked")
    public static Map<String, Object> calendar(String month, String lang, String location) {
        int[] ym = {Integer.parseInt(month.substring(0, 4)), Integer.parseInt(month.substring(5, 7))};
        int count = java.time.YearMonth.of(ym[0], ym[1]).lengthOfMonth();
        List<Map<String, Object>> days = new ArrayList<>();
        for (int d = 1; d <= count; d++) {
            String date = String.format("%s-%02d", month, d);
            Map<String, Object> c = Panchang.compute(date, location, lang);
            Map<String, Object> day = new LinkedHashMap<>();
            day.put("date", date);
            day.put("tithi", c.get("tithi"));
            day.put("paksha", c.get("paksha"));
            day.put("marathiMonth", c.get("marathiMonth"));
            day.put("specials", c.get("specials"));
            days.add(day);
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("month", month);
        out.put("lang", lang);
        out.put("location", location);
        out.put("days", days);
        return out;
    }
}
