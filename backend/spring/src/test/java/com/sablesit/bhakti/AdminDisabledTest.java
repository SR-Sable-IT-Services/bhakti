package com.sablesit.bhakti;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

/** With no (or a short) token the review API is off, not open. */
@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:disabled;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=short",
})
@AutoConfigureMockMvc
class AdminDisabledTest {
    @Autowired MockMvc mvc;

    @Test
    void reviewApiIsDisabledWithoutAStrongToken() throws Exception {
        mvc.perform(get("/admin/api/entries/pending").header("Authorization", "Bearer short"))
            .andExpect(status().isServiceUnavailable());
    }

    @Test
    void publicApiStillWorks() throws Exception {
        mvc.perform(get("/v1/calendar?month=2026-11")).andExpect(status().isOk());
    }
}
