package com.sablesit.bhakti.content;

import java.time.LocalDate;
import java.time.ZoneId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Nightly (02:00 IST): imports Wikipedia candidates for the next few days into the review queue. */
@Component
@ConditionalOnProperty(name = "bhakti.content.ingest.enabled", havingValue = "true")
public class IngestJob {
    private static final Logger LOG = LoggerFactory.getLogger(IngestJob.class);
    private final DinviseshImporter importer;
    private final JobStatus status;
    private final int days;
    private final long delayMs;

    public IngestJob(DinviseshImporter importer, JobStatus status, @Value("${bhakti.content.ingest.days:3}") int days,
                     @Value("${bhakti.content.ingest.delay-ms:3000}") long delayMs) {
        this.importer = importer;
        this.status = status;
        this.days = days;
        this.delayMs = delayMs;
    }

    @Scheduled(cron = "0 0 2 * * *", zone = "Asia/Kolkata")
    public void nightly() {
        run(LocalDate.now(ZoneId.of("Asia/Kolkata")));
    }

    /** One failing day or source is logged; the rest still run. */
    public void run(LocalDate today) {
        int added = 0;
        int failures = 0;
        for (int i = 0; i < days; i++) {
            String md = today.plusDays(i).toString().substring(5);
            for (String source : new String[] {"mr", "en"}) {
                try {
                    var r = importer.importDay(md, source);
                    added += (Integer) r.get("added");
                    LOG.info("ingest {}", r);
                    Thread.sleep(delayMs);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    return;
                } catch (Exception e) {
                    failures++;
                    LOG.warn("ingest {} {} failed: {}", md, source, e.getMessage());
                }
            }
        }
        status.record("ingest", added + " new candidates, " + failures + " failed", failures == 0);
    }
}
