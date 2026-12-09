package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.Forecasts;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Review API. Auth is enforced by {@link AdminAuth}. */
@RestController
@RequestMapping("/admin/api")
public class AdminController {
    private final ForecastService forecasts;
    private final DinviseshService dinvishesh;

    private final DinviseshImporter importer;
    private final BackupService backup;
    private final StatusService statusService;
    private final com.sablesit.bhakti.voice.VoiceService voice;

    public AdminController(ForecastService forecasts, DinviseshService dinvishesh, DinviseshImporter importer,
                           BackupService backup, com.sablesit.bhakti.voice.VoiceService voice,
                           StatusService statusService) {
        this.statusService = statusService;
        this.voice = voice;
        this.importer = importer;
        this.backup = backup;
        this.forecasts = forecasts;
        this.dinvishesh = dinvishesh;
    }

    private static void checkRashi(String rashi) {
        if (!Forecasts.RASHIS.contains(rashi)) throw new IllegalArgumentException("unknown rashi: " + rashi);
    }

    private static void checkPeriod(String period, String key) {
        if (!ForecastEntry.DAY.equals(period) && !ForecastEntry.WEEK.equals(period) && !ForecastEntry.MONTH.equals(period)) {
            throw new IllegalArgumentException("period must be day, week or month");
        }
        try {
            LocalDate.parse(key);
        } catch (java.time.format.DateTimeParseException e) {
            throw new IllegalArgumentException("key must be YYYY-MM-DD");
        }
    }

    // ---- forecasts ----------------------------------------------------------

    /** Entries for a date (period=day) or a week's Monday (period=week). */
    @GetMapping("/entries")
    public Map<String, Object> entries(@RequestParam(defaultValue = "day") String period,
                                       @RequestParam String key) {
        checkPeriod(period, key);
        return Map.of("entries", forecasts.list(period, key));
    }

    @GetMapping("/entries/pending")
    public Map<String, Object> pending() {
        return Map.of("entries", forecasts.listByStatus(ForecastEntry.DRAFT));
    }

    @PutMapping("/entries/{period}/{key}/{rashi}")
    public ObjectNode edit(@PathVariable String period, @PathVariable String key, @PathVariable String rashi,
                           @RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        checkPeriod(period, key);
        checkRashi(rashi);
        return forecasts.edit(period, key, rashi, body.get("content"), reviewer(req, body));
    }

    @PostMapping("/entries/{period}/{key}/{rashi}/approve")
    public ObjectNode approve(@PathVariable String period, @PathVariable String key, @PathVariable String rashi,
                              @RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        checkPeriod(period, key);
        checkRashi(rashi);
        return forecasts.approve(period, key, rashi, reviewer(req, body));
    }

    @PostMapping("/entries/{period}/{key}/{rashi}/reject")
    public ObjectNode reject(@PathVariable String period, @PathVariable String key, @PathVariable String rashi,
                             @RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        checkPeriod(period, key);
        checkRashi(rashi);
        return forecasts.reject(period, key, rashi, reviewer(req, body), body.path("reason").asText(null));
    }

    /** Drafts a day or a week now (the nightly job does this automatically when enabled). */
    @PostMapping("/draft")
    public Map<String, Object> draft(@RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        String period = body.path("period").asText("day");
        String key = body.path("key").asText("");
        checkPeriod(period, key);
        boolean force = body.path("force").asBoolean(false);
        var r = ForecastEntry.MONTH.equals(period) ? forecasts.draftMonth(key, force)
            : ForecastEntry.WEEK.equals(period) ? forecasts.draftWeek(key, force) : forecasts.draftDay(key, force);
        return Map.of("created", r.created(), "skipped", r.skipped(), "failed", r.failed());
    }

    /** Queues, upcoming coverage gaps, provider and job health. */
    @GetMapping("/status")
    public Map<String, Object> status(@RequestParam(defaultValue = "7") int days) {
        if (days < 1 || days > 14) throw new IllegalArgumentException("days must be 1..14");
        return statusService.status(days);
    }

    /** Recent review activity (who edited, approved or rejected what), newest first. */
    @GetMapping("/activity")
    public Map<String, Object> activity(@RequestParam(defaultValue = "50") int limit) {
        if (limit < 1 || limit > 200) throw new IllegalArgumentException("limit must be 1..200");
        List<ObjectNode> events = new java.util.ArrayList<>(forecasts.activity(200));
        for (DinviseshItem i : dinvishesh.recentlyReviewed()) {
            ObjectNode n = com.fasterxml.jackson.databind.node.JsonNodeFactory.instance.objectNode();
            n.put("type", "dinvishesh");
            n.put("at", i.getReviewedAt().toString());
            n.put("by", i.getReviewedBy());
            n.put("action", DinviseshItem.APPROVED.equals(i.getStatus()) ? "approve" : "reject");
            n.put("id", i.getId());
            n.put("monthDay", i.getMonthDay());
            events.add(n);
        }
        // Compare as instants: "…:15Z" must not sort after "…:15.960Z" as text would.
        events.sort((x, y) -> java.time.Instant.parse(y.get("at").asText()).compareTo(java.time.Instant.parse(x.get("at").asText())));
        return Map.of("events", events.size() > limit ? events.subList(0, limit) : events);
    }

    // ---- voice -------------------------------------------------------------------

    /** Renders audio for approved days. Body: {from?, days?, locations?, maxNew?}. */
    @PostMapping("/voice/render")
    public Map<String, Object> voiceRender(@RequestBody JsonNode body) {
        String from = body.path("from").asText(java.time.LocalDate.now(java.time.ZoneId.of("Asia/Kolkata")).toString());
        int days = body.path("days").asInt(7);
        int maxNew = body.path("maxNew").asInt(300);
        if (days < 1 || days > 14 || maxNew < 0) throw new IllegalArgumentException("days must be 1..14 and maxNew >= 0");
        try {
            java.time.LocalDate.parse(from);
        } catch (java.time.format.DateTimeParseException e) {
            throw new IllegalArgumentException("from must be YYYY-MM-DD");
        }
        List<String> locations = new java.util.ArrayList<>();
        if (body.path("locations").isArray()) body.get("locations").forEach(n -> locations.add(n.asText()));
        if (locations.isEmpty()) locations.add("pune");
        for (String l : locations) {
            if (com.sablesit.bhakti.Data.findLocation(l).isEmpty()) throw new IllegalArgumentException("unknown location: " + l);
        }
        try {
            var r = voice.render(from, days, locations, maxNew);
            return Map.of("rendered", r.rendered(), "existing", r.existing(), "noForecast", r.noForecast(),
                "failed", r.failed(), "capped", r.capped());
        } catch (IllegalStateException e) {
            throw new org.springframework.web.server.ResponseStatusException(HttpStatus.CONFLICT, e.getMessage());
        }
    }

    // ---- backup ------------------------------------------------------------------

    /** The whole review state as JSON (statuses and history included). */
    @GetMapping("/export")
    public JsonNode export() {
        return backup.export();
    }

    /** Restores an export. Existing rows are kept unless ?overwrite=true. */
    @PostMapping("/import")
    public Map<String, Object> restore(@RequestBody JsonNode doc, @RequestParam(defaultValue = "false") boolean overwrite) {
        var r = backup.restore(doc, overwrite);
        return Map.of("added", r.added(), "replaced", r.replaced(), "kept", r.kept(), "rejected", r.rejected());
    }

    // ---- dinvishesh ------------------------------------------------------------

    /** Imports Wikipedia candidates for a day (as PENDING). Body: {monthDay: "MM-DD", source: "mr"|"en"|"both"}. */
    @PostMapping("/dinvishesh/import")
    public Map<String, Object> dinviseshImport(@RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) throws java.io.IOException {
        String monthDay = body.path("monthDay").asText("");
        String source = body.path("source").asText("both");
        var results = new java.util.ArrayList<Map<String, Object>>();
        for (String s : source.equals("both") ? List.of("mr", "en") : List.of(source)) {
            results.add(importer.importDay(monthDay, s));
        }
        return Map.of("results", results);
    }

    @GetMapping("/dinvishesh")
    public Map<String, Object> dinviseshList(@RequestParam(defaultValue = "pending") String status) {
        List<DinviseshItem> items = dinvishesh.listByStatus(status.toUpperCase());
        return Map.of("items", items.stream().map(this::view).toList());
    }

    @PostMapping("/dinvishesh/{id}/approve")
    public Map<String, Object> dinviseshApprove(@PathVariable String id, @RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        return view(dinvishesh.approve(id, reviewer(req, body)));
    }

    @PostMapping("/dinvishesh/{id}/reject")
    public Map<String, Object> dinviseshReject(@PathVariable String id, @RequestBody JsonNode body, jakarta.servlet.http.HttpServletRequest req) {
        return view(dinvishesh.reject(id, reviewer(req, body)));
    }

    private Map<String, Object> view(DinviseshItem i) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", i.getId());
        m.put("monthDay", i.getMonthDay());
        m.put("kind", i.getKind());
        m.put("year", i.getYear());
        m.put("mr", i.getTextMr());
        m.put("en", i.getTextEn());
        m.put("origin", i.getOrigin());
        m.put("source", i.getSourceName());
        m.put("sourceUrl", i.getSourceUrl());
        m.put("license", i.getLicense());
        m.put("status", i.getStatus().toLowerCase());
        m.put("reviewedBy", i.getReviewedBy());
        return m;
    }

    /** A named-token reviewer wins over whatever name the request claims. */
    private static String reviewer(jakarta.servlet.http.HttpServletRequest req, JsonNode body) {
        Object named = req.getAttribute(AdminAuth.REVIEWER_ATTR);
        return named != null ? named.toString() : body.path("reviewer").asText(null);
    }

    // ---- errors ----------------------------------------------------------------

    @ExceptionHandler(ForecastService.ReviewException.class)
    ResponseEntity<Map<String, String>> review(ForecastService.ReviewException e) {
        return ResponseEntity.status(e.isNotFound() ? HttpStatus.NOT_FOUND : HttpStatus.BAD_REQUEST)
            .body(Map.of("error", e.getMessage()));
    }

    @ExceptionHandler(java.io.IOException.class)
    ResponseEntity<Map<String, String>> upstream(java.io.IOException e) {
        return ResponseEntity.status(HttpStatus.BAD_GATEWAY).body(Map.of("error", String.valueOf(e.getMessage())));
    }

    @ExceptionHandler({IllegalArgumentException.class, org.springframework.web.bind.MissingServletRequestParameterException.class,
        org.springframework.http.converter.HttpMessageNotReadableException.class})
    ResponseEntity<Map<String, String>> bad(Exception e) {
        return ResponseEntity.badRequest().body(Map.of("error", String.valueOf(e.getMessage())));
    }
}
