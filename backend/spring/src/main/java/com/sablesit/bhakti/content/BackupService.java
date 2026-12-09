package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.Forecasts;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Backup and restore of the review state (forecast entries and Dinvishesh items, with their
 * history and statuses) as one JSON document. Import re-checks everything: an entry cannot come
 * back APPROVED unless it still passes today's validation.
 */
@Service
public class BackupService {
    static final int VERSION = 1;
    private final ForecastRepository forecasts;
    private final DinviseshRepository items;
    private final ObjectMapper mapper;

    public BackupService(ForecastRepository forecasts, DinviseshRepository items, ObjectMapper mapper) {
        this.forecasts = forecasts;
        this.items = items;
        this.mapper = mapper;
    }

    public record Result(int added, int replaced, int kept, List<String> rejected) {}

    @Transactional(readOnly = true)
    public ObjectNode export() {
        ObjectNode out = mapper.createObjectNode();
        out.put("version", VERSION);
        out.put("exportedAt", Instant.now().truncatedTo(ChronoUnit.SECONDS).toString());
        ArrayNode f = out.putArray("forecasts");
        for (ForecastEntry e : forecasts.findAll()) {
            ObjectNode n = f.addObject();
            n.put("period", e.period);
            n.put("key", e.periodKey);
            n.put("rashi", e.rashi);
            n.put("source", e.source);
            n.put("status", e.status);
            n.set("content", read(e.contentJson));
            n.set("history", read(e.historyJson));
            n.put("reviewedBy", e.reviewedBy);
            n.put("reviewedAt", e.reviewedAt == null ? null : e.reviewedAt.toString());
            n.put("createdAt", e.createdAt == null ? null : e.createdAt.toString());
            n.put("updatedAt", e.updatedAt == null ? null : e.updatedAt.toString());
        }
        ArrayNode d = out.putArray("dinvishesh");
        for (DinviseshItem i : items.findAll()) {
            ObjectNode n = d.addObject();
            n.put("id", i.id);
            n.put("monthDay", i.monthDay);
            n.put("kind", i.kind);
            if (i.year == null) n.putNull("year"); else n.put("year", i.year);
            n.put("mr", i.textMr);
            n.put("en", i.textEn);
            n.put("origin", i.origin);
            n.put("sourceName", i.sourceName);
            n.put("sourceUrl", i.sourceUrl);
            n.put("license", i.license);
            n.put("status", i.status);
            n.put("reviewedBy", i.reviewedBy);
            n.put("reviewedAt", i.reviewedAt == null ? null : i.reviewedAt.toString());
        }
        return out;
    }

    /** Restores a backup. Existing rows are kept unless {@code overwrite}. Bad rows are listed, not imported. */
    @Transactional
    public Result restore(JsonNode doc, boolean overwrite) {
        if (doc == null || doc.path("version").asInt(0) != VERSION) {
            throw new ForecastService.ReviewException("not a version " + VERSION + " backup", false);
        }
        int added = 0;
        int replaced = 0;
        int kept = 0;
        List<String> rejected = new ArrayList<>();

        for (JsonNode n : doc.path("forecasts")) {
            String where = n.path("period").asText() + " " + n.path("key").asText() + " " + n.path("rashi").asText();
            String problem = forecastProblem(n);
            if (problem != null) {
                rejected.add(where + ": " + problem);
                continue;
            }
            Optional<ForecastEntry> existing = forecasts.findByPeriodAndPeriodKeyAndRashi(
                n.get("period").asText(), n.get("key").asText(), n.get("rashi").asText());
            if (existing.isPresent() && !overwrite) {
                kept++;
                continue;
            }
            ForecastEntry e = existing.orElseGet(ForecastEntry::new);
            ContentValidator.Result v = ContentValidator.validate(n.get("content"));
            e.period = n.get("period").asText();
            e.periodKey = n.get("key").asText();
            e.rashi = n.get("rashi").asText();
            e.source = n.path("source").asText("restored");
            e.status = n.get("status").asText();
            e.contentJson = write(n.get("content"));
            e.errorsJson = write(v.errors());
            e.warningsJson = write(v.warnings());
            e.historyJson = write(n.path("history").isArray() ? n.get("history") : mapper.createArrayNode());
            e.reviewedBy = n.path("reviewedBy").asText(null);
            e.reviewedAt = instant(n.path("reviewedAt"));
            e.createdAt = orNow(instant(n.path("createdAt")));
            e.updatedAt = orNow(instant(n.path("updatedAt")));
            forecasts.save(e);
            if (existing.isPresent()) replaced++; else added++;
        }

        for (JsonNode n : doc.path("dinvishesh")) {
            DinviseshItem i = new DinviseshItem();
            i.id = n.path("id").asText("");
            i.monthDay = n.path("monthDay").asText("");
            i.kind = n.path("kind").asText("");
            i.year = n.hasNonNull("year") ? n.get("year").asInt() : null;
            i.textMr = n.path("mr").asText("");
            i.textEn = n.path("en").asText("");
            i.origin = n.path("origin").asText("restored");
            i.sourceName = n.path("sourceName").asText(null);
            i.sourceUrl = n.path("sourceUrl").asText(null);
            i.license = n.path("license").asText(null);
            i.status = n.path("status").asText("");
            i.reviewedBy = n.path("reviewedBy").asText(null);
            i.reviewedAt = instant(n.path("reviewedAt"));
            String problem = itemProblem(i);
            if (problem != null) {
                rejected.add("dinvishesh " + i.id + ": " + problem);
                continue;
            }
            boolean exists = items.existsById(i.id);
            if (exists && !overwrite) {
                kept++;
                continue;
            }
            items.save(i);
            if (exists) replaced++; else added++;
        }
        return new Result(added, replaced, kept, rejected);
    }

    private static String forecastProblem(JsonNode n) {
        String period = n.path("period").asText();
        if (!period.equals(ForecastEntry.DAY) && !period.equals(ForecastEntry.WEEK) && !period.equals(ForecastEntry.MONTH)) return "bad period";
        if (!n.path("key").asText().matches("\\d{4}-\\d{2}-\\d{2}")) return "bad key";
        if (!Forecasts.RASHIS.contains(n.path("rashi").asText())) return "unknown rashi";
        String status = n.path("status").asText();
        if (!List.of(ForecastEntry.DRAFT, ForecastEntry.APPROVED, ForecastEntry.REJECTED).contains(status)) return "bad status";
        if (!n.path("content").isObject()) return "missing content";
        if (status.equals(ForecastEntry.APPROVED) && !ContentValidator.validate(n.get("content")).errors().isEmpty()) {
            return "approved content no longer passes validation";
        }
        return null;
    }

    private static String itemProblem(DinviseshItem i) {
        if (i.id.isBlank()) return "missing id";
        if (!i.monthDay.matches("(0[1-9]|1[0-2])-(0[1-9]|[12]\\d|3[01])")) return "bad monthDay";
        if (!List.of(DinviseshItem.PENDING, DinviseshItem.APPROVED, DinviseshItem.REJECTED).contains(i.status)) return "bad status";
        if (i.status.equals(DinviseshItem.APPROVED)) {
            List<String> errors = ItemValidator.validate(i);
            if (!errors.isEmpty()) return "approved item fails validation: " + String.join("; ", errors);
        }
        return null;
    }

    private static Instant instant(JsonNode n) {
        return n.isTextual() && !n.asText().isBlank() ? Instant.parse(n.asText()) : null;
    }

    private static Instant orNow(Instant i) {
        return i != null ? i : Instant.now().truncatedTo(ChronoUnit.SECONDS);
    }

    private JsonNode read(String json) {
        try {
            return mapper.readTree(json);
        } catch (java.io.IOException ex) {
            throw new IllegalStateException("corrupt stored JSON", ex);
        }
    }

    private String write(Object v) {
        try {
            return mapper.writeValueAsString(v);
        } catch (java.io.IOException ex) {
            throw new IllegalStateException(ex);
        }
    }
}
