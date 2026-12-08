package com.sablesit.bhakti;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Serves the privacy policy at /privacy (the page the app and the store listing link to).
 * The text is a template; it is only published once the operator name, the contact email and the
 * number of days logs are kept are configured, so a draft with blanks never goes out (404 until then).
 * Keep {@code resources/privacy/policy.template.html} the same as
 * {@code backend/firebase/privacy/policy.template.html} (a test checks it).
 */
@RestController
public class PrivacyController {
    private static final Pattern PLACEHOLDER = Pattern.compile("\\{\\{(\\w+)}}");

    private final String html;

    public PrivacyController(
            @Value("${bhakti.privacy.operator:}") String operator,
            @Value("${bhakti.privacy.email:}") String email,
            @Value("${bhakti.privacy.log-days:}") String logDays,
            @Value("${bhakti.privacy.date:}") String date) throws IOException {
        if (operator.isBlank() || email.isBlank() || logDays.isBlank()) {
            this.html = null;
            return;
        }
        Map<String, String> values = new LinkedHashMap<>();
        values.put("OPERATOR", operator.trim());
        values.put("EMAIL", email.trim());
        values.put("LOG_DAYS", logDays.trim());
        values.put("DATE", date.isBlank() ? LocalDate.now().toString() : date.trim());
        String template = new String(new ClassPathResource("privacy/policy.template.html").getInputStream().readAllBytes(),
            StandardCharsets.UTF_8);
        this.html = fill(template, values);
    }

    static String fill(String template, Map<String, String> values) {
        Matcher m = PLACEHOLDER.matcher(template);
        StringBuilder out = new StringBuilder();
        while (m.find()) {
            String v = values.get(m.group(1));
            if (v == null) throw new IllegalStateException("unknown placeholder {{" + m.group(1) + "}}");
            m.appendReplacement(out, Matcher.quoteReplacement(escape(v)));
        }
        m.appendTail(out);
        return out.toString();
    }

    private static String escape(String s) {
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    @GetMapping({"/privacy", "/privacy/"})
    public ResponseEntity<String> privacy() {
        if (html == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).contentType(MediaType.TEXT_PLAIN)
                .body("The privacy policy has not been published on this server yet.");
        }
        return ResponseEntity.ok().contentType(new MediaType("text", "html", StandardCharsets.UTF_8))
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofMinutes(10)).cachePublic()).body(html);
    }
}
