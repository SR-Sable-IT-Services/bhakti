package com.sablesit.bhakti.content;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.annotation.Profile;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/** Reminds the operator, on every start, that the public test logins of profile "seed" are active. */
@Component
@Profile("seed")
public class SeedLogins {
    private static final Logger log = LoggerFactory.getLogger(SeedLogins.class);

    @EventListener(ApplicationReadyEvent.class)
    void warn() {
        log.warn("PROFILE 'seed' IS ACTIVE: /admin accepts the PUBLIC test tokens for Admin and Reviewer. "
            + "Testing only; remove 'seed' from spring.profiles.active before real use.");
    }
}
