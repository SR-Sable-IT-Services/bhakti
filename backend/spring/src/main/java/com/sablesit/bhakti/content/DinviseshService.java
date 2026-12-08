package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.sablesit.bhakti.Data;
import jakarta.annotation.PostConstruct;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** "This day" items with a review step; the public API serves only APPROVED ones. */
@Service
public class DinviseshService {
    private static final Map<String, Integer> KIND_ORDER = Map.of("festival", 0, "event", 1, "birth", 2, "death", 3);
    private static final int LIMIT = 5;

    private final DinviseshRepository repo;

    public DinviseshService(DinviseshRepository repo) {
        this.repo = repo;
    }

    /** Loads the curated list as approved items (reviewed in git). Idempotent. */
    @PostConstruct
    @Transactional
    public void seedCurated() {
        for (JsonNode r : Data.DINVISHESH) {
            DinviseshItem item = new DinviseshItem();
            item.monthDay = r.get("monthDay").asText();
            item.kind = r.get("kind").asText();
            item.year = r.hasNonNull("year") ? r.get("year").asInt() : null;
            item.textMr = r.path("mr").asText("");
            item.textEn = r.path("en").asText("");
            item.origin = "curated";
            item.sourceName = "Bhakti editors";
            item.status = DinviseshItem.APPROVED;
            item.reviewedBy = "repo-review";
            item.reviewedAt = Instant.now().truncatedTo(ChronoUnit.SECONDS);
            item.id = idOf(item);
            if (!repo.existsById(item.id)) repo.save(item);
        }
    }

    /** Stable id so re-imports never duplicate an item. */
    static String idOf(DinviseshItem i) {
        String basis = String.join("\u0001", i.origin, i.kind, String.valueOf(i.year),
            String.valueOf(i.textMr), String.valueOf(i.textEn));
        try {
            byte[] h = MessageDigest.getInstance("SHA-256").digest(basis.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(h).substring(0, 12);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    /** Approved items for a day with text in lang, best first, at most five. */
    @Transactional(readOnly = true)
    public List<DinviseshItem> approved(String monthDay, String lang) {
        return repo.findByMonthDayAndStatus(monthDay, DinviseshItem.APPROVED).stream()
            .filter(i -> !(lang.equals("mr") ? i.textMr : i.textEn).isBlank())
            .sorted(Comparator.<DinviseshItem>comparingInt(i -> KIND_ORDER.getOrDefault(i.kind, 9))
                .thenComparing(Comparator.<DinviseshItem>comparingInt(i -> i.year == null ? 0 : i.year).reversed()))
            .limit(LIMIT).toList();
    }

    public static String text(DinviseshItem i, String lang) {
        return lang.equals("mr") ? i.textMr : i.textEn;
    }

    @Transactional(readOnly = true)
    public List<DinviseshItem> listByStatus(String status) {
        return repo.findByStatusOrderByMonthDayAscKindAsc(status);
    }

    @Transactional(readOnly = true)
    public List<DinviseshItem> recentlyReviewed() {
        return repo.findTop200ByReviewedAtIsNotNullOrderByReviewedAtDesc();
    }

    @Transactional
    public DinviseshItem approve(String id, String reviewer) {
        return decide(id, reviewer, DinviseshItem.APPROVED);
    }

    @Transactional
    public DinviseshItem reject(String id, String reviewer) {
        return decide(id, reviewer, DinviseshItem.REJECTED);
    }

    private DinviseshItem decide(String id, String reviewer, String status) {
        if (reviewer == null || reviewer.isBlank()) {
            throw new ForecastService.ReviewException("reviewer name is required", false);
        }
        DinviseshItem i = repo.findById(id)
            .orElseThrow(() -> new ForecastService.ReviewException("no item " + id, true));
        if (DinviseshItem.APPROVED.equals(status)) {
            List<String> errors = ItemValidator.validate(i);
            if (!errors.isEmpty()) {
                throw new ForecastService.ReviewException("cannot approve: " + String.join("; ", errors), false);
            }
        }
        i.status = status;
        i.reviewedBy = reviewer.trim();
        i.reviewedAt = Instant.now().truncatedTo(ChronoUnit.SECONDS);
        return repo.save(i);
    }

    /** Adds a pending item (for example from an importer). Returns false if it already exists. */
    @Transactional
    public boolean addPending(String monthDay, String kind, Integer year, String mr, String en,
                              String origin, String sourceName, String sourceUrl, String license) {
        DinviseshItem i = new DinviseshItem();
        i.monthDay = monthDay;
        i.kind = kind;
        i.year = year;
        i.textMr = mr == null ? "" : mr;
        i.textEn = en == null ? "" : en;
        i.origin = origin;
        i.sourceName = sourceName;
        i.sourceUrl = sourceUrl;
        i.license = license;
        i.status = DinviseshItem.PENDING;
        i.id = idOf(i);
        if (repo.existsById(i.id)) return false;
        repo.save(i);
        return true;
    }
}
