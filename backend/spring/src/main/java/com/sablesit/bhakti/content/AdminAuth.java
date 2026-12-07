package com.sablesit.bhakti.content;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.ViewControllerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Guards /admin/api/** with a shared token (Authorization: Bearer ...). With no
 * token of at least 12 characters configured, the review API is switched off
 * (503) rather than left open. Put it behind real auth and HTTPS before exposing it.
 */
@Configuration
public class AdminAuth implements WebMvcConfigurer {
    private final String token;

    public AdminAuth(@Value("${bhakti.admin.token:}") String token) {
        this.token = token == null ? "" : token;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new HandlerInterceptor() {
            @Override
            public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler)
                throws Exception {
                res.setHeader("Cache-Control", "no-store");
                if (token.length() < 12) return reject(res, 503, "review API is disabled: set REVIEW_TOKEN (12+ characters)");
                String header = req.getHeader("Authorization");
                String given = header == null ? "" : header.replaceFirst("^Bearer ", "");
                boolean ok = MessageDigest.isEqual(given.getBytes(StandardCharsets.UTF_8),
                    token.getBytes(StandardCharsets.UTF_8));
                return ok || reject(res, 401, "unauthorized");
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
        registry.addViewController("/admin").setViewName("forward:/admin/index.html");
    }
}
