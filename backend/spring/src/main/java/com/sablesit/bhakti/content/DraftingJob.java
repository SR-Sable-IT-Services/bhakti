package com.sablesit.bhakti.content;

import java.time.LocalDate;
import java.time.ZoneId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Nightly (01:30 IST): drafts the coming days and weeks as DRAFT for review.
 * Existing entries, approved or not, are never overwritten. The text comes from
 * the configured {@link ForecastProvider} (template or AI).
 */
@Component
@ConditionalOnProperty(name = "bhakti.content.drafting.enabled", havingValue = "true")
public class DraftingJob {
    private static final Logger LOG = LoggerFactory.getLogger(DraftingJob.class);
    private final ForecastService forecasts;
    private final JobStatus status;
    private final int days;
    private final int weeks;
    private final int months;

    public DraftingJob(ForecastService forecasts, JobStatus status, @Value("${bhakti.content.drafting.days:7}") int days,
                       @Value("${bhakti.content.drafting.weeks:2}") int weeks,
                       @Value("${bhakti.content.drafting.months:2}") int months) {
        this.forecasts = forecasts;
        this.status = status;
        this.days = days;
        this.weeks = weeks;
        this.months = months;
    }

    @Scheduled(cron = "0 30 1 * * *", zone = "Asia/Kolkata")
    public void nightly() {
        run(LocalDate.now(ZoneId.of("Asia/Kolkata")));
    }

    /** Drafts [today, today + days) and the weeks that start on or after this week's Monday. */
    public void run(LocalDate today) {
        int created = 0;
        int failed = 0;
        for (int i = 0; i < days; i++) {
            var r = forecasts.draftDay(today.plusDays(i).toString(), false);
            created += r.created();
            failed += r.failed().size();
        }
        LocalDate monday = LocalDate.parse(com.sablesit.bhakti.Weeks.weekStartOf(today.toString()));
        for (int i = 0; i < weeks; i++) {
            var r = forecasts.draftWeek(monday.plusWeeks(i).toString(), false);
            created += r.created();
            failed += r.failed().size();
        }
        LocalDate month = today.withDayOfMonth(1);
        for (int i = 0; i < months; i++) {
            var r = forecasts.draftMonth(month.plusMonths(i).toString(), false);
            created += r.created();
            failed += r.failed().size();
        }
        LOG.info("drafting: {} new drafts, {} failed", created, failed);
        status.record("drafting", created + " new drafts, " + failed + " failed", failed == 0);
    }
}
