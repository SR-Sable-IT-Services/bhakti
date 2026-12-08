package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:privacy;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.privacy.operator=Acme <Ltd>",
    "bhakti.privacy.email=help@acme.example",
    "bhakti.privacy.log-days=30",
    "bhakti.privacy.date=2026-12-08",
})
@AutoConfigureMockMvc
class PrivacyTest {
    @Autowired MockMvc mvc;

    @Test
    void publishesTheFilledPolicyWithEscapedValues() throws Exception {
        for (String path : new String[] {"/privacy", "/privacy/"}) {
            var body = mvc.perform(get(path)).andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith("text/html"))
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
            assertTrue(body.contains("Acme &lt;Ltd&gt;"));
            assertTrue(body.contains("help@acme.example"));
            assertTrue(body.contains("2026-12-08"));
            assertTrue(body.contains("30"));
            assertFalse(body.contains("{{"), "every placeholder is filled");
            assertTrue(body.contains("गोपनीयता") || body.contains("Privacy"));
        }
    }

    @Test
    void servesTheSameTemplateAsTheFirebaseCopy() throws Exception {
        Path other = Path.of("../firebase/privacy/policy.template.html");
        if (!Files.exists(other)) return; // running outside the monorepo
        String mine = new String(getClass().getResourceAsStream("/privacy/policy.template.html").readAllBytes(), StandardCharsets.UTF_8);
        assertEquals(Files.readString(other), mine, "keep the two policy templates identical");
    }

    @Test
    void anUnknownPlaceholderIsRefused() {
        try {
            PrivacyController.fill("hello {{NOPE}}", java.util.Map.of());
            assertTrue(false, "should have thrown");
        } catch (IllegalStateException expected) {
            assertTrue(expected.getMessage().contains("NOPE"));
        }
    }
}
