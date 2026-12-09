package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.InputStream;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = {"spring.profiles.active=dev", "spring.datasource.url=jdbc:h2:mem:golden;MODE=PostgreSQL;DB_CLOSE_DELAY=-1"})
@AutoConfigureMockMvc
class ApiTest {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;

    @Test
    void servesTheSameBundlesAndCalendarAsTheNodeService() throws Exception {
        JsonNode cases;
        try (InputStream in = getClass().getResourceAsStream("/golden-api.json")) {
            cases = mapper.readTree(in);
        }
        assertTrue(cases.size() > 40);
        for (JsonNode c : cases) {
            String body = mvc.perform(get(c.get("path").asText()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
            JsonNode actual = mapper.readTree(body);
            // The golden file comes from the Node service, which has no devotion card (M100; tested below).
            if (actual.has("cards")) {
                var kept = mapper.createArrayNode();
                actual.get("cards").forEach(card -> { if (!java.util.Set.of("devotion", "rashi_monthly").contains(card.get("type").asText())) kept.add(card); });
                ((com.fasterxml.jackson.databind.node.ObjectNode) actual).set("cards", kept);
            }
            JsonNode expected = c.get("expected");
            if (expected.has("cards")) {
                assertEquals(expected.get("cards").size(), actual.get("cards").size(), c.get("path").asText() + " card count");
                for (int i = 0; i < expected.get("cards").size(); i++) {
                    assertEquals(expected.get("cards").get(i), actual.get("cards").get(i),
                        c.get("path").asText() + " card " + expected.get("cards").get(i).get("type").asText());
                }
            }
            assertEquals(expected, actual, c.get("path").asText());
        }
    }

    @Test
    void everyBundleCarriesTheWeekdayDevotionCardInTheRequestedLanguage() throws Exception {
        // 2026-12-08 is a Tuesday (Ganesha); 2026-12-13 a Sunday (Surya).
        for (String[] c : new String[][] {
            {"2026-12-08", "mr", "श्री गणेश"}, {"2026-12-08", "en", "Lord Ganesha"},
            {"2026-12-13", "mr", "श्री सूर्यनारायण"}, {"2026-12-13", "en", "Lord Surya"}}) {
            String body = mvc.perform(get("/v1/bundle?date=" + c[0] + "&lang=" + c[1] + "&rashi=mesha"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
            JsonNode card = null;
            for (JsonNode n : mapper.readTree(body).get("cards")) if ("devotion".equals(n.get("type").asText())) card = n;
            assertTrue(card != null, c[0] + " has a devotion card");
            assertEquals(1, card.get("version").asInt());
            assertEquals(c[2], card.get("payload").get("deity").asText());
            assertTrue(!card.get("payload").get("mantra").asText().isBlank());
            assertTrue(!card.get("payload").get("meaning").asText().isBlank());
        }
    }

    @Test
    void devotionDataCoversEveryWeekdayInBothLanguages() {
        for (int d = 1; d <= 7; d++) {
            JsonNode n = com.sablesit.bhakti.Data.DEVOTION.get(String.valueOf(d));
            assertTrue(n != null, "weekday " + d);
            for (String l : new String[] {"mr", "en"}) {
                assertTrue(!n.get("deity").get(l).asText().isBlank() && !n.get("meaning").get(l).asText().isBlank());
            }
        }
    }

    @Test
    void healthzReportsDatabaseUp() throws Exception {
        mvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/healthz"))
            .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status().isOk())
            .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.status").value("ok"));
    }

    @Test
    void bundleHasPanchangForecastWeeklyCardsInOrder() throws Exception {
        mvc.perform(get("/v1/bundle?date=2026-12-07&rashi=mesha"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.lang").value("mr"))
            .andExpect(jsonPath("$.location").value("pune"))
            .andExpect(jsonPath("$.cards[0].type").value("panchang"))
            .andExpect(jsonPath("$.cards[1].type").value("rashi_prediction"))
            .andExpect(jsonPath("$.cards[2].type").value("rashi_weekly"))
            .andExpect(jsonPath("$.cards[2].payload.weekStart").value("2026-12-07"));
    }

    @Test
    void bundlesReturnsConsecutiveDays() throws Exception {
        mvc.perform(get("/v1/bundles?date=2026-12-30&days=3&rashi=karka&lang=en"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.bundles.length()").value(3))
            .andExpect(jsonPath("$.bundles[2].date").value("2027-01-01"));
    }

    @Test
    void rejectsBadInputWith400AndMessage() throws Exception {
        for (String q : new String[] {
            "/v1/bundle?rashi=mesha", "/v1/bundle?date=2026-02-30&rashi=mesha", "/v1/bundle?date=2026-12-07",
            "/v1/bundle?date=2026-12-07&rashi=zzz", "/v1/bundle?date=2026-12-07&rashi=mesha&lang=xx",
            "/v1/bundle?date=2026-12-07&rashi=mesha&location=nowhere",
            "/v1/bundles?date=2026-12-07&rashi=mesha&days=15", "/v1/bundles?date=2026-12-07&rashi=mesha&days=0",
            "/v1/calendar?month=2026-13", "/v1/calendar?month=abc", "/v1/calendar?month=2026-11&lang=xx"}) {
            mvc.perform(get(q)).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").isString());
        }
    }

    @Test
    void unknownPathIs404() throws Exception {
        mvc.perform(get("/v1/nothing")).andExpect(status().isNotFound());
    }
}
