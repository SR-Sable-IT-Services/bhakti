package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

/** Per-reviewer tokens, attribution from the token, and lock-out after repeated wrong tokens. */
@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:auth;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=",
    "bhakti.admin.reviewers=Asha=asha-token-123456,Ravi=ravi-token-123456",
})
@AutoConfigureMockMvc
class AdminAuthTest {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;

    @Test
    void tokenOwnerIsRecordedNotTheNameInTheRequest() throws Exception {
        mvc.perform(post("/admin/api/draft").header("Authorization", "Bearer asha-token-123456")
            .contentType(MediaType.APPLICATION_JSON).content("{\"period\":\"day\",\"key\":\"2026-12-12\"}"))
            .andExpect(status().isOk());
        mvc.perform(post("/admin/api/entries/day/2026-12-12/karka/approve")
            .header("Authorization", "Bearer ravi-token-123456")
            .contentType(MediaType.APPLICATION_JSON).content("{\"reviewer\":\"Someone Else\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.reviewedBy").value("Ravi"))
            .andExpect(jsonPath("$.history[-1:].by").value("Ravi"));
    }

    @Test
    void lockOutAfterRepeatedWrongTokens() throws Exception {
        for (int i = 0; i < AdminAuthLimits.MAX; i++) {
            mvc.perform(get("/admin/api/entries/pending").header("Authorization", "Bearer wrong-wrong-wrong"))
                .andExpect(status().isUnauthorized());
        }
        // Even the right token waits out the window from this address.
        assertEquals(429, mvc.perform(get("/admin/api/entries/pending").header("Authorization", "Bearer asha-token-123456"))
            .andReturn().getResponse().getStatus());
    }

    /** Mirrors AdminAuth.MAX_FAILURES (package-private there). */
    static final class AdminAuthLimits {
        static final int MAX = 10;
    }
}
