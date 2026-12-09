package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sablesit.bhakti.content.DraftingJob;
import java.time.LocalDate;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:status;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=test-token-123456",
    "bhakti.content.drafting.enabled=true",
    "bhakti.content.drafting.days=2",
    "bhakti.content.drafting.weeks=1",
    "bhakti.content.drafting.months=0",
})
@AutoConfigureMockMvc
class StatusTest {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;
    @Autowired DraftingJob drafting;

    private MockHttpServletRequestBuilder auth(MockHttpServletRequestBuilder b) {
        return b.header("Authorization", "Bearer test-token-123456").contentType(MediaType.APPLICATION_JSON);
    }

    private JsonNode getStatus(int expected) throws Exception {
        return mapper.readTree(mvc.perform(auth(get("/admin/api/status"))).andExpect(status().is(expected))
            .andReturn().getResponse().getContentAsString());
    }

    @Test
    void showsQueuesCoverageProviderAndJobs() throws Exception {
        JsonNode before = getStatus(200);
        assertEquals("template", before.get("provider").asText());
        assertFalse(before.get("voiceEnabled").asBoolean());
        assertFalse(before.get("coverageComplete").asBoolean());
        int weeks = before.get("coverage").size() - 7;
        assertTrue(weeks == 1 || weeks == 2); // the weeks that 7 days touch
        assertTrue(before.get("dinvishesh").get("approved").asInt() > 10); // curated list
        assertFalse(before.get("jobs").has("drafting"));

        LocalDate today = LocalDate.now(ZoneId.of("Asia/Kolkata"));
        drafting.run(today); // drafts 2 days + 1 week
        mvc.perform(auth(post("/admin/api/entries/day/" + today + "/karka/approve")).content("{\"reviewer\":\"Asha\"}"))
            .andExpect(status().isOk());

        JsonNode after = getStatus(200);
        assertEquals(35, after.get("forecasts").get("draft").asInt()); // 2 days + 1 week, minus the approved one
        assertEquals(1, after.get("forecasts").get("approved").asInt());
        JsonNode first = after.get("coverage").get(0);
        assertEquals("day", first.get("period").asText());
        assertEquals(today.toString(), first.get("key").asText());
        assertEquals(1, first.get("approved").asInt());
        assertEquals(12, first.get("of").asInt());
        assertTrue(after.get("jobs").get("drafting").get("ok").asBoolean());
        assertTrue(after.get("jobs").get("drafting").get("summary").asText().contains("new drafts"));
    }

    @Test
    void rejectsBadRange() throws Exception {
        mvc.perform(auth(get("/admin/api/status?days=99"))).andExpect(status().isBadRequest());
    }
}
