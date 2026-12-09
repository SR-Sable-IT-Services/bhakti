package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.Forecasts;
import com.sablesit.bhakti.Weeks;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Forecast content with a review step. The public API reads only APPROVED
 * entries ({@link #approvedContent}); drafting, editing, approving and
 * rejecting are used by the review API.
 */
@Service
public class ForecastService {
    /** A review action that cannot be done (unknown entry, validation errors, missing reviewer). */
    public static class ReviewException extends RuntimeException {
        private final boolean notFound;

        ReviewException(String message, boolean notFound) {
            super(message);
            this.notFound = notFound;
        }

        public boolean isNotFound() {
            return notFound;
        }
    }

    public record DraftResult(int created, int skipped, List<String> failed) {}

    private final ForecastRepository repo;
    private final ObjectMapper mapper;
    private final boolean autoApprove;
    private final ForecastProvider provider;
    private final TemplateProvider templates;

    public ForecastService(ForecastRepository repo, ObjectMapper mapper, ForecastProvider provider,
                           @Value("${bhakti.content.auto-approve-templates:false}") boolean autoApprove) {
        this.repo = repo;
        this.mapper = mapper;
        this.provider = provider;
        this.templates = new TemplateProvider(mapper);
        this.autoApprove = autoApprove;
    }

    private Instant now() {
        return Instant.now().truncatedTo(ChronoUnit.MILLIS);
    }

    // ---- public read path -------------------------------------------------

    /** The approved {headline, ...} content for one language, or empty if none is approved. */
    @Transactional
    public Optional<JsonNode> approvedContent(String period, String key, String rashi, String lang) {
        Optional<ForecastEntry> entry = repo.findByPeriodAndPeriodKeyAndRashi(period, key, rashi);
        if (entry.isEmpty() && autoApprove) {
            entry = Optional.of(createTemplateEntry(period, key, rashi, ForecastEntry.APPROVED, "dev-auto"));
        }
        return entry.filter(e -> ForecastEntry.APPROVED.equals(e.status))
            .map(e -> read(e.contentJson).get(lang));
    }

    // ---- drafting -----------------------------------------------------------

    /** Drafts all twelve rashis for a date. Existing entries are kept unless force. */
    public DraftResult draftDay(String date, boolean force) {
        return draft(ForecastEntry.DAY, date, force);
    }

    /** Drafts all twelve rashis for the week starting on the given Monday. */
    public DraftResult draftWeek(String weekStart, boolean force) {
        if (!Weeks.weekStartOf(weekStart).equals(weekStart)) {
            throw new ReviewException("weekStart must be a Monday: " + weekStart, false);
        }
        return draft(ForecastEntry.WEEK, weekStart, force);
    }

    /** Drafts all twelve rashis for the month starting on the given first day (YYYY-MM-01). */
    public DraftResult draftMonth(String monthStart, boolean force) {
        if (!java.time.LocalDate.parse(monthStart).withDayOfMonth(1).toString().equals(monthStart)) {
            throw new ReviewException("monthStart must be the first of a month: " + monthStart, false);
        }
        return draft(ForecastEntry.MONTH, monthStart, force);
    }

    /**
     * Not transactional on purpose: provider calls can take seconds and must not hold a database
     * transaction. Each rashi is saved on its own; a failure is reported and the rest carry on.
     */
    private DraftResult draft(String period, String key, boolean force) {
        int created = 0;
        int skipped = 0;
        List<String> failed = new java.util.ArrayList<>();
        for (String rashi : Forecasts.RASHIS) {
            Optional<ForecastEntry> existing = repo.findByPeriodAndPeriodKeyAndRashi(period, key, rashi);
            if (existing.isPresent() && !force) {
                skipped++;
                continue;
            }
            JsonNode content;
            try {
                content = provider.generate(period, key, rashi);
            } catch (ForecastProvider.ProviderException ex) {
                failed.add(rashi + ": " + ex.getMessage());
                continue;
            }
            ForecastEntry e = existing.orElseGet(ForecastEntry::new);
            fill(e, period, key, rashi, content, provider.name(), ForecastEntry.DRAFT, null);
            repo.save(e);
            created++;
        }
        return new DraftResult(created, skipped, failed);
    }

    private ForecastEntry createTemplateEntry(String period, String key, String rashi, String status, String by) {
        ForecastEntry e = new ForecastEntry();
        fill(e, period, key, rashi, templates.generate(period, key, rashi), templates.name(), status, by);
        try {
            return repo.saveAndFlush(e);
        } catch (DataIntegrityViolationException race) {
            // Another request created it first.
            return repo.findByPeriodAndPeriodKeyAndRashi(period, key, rashi).orElseThrow(() -> race);
        }
    }

    /** Fills an entry with generated content, its validation result and history. */
    private void fill(ForecastEntry e, String period, String key, String rashi, JsonNode content,
                      String source, String status, String approver) {
        ContentValidator.Result v = ContentValidator.validate(content);
        boolean fresh = e.id == null;
        Instant at = now();
        e.period = period;
        e.periodKey = key;
        e.rashi = rashi;
        e.source = source;
        e.contentJson = write(content);
        e.errorsJson = write(v.errors());
        e.warningsJson = write(v.warnings());
        ArrayNode history = fresh ? mapper.createArrayNode() : (ArrayNode) read(e.historyJson);
        history.add(event(at, source, "generate", null));
        if (ForecastEntry.APPROVED.equals(status) && approver != null && v.errors().isEmpty()) {
            e.status = ForecastEntry.APPROVED;
            e.reviewedBy = approver;
            e.reviewedAt = at;
            history.add(event(at, approver, "approve", null));
        } else {
            e.status = ForecastEntry.DRAFT;
            e.reviewedBy = null;
            e.reviewedAt = null;
        }
        e.historyJson = write(history);
        if (fresh) e.createdAt = at;
        e.updatedAt = at;
    }

    // ---- review ---------------------------------------------------------------

    @Transactional(readOnly = true)
    public List<ObjectNode> list(String period, String key) {
        return repo.findByPeriodAndPeriodKey(period, key).stream()
            .sorted(java.util.Comparator.comparingInt(e -> Forecasts.RASHIS.indexOf(e.rashi)))
            .map(this::view).toList();
    }

    @Transactional(readOnly = true)
    public List<ObjectNode> listByStatus(String status) {
        return repo.findByStatusOrderByPeriodKeyAscRashiAsc(status).stream().map(this::view).toList();
    }

    /** The latest review events (edit/approve/reject) across recently touched entries, newest first. */
    @Transactional(readOnly = true)
    public List<ObjectNode> activity(int limit) {
        List<ObjectNode> events = new java.util.ArrayList<>();
        for (ForecastEntry e : repo.findTop300ByOrderByUpdatedAtDesc()) {
            // Newest first within an entry, so events in the same millisecond keep their real order
            // (the sort below is stable).
            JsonNode history = read(e.historyJson);
            for (int i = history.size() - 1; i >= 0; i--) {
                JsonNode h = history.get(i);
                ObjectNode n = mapper.createObjectNode();
                n.put("type", "forecast");
                n.put("at", h.path("at").asText());
                n.put("by", h.path("by").asText());
                n.put("action", h.path("action").asText());
                if (h.hasNonNull("reason")) n.put("reason", h.get("reason").asText());
                n.put("period", e.period);
                n.put("key", e.periodKey);
                n.put("rashi", e.rashi);
                events.add(n);
            }
        }
        events.sort((a, b) -> Instant.parse(b.get("at").asText()).compareTo(Instant.parse(a.get("at").asText())));
        return events.size() > limit ? events.subList(0, limit) : events;
    }

    /** Reviewer edits the text; any edit returns the entry to DRAFT. */
    @Transactional
    public ObjectNode edit(String period, String key, String rashi, JsonNode content, String reviewer) {
        requireReviewer(reviewer);
        ForecastEntry e = load(period, key, rashi);
        ContentValidator.Result v = ContentValidator.validate(content);
        e.contentJson = write(content);
        e.errorsJson = write(v.errors());
        e.warningsJson = write(v.warnings());
        e.status = ForecastEntry.DRAFT;
        e.reviewedBy = null;
        e.reviewedAt = null;
        e.source = e.source.endsWith("+edited") ? e.source : e.source + "+edited";
        return touch(e, "edit", reviewer, null);
    }

    /** Approves for publishing; refused while validation errors remain. */
    @Transactional(noRollbackFor = ReviewException.class)
    public ObjectNode approve(String period, String key, String rashi, String reviewer) {
        requireReviewer(reviewer);
        ForecastEntry e = load(period, key, rashi);
        ContentValidator.Result v = ContentValidator.validate(read(e.contentJson));
        e.errorsJson = write(v.errors());
        e.warningsJson = write(v.warnings());
        if (!v.errors().isEmpty()) {
            repo.save(e);
            throw new ReviewException("cannot approve: " + v.errors().size() + " validation error(s)", false);
        }
        e.status = ForecastEntry.APPROVED;
        e.reviewedBy = reviewer.trim();
        e.reviewedAt = now();
        return touch(e, "approve", reviewer, null);
    }

    @Transactional
    public ObjectNode reject(String period, String key, String rashi, String reviewer, String reason) {
        requireReviewer(reviewer);
        ForecastEntry e = load(period, key, rashi);
        e.status = ForecastEntry.REJECTED;
        e.reviewedBy = reviewer.trim();
        e.reviewedAt = now();
        return touch(e, "reject", reviewer, reason);
    }

    private ObjectNode touch(ForecastEntry e, String action, String by, String reason) {
        Instant at = now();
        ArrayNode history = (ArrayNode) read(e.historyJson);
        history.add(event(at, by.trim(), action, reason));
        e.historyJson = write(history);
        e.updatedAt = at;
        return view(repo.save(e));
    }

    private ForecastEntry load(String period, String key, String rashi) {
        return repo.findByPeriodAndPeriodKeyAndRashi(period, key, rashi)
            .orElseThrow(() -> new ReviewException("no entry for " + period + " " + key + " " + rashi, true));
    }

    private static void requireReviewer(String reviewer) {
        if (reviewer == null || reviewer.isBlank()) throw new ReviewException("reviewer name is required", false);
    }

    private ObjectNode event(Instant at, String by, String action, String reason) {
        ObjectNode n = mapper.createObjectNode();
        n.put("at", at.toString());
        n.put("by", by);
        n.put("action", action);
        if (reason != null && !reason.isBlank()) n.put("reason", reason);
        return n;
    }

    private ObjectNode view(ForecastEntry e) {
        ObjectNode n = mapper.createObjectNode();
        n.put("period", e.period);
        n.put("key", e.periodKey);
        n.put("rashi", e.rashi);
        n.put("source", e.source);
        n.put("status", e.status.toLowerCase());
        n.set("content", read(e.contentJson));
        n.set("errors", read(e.errorsJson));
        n.set("warnings", read(e.warningsJson));
        n.set("history", read(e.historyJson));
        n.put("reviewedBy", e.reviewedBy);
        n.put("reviewedAt", e.reviewedAt == null ? null : e.reviewedAt.toString());
        return n;
    }

    private JsonNode read(String json) {
        try {
            return mapper.readTree(json);
        } catch (java.io.IOException ex) {
            throw new IllegalStateException("corrupt stored JSON", ex);
        }
    }

    private String write(Object value) {
        try {
            return mapper.writeValueAsString(value);
        } catch (java.io.IOException ex) {
            throw new IllegalStateException(ex);
        }
    }
}
