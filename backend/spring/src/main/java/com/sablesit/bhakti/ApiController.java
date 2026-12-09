package com.sablesit.bhakti;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** GET /v1/bundle, /v1/bundles, /v1/calendar. Bad input is a 400 with {"error": "..."}. */
@RestController
public class ApiController {
    private final Bundles bundles;

    private final com.sablesit.bhakti.voice.VoiceService voice;

    public ApiController(Bundles bundles, com.sablesit.bhakti.voice.VoiceService voice) {
        this.voice = voice;
        this.bundles = bundles;
    }

    private static final List<String> LANGS = List.of("mr", "en");
    private static final Pattern MONTH = Pattern.compile("^\\d{4}-(0[1-9]|1[0-2])$");
    private static final Pattern DATE = Pattern.compile("^\\d{4}-\\d{2}-\\d{2}$");

    /** A request problem reported to the client. */
    static final class BadRequest extends RuntimeException {
        BadRequest(String message) {
            super(message);
        }
    }

    /** The Panchang is only meaningful (and tested) for this span of years. */
    static final int MIN_YEAR = 1950;
    static final int MAX_YEAR = 2100;

    private static void checkYear(int year) {
        if (year < MIN_YEAR || year > MAX_YEAR) {
            throw new BadRequest("year must be between " + MIN_YEAR + " and " + MAX_YEAR);
        }
    }

    private static String date(String s) {
        if (s == null || !DATE.matcher(s).matches()) throw new BadRequest("date must be YYYY-MM-DD");
        try {
            checkYear(LocalDate.parse(s).getYear());
        } catch (DateTimeParseException e) {
            throw new BadRequest("date must be YYYY-MM-DD");
        }
        return s;
    }

    private static String lang(String s) {
        if (!LANGS.contains(s)) throw new BadRequest("lang must be one of " + String.join(", ", LANGS));
        return s;
    }

    private static String rashi(String s) {
        if (s == null || !Forecasts.RASHIS.contains(s)) throw new BadRequest("rashi is missing or unknown");
        return s;
    }

    private static String location(String s) {
        if (Data.findLocation(s).isEmpty()) {
            throw new BadRequest("location must be one of "
                + Data.LOCATIONS.stream().map(Data.Location::key).collect(Collectors.joining(", ")));
        }
        return s;
    }

    /** Server-rendered audio, addressed by content key, so it can be cached forever. */
    @GetMapping("/v1/audio/{file}")
    public org.springframework.http.ResponseEntity<org.springframework.core.io.Resource> audio(@PathVariable String file) {
        String key = file.endsWith(".mp3") ? file.substring(0, file.length() - 4) : "";
        if (!com.sablesit.bhakti.voice.VoiceStore.validKey(key) || !voice.store().exists(key)) {
            return org.springframework.http.ResponseEntity.notFound().build();
        }
        return org.springframework.http.ResponseEntity.ok()
            .contentType(org.springframework.http.MediaType.parseMediaType("audio/mpeg"))
            .header("Cache-Control", "public, max-age=31536000, immutable")
            .body(new org.springframework.core.io.FileSystemResource(voice.store().path(key)));
    }

    @GetMapping("/v1/bundle")
    public Map<String, Object> bundle(@RequestParam(required = false) String date,
                                      @RequestParam(defaultValue = "mr") String lang,
                                      @RequestParam(required = false) String rashi,
                                      @RequestParam(defaultValue = "pune") String location) {
        return bundles.bundle(date(date), lang(lang), rashi(rashi), location(location));
    }

    @GetMapping("/v1/bundles")
    public Map<String, Object> bundleRange(@RequestParam(required = false) String date,
                                       @RequestParam(defaultValue = "7") String days,
                                       @RequestParam(defaultValue = "mr") String lang,
                                       @RequestParam(required = false) String rashi,
                                       @RequestParam(defaultValue = "pune") String location) {
        String d = date(date);
        String l = lang(lang);
        String r = rashi(rashi);
        String loc = location(location);
        int n;
        try {
            n = Integer.parseInt(days);
        } catch (NumberFormatException e) {
            throw new BadRequest("days must be 1..14");
        }
        if (n < 1 || n > 14) throw new BadRequest("days must be 1..14");
        List<Map<String, Object>> out = new ArrayList<>();
        for (int i = 0; i < n; i++) out.add(bundles.bundle(Weeks.addDays(d, i), l, r, loc));
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("bundles", out);
        return body;
    }

    /** Day-by-day muhurat ratings for starting an activity (simplified general rules). */
    @GetMapping("/v1/muhurat")
    public Map<String, Object> muhurat(@RequestParam(required = false) String date,
                                       @RequestParam(required = false) String activity,
                                       @RequestParam(defaultValue = "30") String days,
                                       @RequestParam(defaultValue = "mr") String lang,
                                       @RequestParam(defaultValue = "pune") String location) {
        String d = date(date);
        if (activity == null || !Muhurat.knownActivity(activity)) {
            throw new BadRequest("activity must be one of venture, vehicle, home, education");
        }
        int n;
        try {
            n = Integer.parseInt(days);
        } catch (NumberFormatException e) {
            throw new BadRequest("days must be 1..60");
        }
        if (n < 1 || n > 60) throw new BadRequest("days must be 1..60");
        checkYear(LocalDate.parse(Weeks.addDays(d, n)).getYear());
        return Muhurat.find(d, n, activity, lang(lang), location(location));
    }

    @GetMapping("/v1/calendar")
    public Map<String, Object> calendar(@RequestParam(required = false) String month,
                                        @RequestParam(defaultValue = "mr") String lang,
                                        @RequestParam(defaultValue = "pune") String location) {
        if (month == null || !MONTH.matcher(month).matches()) throw new BadRequest("month must be YYYY-MM");
        checkYear(Integer.parseInt(month.substring(0, 4)));
        return Bundles.calendar(month, lang(lang), location(location));
    }

    @org.springframework.web.bind.annotation.ExceptionHandler(BadRequest.class)
    ResponseEntity<Map<String, String>> badRequest(BadRequest e) {
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
    }
}
