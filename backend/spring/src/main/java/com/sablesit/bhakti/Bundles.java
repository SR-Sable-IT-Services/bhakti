package com.sablesit.bhakti;

import com.sablesit.bhakti.content.DinviseshItem;
import com.sablesit.bhakti.content.DinviseshService;
import com.sablesit.bhakti.content.ForecastEntry;
import com.sablesit.bhakti.content.ForecastService;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.stereotype.Service;

/** Builds the API's JSON documents (docs/api/openapi.yaml). Mirrors backend/api/handler.mjs. */
@Service
public class Bundles {
    private final ForecastService forecasts;
    private final DinviseshService dinvishesh;

    private final com.sablesit.bhakti.voice.VoiceService voice;

    public Bundles(ForecastService forecasts, DinviseshService dinvishesh,
                   com.sablesit.bhakti.voice.VoiceService voice) {
        this.forecasts = forecasts;
        this.dinvishesh = dinvishesh;
        this.voice = voice;
    }

    private static final com.fasterxml.jackson.databind.ObjectMapper MAPPER = new com.fasterxml.jackson.databind.ObjectMapper();
    private static final com.fasterxml.jackson.core.type.TypeReference<LinkedHashMap<String, Object>> MAP_TYPE =
        new com.fasterxml.jackson.core.type.TypeReference<>() {};

    private static Map<String, Object> card(String type, Object payload) {
        Map<String, Object> c = new LinkedHashMap<>();
        c.put("type", type);
        c.put("version", 1);
        c.put("payload", payload);
        return c;
    }

    /** Approved Dinvishesh items for the date, shaped as in the API. */
    private List<Map<String, Object>> dinviseshItems(String date, String lang) {
        List<Map<String, Object>> items = new ArrayList<>();
        for (DinviseshItem i : dinvishesh.approved(date.substring(5), lang)) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("kind", i.getKind());
            if (i.getYear() != null && i.getYear() != 0) item.put("year", i.getYear());
            item.put("text", DinviseshService.text(i, lang));
            if (i.getLicense() != null && !i.getLicense().isBlank()) {
                item.put("source", i.getSourceName());
                item.put("sourceUrl", i.getSourceUrl());
            }
            items.add(item);
        }
        return items;
    }

    /** The weekday deity with a short mantra and its meaning (data/devotion.json), in the request language. */
    static java.util.Optional<Map<String, Object>> devotion(String date, String lang) {
        com.fasterxml.jackson.databind.JsonNode d =
            Data.DEVOTION.get(String.valueOf(java.time.LocalDate.parse(date).getDayOfWeek().getValue()));
        if (d == null) return java.util.Optional.empty();
        String l = "mr".equals(lang) ? "mr" : "en";
        Map<String, Object> p = new LinkedHashMap<>();
        p.put("deity", d.get("deity").get(l).asText());
        p.put("mantra", d.get("mantra").asText());
        p.put("meaning", d.get("meaning").get(l).asText());
        return java.util.Optional.of(p);
    }

    public Map<String, Object> bundle(String date, String lang, String rashi, String location) {
        List<Map<String, Object>> cards = new ArrayList<>();
        cards.add(card("panchang", Panchang.compute(date, location, lang)));
        // Only reviewed (approved) forecasts are ever served; otherwise the card is omitted.
        forecasts.approvedContent(ForecastEntry.DAY, date, rashi, lang)
            .ifPresent(c -> cards.add(card("rashi_prediction", MAPPER.convertValue(c, MAP_TYPE))));
        String weekStart = Weeks.weekStartOf(date);
        forecasts.approvedContent(ForecastEntry.WEEK, weekStart, rashi, lang).ifPresent(c -> {
            Map<String, Object> weekly = new LinkedHashMap<>();
            weekly.put("weekStart", weekStart);
            weekly.put("weekEnd", Weeks.weekEndOf(weekStart));
            weekly.putAll(MAPPER.convertValue(c, MAP_TYPE));
            cards.add(card("rashi_weekly", weekly));
        });
        List<Map<String, Object>> items = dinviseshItems(date, lang);
        if (!items.isEmpty()) cards.add(card("dinvishesh", Map.of("items", items)));
        // Last, so the positions of the older cards never change for existing clients.
        devotion(date, lang).ifPresent(p -> cards.add(card("devotion", p)));
        String monthStart = date.substring(0, 8) + "01";
        forecasts.approvedContent(ForecastEntry.MONTH, monthStart, rashi, lang).ifPresent(c -> {
            Map<String, Object> monthly = new LinkedHashMap<>();
            monthly.put("month", monthStart.substring(0, 7));
            monthly.putAll(MAPPER.convertValue(c, MAP_TYPE));
            cards.add(card("rashi_monthly", monthly));
        });

        Map<String, Object> b = new LinkedHashMap<>();
        b.put("date", date);
        b.put("lang", lang);
        b.put("rashi", rashi);
        b.put("location", location);
        b.put("cards", cards);
        voice.attach(b);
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
