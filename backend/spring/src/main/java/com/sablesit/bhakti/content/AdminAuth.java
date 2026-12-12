package com.sablesit.bhakti.content;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Clock;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.ViewControllerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Guards /admin/api/** (Authorization: Bearer ...).
 * <ul>
 *   <li>{@code bhakti.admin.reviewers} = {@code Asha=token,Ravi=token}: each reviewer has their own
 *       token and the name recorded in the history is the token's owner, whatever the request says.</li>
 *   <li>{@code bhakti.admin.token}: one shared token; the reviewer name comes from the request.</li>
 * </ul>
 * Tokens must be 12+ characters; with none configured the API is off (503). Repeated wrong tokens
 * from one address are answered 429 for a while. Put HTTPS in front: tokens are bearer secrets.
 */
@Configuration
public class AdminAuth implements WebMvcConfigurer {
    public static final String REVIEWER_ATTR = "bhakti.reviewer";
    static final int MAX_FAILURES = 10;
    static final long WINDOW_MS = 15 * 60_000L;

    private final String shared;
    private final Map<String, String> byToken = new LinkedHashMap<>();
    private final Map<String, long[]> failures = new ConcurrentHashMap<>(); // ip -> {count, windowStart}
    private Clock clock = Clock.systemUTC();

    /** Public test logins, added on top of whatever is configured while profile "seed" is active. */
    static final String SEED = "Admin=admin-seed-2026-test,Reviewer=reviewer-seed-2026-test";

    @Autowired
    public AdminAuth(@Value("${bhakti.admin.token:}") String token,
                     @Value("${bhakti.admin.reviewers:}") String reviewers,
                     org.springframework.core.env.Environment env) {
        this(token, env.acceptsProfiles(org.springframework.core.env.Profiles.of("seed"))
            ? (reviewers == null || reviewers.isBlank() ? SEED : reviewers + "," + SEED) : reviewers);
    }

    public AdminAuth(String token, String reviewers) {
        this.shared = token == null ? "" : token;
        for (String pair : (reviewers == null ? "" : reviewers).split(",")) {
            if (pair.isBlank()) continue;
            int eq = pair.indexOf('=');
            String name = eq < 0 ? "" : pair.substring(0, eq).trim();
            String t = eq < 0 ? "" : pair.substring(eq + 1).trim();
            if (name.isEmpty() || t.length() < 12) {
                throw new IllegalStateException("bhakti.admin.reviewers entries must be Name=token with a 12+ character token");
            }
            byToken.put(t, name);
        }
    }

    void useClock(Clock c) {
        this.clock = c;
    }

    boolean enabled() {
        return shared.length() >= 12 || !byToken.isEmpty();
    }

    /** The reviewer for a token: a name, "" for the shared token (name comes from the request), null if wrong. */
    String match(String given) {
        String found = null;
        for (var e : byToken.entrySet()) { // no early exit: constant work per configured token
            if (same(given, e.getKey())) found = e.getValue();
        }
        if (found == null && shared.length() >= 12 && same(given, shared)) found = "";
        return found;
    }

    private static boolean same(String a, String b) {
        return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8), b.getBytes(StandardCharsets.UTF_8));
    }

    private boolean blocked(String ip) {
        long[] f = failures.get(ip);
        return f != null && clock.millis() - f[1] < WINDOW_MS && f[0] >= MAX_FAILURES;
    }

    private void fail(String ip) {
        long now = clock.millis();
        failures.compute(ip, (k, f) -> (f == null || now - f[1] >= WINDOW_MS) ? new long[] {1, now} : new long[] {f[0] + 1, f[1]});
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new HandlerInterceptor() {
            @Override
            public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler)
                throws Exception {
                res.setHeader("Cache-Control", "no-store");
                if (!enabled()) return reject(res, 503, "review API is disabled: set bhakti.admin.token or bhakti.admin.reviewers (12+ character tokens)");
                String ip = req.getRemoteAddr();
                if (blocked(ip)) return reject(res, 429, "too many failed attempts; try again later");
                String header = req.getHeader("Authorization");
                String given = header == null ? "" : header.replaceFirst("^Bearer ", "");
                String who = match(given);
                if (who == null) {
                    fail(ip);
                    return reject(res, 401, "unauthorized");
                }
                failures.remove(ip);
                if (!who.isEmpty()) req.setAttribute(REVIEWER_ATTR, who);
                return true;
            }
        }).addPathPatterns("/admin/api/**");
    }

    private static boolean reject(HttpServletResponse res, int status, String message) throws java.io.IOException {
        res.setStatus(status);
        res.setContentType("application/json;charset=UTF-8");
        res.getWriter().write("{\"error\":\"" + message + "\"}");
        return false;
    }

    @Override
    public void addViewControllers(ViewControllerRegistry registry) {
        // Both /admin and /admin/ open the review app (the trailing slash used to be a 404).
        registry.addViewController("/admin").setViewName("forward:/admin/index.html");
        registry.addViewController("/admin/").setViewName("forward:/admin/index.html");
    }
}
