package com.sablesit.bhakti.content;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

/** When each background job last ran and how it went (in memory; resets on restart). */
@Component
public class JobStatus {
    private final Map<String, Map<String, Object>> last = new ConcurrentHashMap<>();

    public void record(String job, String summary, boolean ok) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("at", Instant.now().truncatedTo(ChronoUnit.SECONDS).toString());
        m.put("ok", ok);
        m.put("summary", summary);
        last.put(job, m);
    }

    public Map<String, Map<String, Object>> snapshot() {
        return Map.copyOf(last);
    }
}
