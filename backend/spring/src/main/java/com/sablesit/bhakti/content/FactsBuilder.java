package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.Astro;
import com.sablesit.bhakti.Data;
import com.sablesit.bhakti.Forecasts;
import com.sablesit.bhakti.Panchang;
import com.sablesit.bhakti.Weeks;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Grounding facts shown to the model (port of backend/content/facts.mjs). The model is told to
 * use only these, so a reviewer can check the text against them. Always uses the reference city.
 */
public final class FactsBuilder {
    private static final List<Integer> FAVOURABLE_HOUSES = List.of(1, 3, 6, 7, 10, 11);
    private static final String[] HOUSE_THEME = {
        "self, confidence", "family, speech, savings", "effort, courage, siblings",
        "home, peace of mind", "intellect, learning, children", "daily work, competition",
        "partnerships, spouse", "delays, hidden matters, patience", "guidance, luck, travel",
        "career, responsibility", "gains, friends, fulfilled wishes", "expenses, rest, solitude"};
    private static final String[] WEEKDAY = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"};
    private static final double IST_MS = 330 * 60000.0;
    private static final String CITY = "pune";

    private final ObjectMapper mapper;

    public FactsBuilder(ObjectMapper mapper) {
        this.mapper = mapper;
    }

    @SuppressWarnings("unchecked")
    public ObjectNode day(String date, String rashi) {
        int rashiIndex = Forecasts.RASHIS.indexOf(rashi);
        if (rashiIndex < 0) throw new IllegalArgumentException("unknown rashi: " + rashi);
        LocalDate ld = LocalDate.parse(date);
        Data.Location loc = Data.findLocation(CITY).orElseThrow();
        int y = ld.getYear();
        int m = ld.getMonthValue();
        int d = ld.getDayOfMonth();
        double sunrise = Astro.sunriseSunset(y, m, d, loc.lat(), loc.lon()).sunrise();
        int morningSign = (int) Math.floor(Astro.moonSidereal(sunrise) / 30);
        double lateEvening = Astro.utcMs(y, m, d) + (23 * 60 + 59) * 60000.0 - IST_MS;
        int eveningSign = (int) Math.floor(Astro.moonSidereal(lateEvening) / 30);
        int house = ((morningSign - rashiIndex + 12) % 12) + 1;
        Map<String, Object> pan = Panchang.compute(date, CITY, "en");

        ObjectNode n = mapper.createObjectNode();
        n.put("date", date);
        n.put("weekday", WEEKDAY[ld.getDayOfWeek().getValue() % 7]);
        n.put("rashi", rashi);
        n.put("rashiIndex", rashiIndex);
        n.put("moonSignAtSunrise", Forecasts.RASHIS.get(morningSign));
        if (morningSign != eveningSign) n.put("moonChangesSignLaterToday", Forecasts.RASHIS.get(eveningSign));
        else n.putNull("moonChangesSignLaterToday");
        n.put("moonHouseFromRashi", house);
        n.put("houseTheme", HOUSE_THEME[house - 1]);
        n.put("chandraBala", FAVOURABLE_HOUSES.contains(house) ? "favourable" : "challenging");
        ObjectNode p = n.putObject("panchang");
        p.put("tithi", (String) pan.get("tithi"));
        p.put("paksha", (String) pan.get("paksha"));
        p.put("nakshatra", (String) pan.get("nakshatra"));
        p.put("yoga", (String) pan.get("yoga"));
        p.put("month", (String) pan.get("marathiMonth"));
        ArrayNode sp = p.putArray("specials");
        for (Map<String, Object> s : (List<Map<String, Object>>) pan.get("specials")) sp.add((String) s.get("name"));
        ArrayNode spMr = p.putArray("specialsMr");
        for (Map<String, Object> s : (List<Map<String, Object>>) Panchang.compute(date, CITY, "mr").get("specials")) {
            spMr.add((String) s.get("name"));
        }
        return n;
    }

    /** Month facts: counts of favourable days and the special days (compact, no per-day tithi list). */
    @SuppressWarnings("unchecked")
    public ObjectNode month(String monthStart, String rashi) {
        java.time.LocalDate first = java.time.LocalDate.parse(monthStart);
        if (first.getDayOfMonth() != 1) throw new IllegalArgumentException("monthStart must be the first of a month: " + monthStart);
        int favourable = 0;
        ArrayNode favDays = mapper.createArrayNode();
        ArrayNode specials = mapper.createArrayNode();
        for (int i = 0; i < first.lengthOfMonth(); i++) {
            String date = first.plusDays(i).toString();
            ObjectNode f = day(date, rashi);
            ObjectNode p = (ObjectNode) f.get("panchang");
            if (f.get("chandraBala").asText().equals("favourable")) {
                favourable++;
                favDays.add(i + 1);
            }
            List<Map<String, Object>> mr = (List<Map<String, Object>>) Panchang.compute(date, CITY, "mr").get("specials");
            for (int k = 0; k < p.get("specials").size(); k++) {
                ObjectNode s = specials.addObject();
                s.put("date", date);
                s.put("weekday", f.get("weekday").asText());
                String name = p.get("specials").get(k).asText();
                s.put("name", name);
                s.put("nameMr", k < mr.size() ? (String) mr.get(k).get("name") : name);
            }
        }
        ObjectNode n = mapper.createObjectNode();
        n.put("month", monthStart.substring(0, 7));
        n.put("daysInMonth", first.lengthOfMonth());
        n.put("rashi", rashi);
        n.put("rashiIndex", Forecasts.RASHIS.indexOf(rashi));
        n.put("favourableDayCount", favourable);
        n.set("favourableDayNumbers", favDays);
        n.set("specials", specials);
        return n;
    }

    @SuppressWarnings("unchecked")
    public ObjectNode week(String weekStart, String rashi) {
        if (!Weeks.weekStartOf(weekStart).equals(weekStart)) {
            throw new IllegalArgumentException("weekStart must be a Monday: " + weekStart);
        }
        ArrayNode days = mapper.createArrayNode();
        List<String> favourable = new ArrayList<>();
        List<String> challenging = new ArrayList<>();
        ArrayNode specials = mapper.createArrayNode();
        for (int i = 0; i < 7; i++) {
            String date = Weeks.addDays(weekStart, i);
            ObjectNode f = day(date, rashi);
            ObjectNode p = (ObjectNode) f.get("panchang");
            ObjectNode e = days.addObject();
            e.put("date", date);
            e.put("weekday", f.get("weekday").asText());
            e.put("chandraBala", f.get("chandraBala").asText());
            e.put("moonHouseFromRashi", f.get("moonHouseFromRashi").asInt());
            e.put("houseTheme", f.get("houseTheme").asText());
            e.put("tithi", p.get("tithi").asText());
            e.put("paksha", p.get("paksha").asText());
            e.put("nakshatra", p.get("nakshatra").asText());
            e.set("specials", p.get("specials"));
            (f.get("chandraBala").asText().equals("favourable") ? favourable : challenging).add(f.get("weekday").asText());
            List<Map<String, Object>> mr = (List<Map<String, Object>>) Panchang.compute(date, CITY, "mr").get("specials");
            for (int k = 0; k < p.get("specials").size(); k++) {
                ObjectNode s = specials.addObject();
                s.put("weekday", f.get("weekday").asText());
                s.put("date", date);
                String name = p.get("specials").get(k).asText();
                s.put("name", name);
                s.put("nameMr", k < mr.size() ? (String) mr.get(k).get("name") : name);
            }
        }
        ObjectNode n = mapper.createObjectNode();
        n.put("weekStart", weekStart);
        n.put("weekEnd", Weeks.weekEndOf(weekStart));
        n.put("rashi", rashi);
        n.put("rashiIndex", Forecasts.RASHIS.indexOf(rashi));
        n.set("favourableDays", mapper.valueToTree(favourable));
        n.set("challengingDays", mapper.valueToTree(challenging));
        n.set("specials", specials);
        n.set("days", days);
        return n;
    }
}
