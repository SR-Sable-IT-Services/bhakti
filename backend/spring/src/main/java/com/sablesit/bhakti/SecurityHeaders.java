package com.sablesit.bhakti;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Browser hardening headers on every response. The admin pages (/admin) also get a content
 * security policy: scripts and styles only from this server, no framing, no form posts elsewhere.
 * (Inline style attributes are allowed because the React UI uses them; scripts are never inline.)
 */
@Component
public class SecurityHeaders extends OncePerRequestFilter {
    static final String ADMIN_CSP = String.join("; ",
            "default-src 'self'",
            "script-src 'self'",
            "style-src 'self' 'unsafe-inline'",
            "img-src 'self' data:",
            "media-src 'self' blob:",
            "connect-src 'self'",
            "object-src 'none'",
            "base-uri 'none'",
            "form-action 'self'",
            "frame-ancestors 'none'");

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        res.setHeader("X-Content-Type-Options", "nosniff");
        res.setHeader("Referrer-Policy", "no-referrer");
        res.setHeader("X-Frame-Options", "DENY");
        String path = req.getRequestURI();
        if (path.equals("/admin") || path.startsWith("/admin/")) {
            res.setHeader("Content-Security-Policy", ADMIN_CSP);
        }
        chain.doFilter(req, res);
    }
}
