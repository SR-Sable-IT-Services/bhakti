package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.content.DinviseshRepository;
import com.sablesit.bhakti.content.ForecastRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:backup;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=test-token-123456",
})
@AutoConfigureMockMvc
class BackupTest {
    static final String BUNDLE = "/v1/bundle?date=2026-12-14&rashi=karka&lang=en";
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;
    @Autowired ForecastRepository forecasts;
    @Autowired DinviseshRepository items;

    private MockHttpServletRequestBuilder auth(MockHttpServletRequestBuilder b) {
        return b.header("Authorization", "Bearer test-token-123456").contentType(MediaType.APPLICATION_JSON);
    }

    private JsonNode call(MockHttpServletRequestBuilder b, int expected) throws Exception {
        return mapper.readTree(mvc.perform(auth(b)).andExpect(status().is(expected)).andReturn().getResponse().getContentAsString());
    }

    private boolean forecastServed() throws Exception {
        return mapper.readTree(mvc.perform(get(BUNDLE)).andReturn().getResponse().getContentAsString())
            .toString().contains("rashi_prediction");
    }

    @Test
    void exportThenRestoreBringsBackApprovedContent() throws Exception {
        call(post("/admin/api/draft").content("{\"period\":\"day\",\"key\":\"2026-12-14\"}"), 200);
        call(post("/admin/api/entries/day/2026-12-14/karka/approve").content("{\"reviewer\":\"Asha\"}"), 200);
        assertTrue(forecastServed());

        JsonNode backup = call(get("/admin/api/export"), 200);
        assertEquals(1, backup.get("version").asInt());
        assertEquals(12, backup.get("forecasts").size());
        assertTrue(backup.get("dinvishesh").size() > 10);

        forecasts.deleteAll();
        items.deleteAll();
        assertTrue(!forecastServed());

        JsonNode r = call(post("/admin/api/import").content(mapper.writeValueAsString(backup)), 200);
        assertEquals(12 + backup.get("dinvishesh").size(), r.get("added").asInt());
        assertEquals(0, r.get("rejected").size());
        assertTrue(forecastServed());
        // History came back too.
        JsonNode list = call(get("/admin/api/entries?period=day&key=2026-12-14"), 200);
        boolean sawApprove = false;
        for (JsonNode e : list.get("entries")) {
            for (JsonNode h : e.get("history")) sawApprove |= h.get("action").asText().equals("approve");
        }
        assertTrue(sawApprove);

        // Importing again changes nothing unless asked.
        JsonNode again = call(post("/admin/api/import").content(mapper.writeValueAsString(backup)), 200);
        assertEquals(0, again.get("added").asInt());
        assertEquals(12 + backup.get("dinvishesh").size(), again.get("kept").asInt());
        JsonNode over = call(post("/admin/api/import?overwrite=true").content(mapper.writeValueAsString(backup)), 200);
        assertEquals(12 + backup.get("dinvishesh").size(), over.get("replaced").asInt());
    }

    @Test
    void restoreRefusesInvalidApprovedContentAndBadRows() throws Exception {
        ObjectNode doc = mapper.createObjectNode();
        doc.put("version", 1);
        var f = doc.putArray("forecasts");
        ObjectNode bad = f.addObject();
        bad.put("period", "day").put("key", "2026-12-20").put("rashi", "karka").put("status", "APPROVED");
        bad.putObject("content").putObject("en").put("headline", "x");
        f.addObject().put("period", "month").put("key", "2026-12-20").put("rashi", "karka").put("status", "DRAFT");
        doc.putArray("dinvishesh").addObject().put("id", "z1").put("monthDay", "13-40").put("kind", "event")
            .put("status", "PENDING");
        JsonNode r = call(post("/admin/api/import").content(mapper.writeValueAsString(doc)), 200);
        assertEquals(0, r.get("added").asInt());
        assertEquals(3, r.get("rejected").size());
        call(post("/admin/api/import").content("{\"version\":2}"), 400);
    }
}
