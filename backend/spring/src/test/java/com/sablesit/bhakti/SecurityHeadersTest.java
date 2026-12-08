package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:headers;MODE=PostgreSQL;DB_CLOSE_DELAY=-1")
@AutoConfigureMockMvc
class SecurityHeadersTest {
    @Autowired MockMvc mvc;

    @Test
    void everyResponseGetsTheBasicHeaders() throws Exception {
        mvc.perform(get("/healthz"))
                .andExpect(header().string("X-Content-Type-Options", "nosniff"))
                .andExpect(header().string("X-Frame-Options", "DENY"))
                .andExpect(header().string("Referrer-Policy", "no-referrer"));
    }

    @Test
    void adminPagesAlsoGetAContentSecurityPolicy() throws Exception {
        for (String path : new String[] {"/admin", "/admin/", "/admin/index.html", "/admin/api/status"}) {
            String csp = mvc.perform(get(path)).andReturn().getResponse().getHeader("Content-Security-Policy");
            assertTrue(csp != null && csp.contains("script-src 'self'") && csp.contains("frame-ancestors 'none'"),
                    path + " should carry the policy, got: " + csp);
        }
    }

    @Test
    void publicApiHasNoPolicyThatCouldGetInTheWay() throws Exception {
        assertNull(mvc.perform(get("/healthz")).andReturn().getResponse().getHeader("Content-Security-Policy"));
    }
}
