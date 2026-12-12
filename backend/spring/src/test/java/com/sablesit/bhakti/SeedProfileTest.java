package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:seed;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.reviewers=Asha=change-me-12345",
})
@AutoConfigureMockMvc
@ActiveProfiles("seed")
class SeedProfileTest {
    @Autowired MockMvc mvc;

    private int status(String token) throws Exception {
        var req = MockMvcRequestBuilders.get("/admin/api/status");
        if (token != null) req = req.header("Authorization", "Bearer " + token);
        return mvc.perform(req).andReturn().getResponse().getStatus();
    }

    @Test
    void seededLoginsWork() throws Exception {
        assertEquals(200, status("admin-seed-2026-test"));
        assertEquals(200, status("reviewer-seed-2026-test"));
        assertEquals(200, status("change-me-12345")); // configured logins keep working
        assertEquals(401, status("not-the-seed-token"));
    }
}
