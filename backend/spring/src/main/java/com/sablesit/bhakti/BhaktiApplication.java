package com.sablesit.bhakti;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/** Bhakti development backend: the public API from docs/api/openapi.yaml. */
@SpringBootApplication
@org.springframework.scheduling.annotation.EnableScheduling
public class BhaktiApplication {
    public static void main(String[] args) {
        SpringApplication.run(BhaktiApplication.class, args);
    }
}
