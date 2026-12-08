package com.sablesit.bhakti;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

/** A draft with blanks must never be published. */
@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:privacy-off;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.privacy.operator=Acme",
    "bhakti.privacy.email=",
    "bhakti.privacy.log-days=30",
})
@AutoConfigureMockMvc
class PrivacyUnconfiguredTest {
    @Autowired MockMvc mvc;

    @Test
    void isNotFoundUntilEveryValueIsSet() throws Exception {
        mvc.perform(get("/privacy")).andExpect(status().isNotFound());
    }
}
