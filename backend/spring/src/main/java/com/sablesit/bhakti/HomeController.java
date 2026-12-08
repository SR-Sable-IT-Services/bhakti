package com.sablesit.bhakti;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * What a browser meets at the bare address (https://products.quantum-stack.com/): the admin UI, which asks for
 * the reviewer token. The Location is relative on purpose, so it stays correct behind a proxy (Caddy) whatever
 * host or scheme the server itself thinks it has.
 */
@RestController
public class HomeController {

    @GetMapping("/")
    public ResponseEntity<Void> home() {
        return ResponseEntity.status(HttpStatus.FOUND).header(HttpHeaders.LOCATION, "/admin/").build();
    }

    /** Search engines have no business in the review UI or the API; the privacy page stays open. */
    @GetMapping(value = "/robots.txt", produces = MediaType.TEXT_PLAIN_VALUE)
    public String robots() {
        return "User-agent: *\nDisallow: /admin\nDisallow: /v1/\n";
    }
}
