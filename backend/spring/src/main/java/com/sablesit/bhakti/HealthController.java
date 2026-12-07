package com.sablesit.bhakti;

import java.sql.Connection;
import java.util.Map;
import javax.sql.DataSource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** Liveness/readiness for load balancers and containers: 200 only when the database answers. */
@RestController
public class HealthController {
    private final DataSource db;

    public HealthController(DataSource db) {
        this.db = db;
    }

    @GetMapping("/healthz")
    public ResponseEntity<Map<String, String>> health() {
        try (Connection c = db.getConnection()) {
            if (c.isValid(2)) return ResponseEntity.ok(Map.of("status", "ok"));
        } catch (Exception e) {
            // fall through: report down without leaking details
        }
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of("status", "down"));
    }
}
