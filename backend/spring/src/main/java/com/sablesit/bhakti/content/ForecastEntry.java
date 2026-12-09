package com.sablesit.bhakti.content;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;

/** One forecast (a day or a Monday-based week) for one rashi, with its review state. */
@Entity
@Table(name = "forecast_entry")
public class ForecastEntry {
    public static final String DAY = "day";
    public static final String WEEK = "week";
    /** Keyed by the first day of the month, YYYY-MM-01. */
    public static final String MONTH = "month";
    public static final String DRAFT = "DRAFT";
    public static final String APPROVED = "APPROVED";
    public static final String REJECTED = "REJECTED";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    Long id;
    String period;
    @Column(name = "period_key")
    String periodKey;
    String rashi;
    String source;
    String status;
    @Column(name = "content_json", columnDefinition = "TEXT")
    String contentJson;
    @Column(name = "errors_json", columnDefinition = "TEXT")
    String errorsJson;
    @Column(name = "warnings_json", columnDefinition = "TEXT")
    String warningsJson;
    @Column(name = "history_json", columnDefinition = "TEXT")
    String historyJson;
    @Column(name = "reviewed_by")
    String reviewedBy;
    @Column(name = "reviewed_at")
    Instant reviewedAt;
    @Column(name = "created_at")
    Instant createdAt;
    @Column(name = "updated_at")
    Instant updatedAt;

    public Long getId() { return id; }
    public String getPeriod() { return period; }
    public String getPeriodKey() { return periodKey; }
    public String getRashi() { return rashi; }
    public String getSource() { return source; }
    public String getStatus() { return status; }
    public String getContentJson() { return contentJson; }
    public String getErrorsJson() { return errorsJson; }
    public String getWarningsJson() { return warningsJson; }
    public String getHistoryJson() { return historyJson; }
    public String getReviewedBy() { return reviewedBy; }
    public Instant getReviewedAt() { return reviewedAt; }
}
