package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sablesit.bhakti.content.ForecastProvider;
import com.sablesit.bhakti.content.TemplateProvider;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;
import org.springframework.http.MediaType;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** Drafting with a flaky provider, and the Wikipedia import + approve flow against a stub server. */
@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:import;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=test-token-123456",
    "bhakti.wikimedia.contact=ops@example.org",
})
@AutoConfigureMockMvc
class ImportFlowTest {
    static HttpServer wiki;

    static {
        try {
            wiki = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
            wiki.createContext("/w/api.php", ex -> {
                String wikitext = read("/mr-december-8.wikitext");
                var m = new ObjectMapper();
                var page = m.createObjectNode();
                var rev = page.putArray("revisions").addObject();
                rev.put("revid", 99);
                rev.putObject("slots").putObject("main").put("content", wikitext);
                var root = m.createObjectNode();
                root.putObject("query").putArray("pages").add(page);
                send(ex, m.writeValueAsString(root));
            });
            wiki.createContext("/api/rest_v1/feed/onthisday/all/12/08", ex -> send(ex, read("/en-onthisday-12-08.json")));
            wiki.start();
        } catch (IOException e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    static String read(String name) throws IOException {
        try (var in = ImportFlowTest.class.getResourceAsStream(name)) {
            return new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    static void send(com.sun.net.httpserver.HttpExchange ex, String body) throws IOException {
        byte[] b = body.getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().add("Content-Type", "application/json; charset=utf-8");
        ex.sendResponseHeaders(200, b.length);
        ex.getResponseBody().write(b);
        ex.close();
    }

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry r) {
        String base = "http://127.0.0.1:" + wiki.getAddress().getPort();
        r.add("bhakti.wikimedia.mr-base", () -> base);
        r.add("bhakti.wikimedia.en-base", () -> base);
    }

    @AfterAll
    static void stop() {
        wiki.stop(0);
    }

    /** Fails for one rashi, like a refusal from a real model. */
    @TestConfiguration
    static class Flaky {
        @Bean
        @Primary
        ForecastProvider flaky(ObjectMapper mapper) {
            TemplateProvider real = new TemplateProvider(mapper);
            return new ForecastProvider() {
                public String name() {
                    return "flaky";
                }

                public JsonNode generate(String period, String key, String rashi) throws ProviderException {
                    if (rashi.equals("simha")) throw new ProviderException("model refused (test)");
                    return real.generate(period, key, rashi);
                }
            };
        }
    }

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;

    private MockHttpServletRequestBuilder auth(MockHttpServletRequestBuilder b) {
        return b.header("Authorization", "Bearer test-token-123456").contentType(MediaType.APPLICATION_JSON);
    }

    private JsonNode call(MockHttpServletRequestBuilder b, int expected) throws Exception {
        var res = mvc.perform(auth(b)).andExpect(status().is(expected)).andReturn().getResponse();
        return mapper.readTree(res.getContentAsString());
    }

    @Test
    void draftingKeepsGoingWhenOneRashiFails() throws Exception {
        JsonNode r = call(post("/admin/api/draft").content("{\"period\":\"day\",\"key\":\"2026-12-09\"}"), 200);
        assertEquals(11, r.get("created").asInt());
        assertEquals(1, r.get("failed").size());
        assertTrue(r.get("failed").get(0).asText().startsWith("simha: model refused"));
        // The failed one can be retried later; the rest are skipped.
        JsonNode again = call(post("/admin/api/draft").content("{\"period\":\"day\",\"key\":\"2026-12-09\"}"), 200);
        assertEquals(11, again.get("skipped").asInt());
        JsonNode list = call(get("/admin/api/entries?period=day&key=2026-12-09"), 200);
        assertEquals(11, list.get("entries").size());
        assertEquals("flaky", list.get("entries").get(0).get("source").asText());
    }

    @Test
    void importsPendingItemsAndEnforcesValidationOnApprove() throws Exception {
        JsonNode r = call(post("/admin/api/dinvishesh/import").content("{\"monthDay\":\"12-08\",\"source\":\"both\"}"), 200);
        int added = r.get("results").get(0).get("added").asInt() + r.get("results").get(1).get("added").asInt();
        assertTrue(added > 20, r.toString());
        assertTrue(r.get("results").get(0).get("found").asBoolean());

        // Importing again adds nothing.
        JsonNode again = call(post("/admin/api/dinvishesh/import").content("{\"monthDay\":\"12-08\"}"), 200);
        assertEquals(0, again.get("results").get(0).get("added").asInt());
        assertEquals(0, again.get("results").get(1).get("added").asInt());

        JsonNode pending = call(get("/admin/api/dinvishesh?status=pending"), 200);
        assertTrue(pending.get("items").size() >= added);

        // Imported items are not public until approved.
        JsonNode bundle = mapper.readTree(mvc.perform(get("/v1/bundle?date=2026-12-08&rashi=karka&lang=en"))
            .andReturn().getResponse().getContentAsString());
        assertTrue(bundle.toString().indexOf("wikimedia") < 0);

        String id = null;
        for (JsonNode i : pending.get("items")) {
            if (i.get("origin").asText().equals("wikimedia-en")) {
                id = i.get("id").asText();
                break;
            }
        }
        JsonNode ok = call(post("/admin/api/dinvishesh/" + id + "/approve").content("{\"reviewer\":\"Asha\"}"), 200);
        assertEquals("approved", ok.get("status").asText());
        call(post("/admin/api/dinvishesh/" + id + "/approve").content("{}"), 400);
    }

    @Test
    void voiceRenderNeedsATtsProvider() throws Exception {
        call(post("/admin/api/voice/render").content("{\"from\":\"2026-12-10\",\"days\":1}"), 409);
        call(post("/admin/api/voice/render").content("{\"from\":\"nope\"}"), 400);
    }

    @Test
    void badImportRequests() throws Exception {
        call(post("/admin/api/dinvishesh/import").content("{\"monthDay\":\"13-40\"}"), 400);
        call(post("/admin/api/dinvishesh/import").content("{\"monthDay\":\"12-08\",\"source\":\"fr\"}"), 400);
    }
}
