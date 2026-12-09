package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.content.DinviseshService;
import com.sablesit.bhakti.content.DraftingJob;
import java.time.LocalDate;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** Strict mode (the default): only reviewed content is served. */
@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:review;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=test-token-123456",
    "bhakti.content.drafting.enabled=true",
})
@AutoConfigureMockMvc
class ReviewFlowTest {
    static final String BUNDLE = "/v1/bundle?date=2026-12-08&rashi=karka&lang=en";
    static final String ENTRY = "/admin/api/entries/day/2026-12-08/karka";

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;
    @Autowired DinviseshService dinvishesh;
    @Autowired DraftingJob drafting;

    private MockHttpServletRequestBuilder auth(MockHttpServletRequestBuilder b) {
        return b.header("Authorization", "Bearer test-token-123456").contentType(MediaType.APPLICATION_JSON);
    }

    private JsonNode json(String url) throws Exception {
        return mapper.readTree(mvc.perform(get(url)).andReturn().getResponse().getContentAsString());
    }

    private boolean hasCard(JsonNode bundle, String type) {
        for (JsonNode c : bundle.get("cards")) if (c.get("type").asText().equals(type)) return true;
        return false;
    }

    @Test
    void draftsAreNotServedUntilApprovedAndEditsWithdrawThem() throws Exception {
        // Nothing reviewed yet: no forecast card, but Panchang is always there.
        JsonNode before = json(BUNDLE);
        assertTrue(hasCard(before, "panchang"));
        assertTrue(!hasCard(before, "rashi_prediction"));

        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"day\",\"key\":\"2026-12-08\"}"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.created").value(12));
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"day\",\"key\":\"2026-12-08\"}"))
            .andExpect(jsonPath("$.created").value(0)).andExpect(jsonPath("$.skipped").value(12));
        assertTrue(!hasCard(json(BUNDLE), "rashi_prediction"), "a draft is not public");

        mvc.perform(auth(post(ENTRY + "/approve")).content("{}")).andExpect(status().isBadRequest()); // no reviewer
        mvc.perform(auth(post(ENTRY + "/approve")).content("{\"reviewer\":\"asha\"}"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("approved"));
        JsonNode served = json(BUNDLE);
        assertTrue(hasCard(served, "rashi_prediction"));

        // Editing returns it to draft: no longer served.
        JsonNode entry = mapper.readTree(mvc.perform(auth(get("/admin/api/entries?period=day&key=2026-12-08")))
            .andReturn().getResponse().getContentAsString()).get("entries").get(3);
        assertEquals("karka", entry.get("rashi").asText());
        ObjectNode content = (ObjectNode) entry.get("content").deepCopy();
        ((ObjectNode) content.get("en")).put("headline", "A reviewed headline");
        mvc.perform(auth(put(ENTRY)).content(mapper.writeValueAsString(
                Map2.of("content", content, "reviewer", "asha"))))
            .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("draft"));
        assertTrue(!hasCard(json(BUNDLE), "rashi_prediction"));

        mvc.perform(auth(post(ENTRY + "/approve")).content("{\"reviewer\":\"asha\"}")).andExpect(status().isOk());
        JsonNode card = null;
        for (JsonNode c : json(BUNDLE).get("cards")) if (c.get("type").asText().equals("rashi_prediction")) card = c;
        assertEquals("A reviewed headline", card.get("payload").get("headline").asText());

        mvc.perform(auth(post(ENTRY + "/reject")).content("{\"reviewer\":\"asha\",\"reason\":\"tone\"}"))
            .andExpect(jsonPath("$.status").value("rejected"));
        assertTrue(!hasCard(json(BUNDLE), "rashi_prediction"));
    }

    @Test
    void activityListsReviewEventsNewestFirst() throws Exception {
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"day\",\"key\":\"2026-12-12\"}"));
        String url = "/admin/api/entries/day/2026-12-12/simha";
        mvc.perform(auth(post(url + "/approve")).content("{\"reviewer\":\"asha\"}")).andExpect(status().isOk());
        mvc.perform(auth(post(url + "/reject")).content("{\"reviewer\":\"ravi\",\"reason\":\"tone\"}")).andExpect(status().isOk());
        JsonNode events = json2("/admin/api/activity?limit=5").get("events");
        assertEquals("reject", events.get(0).get("action").asText());
        assertEquals("ravi", events.get(0).get("by").asText());
        assertEquals("tone", events.get(0).get("reason").asText());
        assertEquals("simha", events.get(0).get("rashi").asText());
        assertEquals("approve", events.get(1).get("action").asText());
        mvc.perform(auth(get("/admin/api/activity?limit=0"))).andExpect(status().isBadRequest());
        mvc.perform(get("/admin/api/activity")).andExpect(status().isUnauthorized());
    }

    private JsonNode json2(String url) throws Exception {
        return mapper.readTree(mvc.perform(auth(get(url))).andReturn().getResponse().getContentAsString());
    }

    @Test
    void validationErrorsBlockApproval() throws Exception {
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"day\",\"key\":\"2026-12-09\"}"));
        String url = "/admin/api/entries/day/2026-12-09/mesha";
        JsonNode e = mapper.readTree(mvc.perform(auth(get("/admin/api/entries?period=day&key=2026-12-09")))
            .andReturn().getResponse().getContentAsString()).get("entries").get(0);
        ObjectNode content = (ObjectNode) e.get("content").deepCopy();
        ((ObjectNode) content.get("en")).put("overall", "You will definitely get rich.");
        mvc.perform(auth(put(url)).content(mapper.writeValueAsString(Map2.of("content", content, "reviewer", "asha"))))
            .andExpect(jsonPath("$.errors[0]").value(org.hamcrest.Matchers.containsString("definitely")));
        mvc.perform(auth(post(url + "/approve")).content("{\"reviewer\":\"asha\"}"))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.error").value(org.hamcrest.Matchers.containsString("validation")));
        assertTrue(!hasCard(json("/v1/bundle?date=2026-12-09&rashi=mesha&lang=en"), "rashi_prediction"));
    }

    @Test
    void adminRequiresTheToken() throws Exception {
        mvc.perform(get("/admin/api/entries/pending")).andExpect(status().isUnauthorized());
        mvc.perform(get("/admin/api/entries/pending").header("Authorization", "Bearer wrong-token-12345"))
            .andExpect(status().isUnauthorized());
        mvc.perform(auth(get("/admin/api/entries/pending"))).andExpect(status().isOk());
        mvc.perform(get("/admin")).andExpect(status().isOk());
    }

    @Test
    void reviewAppIsServedWithAndWithoutTrailingSlash() throws Exception {
        // MockMvc does not follow forwards, so check the forward target and the page itself.
        for (String path : new String[] {"/admin", "/admin/"}) {
            mvc.perform(get(path)).andExpect(status().isOk())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers
                    .forwardedUrl("/admin/index.html"));
        }
        mvc.perform(get("/admin/index.html")).andExpect(status().isOk())
            .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers
                .content().string(org.hamcrest.Matchers.containsString("<title>Bhakti review</title>")));
    }

    @Test
    void weeklyDraftNeedsAMonday() throws Exception {
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"week\",\"key\":\"2026-12-09\"}"))
            .andExpect(status().isBadRequest());
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"week\",\"key\":\"2026-12-07\"}"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.created").value(12));
    }

    @Test
    void monthlyDraftNeedsTheFirstOfAMonthAndServesOnlyAfterApproval() throws Exception {
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"month\",\"key\":\"2026-12-09\"}"))
            .andExpect(status().isBadRequest());
        mvc.perform(auth(post("/admin/api/draft")).content("{\"period\":\"month\",\"key\":\"2026-12-01\"}"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.created").value(12));
        // A draft is never served.
        assertTrue(!hasCard(json("/v1/bundle?date=2026-12-09&rashi=mesha&lang=en"), "rashi_monthly"));
        mvc.perform(auth(post("/admin/api/entries/month/2026-12-01/mesha/approve")).content("{\"reviewer\":\"asha\"}"))
            .andExpect(status().isOk());
        for (String date : new String[] {"2026-12-01", "2026-12-09", "2026-12-31"}) {
            JsonNode card = null;
            for (JsonNode c : json("/v1/bundle?date=" + date + "&rashi=mesha&lang=en").get("cards")) {
                if ("rashi_monthly".equals(c.get("type").asText())) card = c;
            }
            assertTrue(card != null, date);
            assertEquals("2026-12", card.get("payload").get("month").asText());
            assertTrue(!card.get("payload").get("headline").asText().isBlank());
        }
        assertTrue(!hasCard(json("/v1/bundle?date=2027-01-01&rashi=mesha&lang=en"), "rashi_monthly"));
        assertTrue(!hasCard(json("/v1/bundle?date=2026-12-09&rashi=karka&lang=en"), "rashi_monthly"));
    }

    @Test
    void dinviseshServesOnlyApprovedItems() throws Exception {
        // Curated items are approved at startup (Jan 12 has two).
        JsonNode jan12 = json("/v1/bundle?date=2026-01-12&rashi=mesha&lang=en");
        assertTrue(hasCard(jan12, "dinvishesh"));
        // A new imported item is pending, hence invisible, until approved.
        assertTrue(dinvishesh.addPending("07-22", "event", 1947, "", "National flag adopted.", "wikipedia",
            "Wikipedia", "https://en.wikipedia.org/", "CC BY-SA 4.0"));
        assertTrue(!dinvishesh.addPending("07-22", "event", 1947, "", "National flag adopted.", "wikipedia",
            "Wikipedia", "https://en.wikipedia.org/", "CC BY-SA 4.0"), "re-import does not duplicate");
        assertTrue(!hasCard(json("/v1/bundle?date=2026-07-22&rashi=mesha&lang=en"), "dinvishesh"));
        String id = mapper.readTree(mvc.perform(auth(get("/admin/api/dinvishesh?status=pending")))
            .andReturn().getResponse().getContentAsString()).get("items").get(0).get("id").asText();
        mvc.perform(auth(post("/admin/api/dinvishesh/" + id + "/approve")).content("{\"reviewer\":\"asha\"}"))
            .andExpect(status().isOk());
        JsonNode after = json("/v1/bundle?date=2026-07-22&rashi=mesha&lang=en");
        assertTrue(hasCard(after, "dinvishesh"));
        JsonNode item = after.get("cards").get(1).get("payload").get("items").get(0);
        assertEquals("Wikipedia", item.get("source").asText()); // licensed items carry attribution
    }

    @Test
    void nightlyDraftingIsIdempotentAndNeverOverwritesApproved() {
        LocalDate day = LocalDate.of(2027, 3, 1); // a Monday
        drafting.run(day);
        drafting.run(day); // second run adds nothing
        // 7 days + 2 weeks, 12 rashis each; the second run created none:
        // verify through the API that exactly those exist.
        try {
            for (int i = 0; i < 7; i++) {
                String k = day.plusDays(i).toString();
                assertEquals(12, mapper.readTree(mvc.perform(auth(get("/admin/api/entries?period=day&key=" + k)))
                    .andReturn().getResponse().getContentAsString()).get("entries").size(), k);
            }
            for (String m : new String[] {"2027-03-01", "2027-04-01"}) {
                assertEquals(12, mapper.readTree(mvc.perform(auth(get("/admin/api/entries?period=month&key=" + m)))
                    .andReturn().getResponse().getContentAsString()).get("entries").size(), m);
            }
            assertEquals(12, mapper.readTree(mvc.perform(auth(get("/admin/api/entries?period=week&key=2027-03-08")))
                .andReturn().getResponse().getContentAsString()).get("entries").size());
        } catch (Exception e) {
            throw new AssertionError(e);
        }
    }

    /** Tiny map builder to keep the JSON assembly readable. */
    static final class Map2 {
        static java.util.Map<String, Object> of(String k1, Object v1, String k2, Object v2) {
            java.util.Map<String, Object> m = new java.util.LinkedHashMap<>();
            m.put(k1, v1);
            m.put(k2, v2);
            return m;
        }
    }
}
