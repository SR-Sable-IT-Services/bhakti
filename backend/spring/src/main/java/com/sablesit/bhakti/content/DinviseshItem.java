package com.sablesit.bhakti.content;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;

/** A "this day in history" item and its review state. */
@Entity
@Table(name = "dinvishesh_item")
public class DinviseshItem {
    public static final String PENDING = "PENDING";
    public static final String APPROVED = "APPROVED";
    public static final String REJECTED = "REJECTED";

    @Id
    String id;
    @Column(name = "month_day")
    String monthDay;
    String kind;
    @Column(name = "item_year")
    Integer year;
    @Column(name = "text_mr")
    String textMr;
    @Column(name = "text_en")
    String textEn;
    String origin;
    @Column(name = "source_name")
    String sourceName;
    @Column(name = "source_url")
    String sourceUrl;
    String license;
    String status;
    @Column(name = "reviewed_by")
    String reviewedBy;
    @Column(name = "reviewed_at")
    Instant reviewedAt;

    public String getId() { return id; }
    public String getMonthDay() { return monthDay; }
    public String getKind() { return kind; }
    public Integer getYear() { return year; }
    public String getTextMr() { return textMr; }
    public String getTextEn() { return textEn; }
    public String getOrigin() { return origin; }
    public String getSourceName() { return sourceName; }
    public String getSourceUrl() { return sourceUrl; }
    public String getLicense() { return license; }
    public String getStatus() { return status; }
    public String getReviewedBy() { return reviewedBy; }
    public Instant getReviewedAt() { return reviewedAt; }
}
