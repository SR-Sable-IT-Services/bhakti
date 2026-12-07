package com.sablesit.bhakti;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.filter.ShallowEtagHeaderFilter;

/**
 * Public GET /v1/** responses get an ETag (clients and CDNs can revalidate with a 304) and a short
 * Cache-Control, so a CDN in front absorbs the morning peak. The lifetime is short because
 * approved content can change after a reviewer's edit. Errors are never cached.
 */
@Configuration
public class HttpCaching {
    @Bean
    FilterRegistrationBean<ShallowEtagHeaderFilter> etagFilter() {
        var reg = new FilterRegistrationBean<>(new ShallowEtagHeaderFilter());
        reg.addUrlPatterns("/v1/*");
        reg.setOrder(0);
        return reg;
    }

    @Bean
    FilterRegistrationBean<OncePerRequestFilter> cacheControlFilter(
            @Value("${bhakti.http.max-age-seconds:300}") int maxAge) {
        var reg = new FilterRegistrationBean<OncePerRequestFilter>(new OncePerRequestFilter() {
            @Override
            protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
                    throws ServletException, IOException {
                chain.doFilter(req, res); // inside the ETag filter: its buffer is not yet committed
                if (req.getMethod().equals("GET") && res.getStatus() == 200 && maxAge > 0 && res.getHeader("Cache-Control") == null) {
                    res.setHeader("Cache-Control", "public, max-age=" + maxAge);
                }
            }
        });
        reg.addUrlPatterns("/v1/*");
        reg.setOrder(1);
        return reg;
    }
}
