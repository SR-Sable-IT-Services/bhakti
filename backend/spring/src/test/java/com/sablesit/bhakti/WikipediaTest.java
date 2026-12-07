package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sablesit.bhakti.content.WikipediaClient;
import com.sablesit.bhakti.content.WikipediaParsers;
import com.sablesit.bhakti.content.WikipediaParsers.Candidate;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.Test;

class WikipediaTest {
    static final ObjectMapper M = new ObjectMapper();

    private static String resource(String name) throws IOException {
        try (var in = WikipediaTest.class.getResourceAsStream("/" + name)) {
            return new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    private static void assertSame(JsonNode expected, WikipediaParsers.Parsed got, String lang) {
        assertEquals(expected.get("skipped").asInt(), got.skipped());
        assertEquals(expected.get("items").size(), got.items().size());
        for (int i = 0; i < got.items().size(); i++) {
            JsonNode e = expected.get("items").get(i);
            Candidate c = got.items().get(i);
            String where = lang + " #" + i;
            assertEquals(e.get("origin").asText(), c.origin(), where);
            assertEquals(e.get("kind").asText(), c.kind(), where);
            assertEquals(e.has("year") ? e.get("year").asInt() : null, c.year(), where);
            assertEquals(e.at("/text/" + lang).asText(), lang.equals("mr") ? c.mr() : c.en(), where);
            assertEquals(e.get("relevance").asInt(), c.relevance(), where);
            assertEquals(e.at("/source/name").asText(), c.sourceName(), where);
            assertEquals(e.at("/source/url").asText(), c.sourceUrl(), where);
            assertEquals(e.at("/source/license").asText(), c.license(), where);
        }
    }

    @Test
    void marathiParserMatchesNode() throws Exception {
        JsonNode golden = M.readTree(resource("golden-ingest.json"));
        var got = WikipediaParsers.parseMarathiDayPage(resource("mr-december-8.wikitext"), "डिसेंबर ८", 123L);
        assertTrue(got.items().size() > 20);
        assertSame(golden.get("mr"), got, "mr");
    }

    @Test
    void englishParserMatchesNode() throws Exception {
        JsonNode golden = M.readTree(resource("golden-ingest.json"));
        var got = WikipediaParsers.parseEnglishFeed(M.readTree(resource("en-onthisday-12-08.json")), "12-08");
        assertFalse(got.items().isEmpty());
        assertSame(golden.get("en"), got, "en");
    }

    @Test
    void plainStripsMarkup() {
        assertEquals("एक दोन तीन", WikipediaParsers.plain("[[a|एक]] '''दोन''' {{x|y}}<ref>r</ref> [[तीन]]"));
        assertEquals("Hello world", WikipediaParsers.plain("<!-- c -->[https://e.org Hello]  world"));
    }

    @Test
    void pageTitleUsesDevanagariDigits() {
        assertEquals("डिसेंबर ८", WikipediaParsers.pageTitle("12-08"));
        assertEquals("जानेवारी १२", WikipediaParsers.pageTitle("01-12"));
    }

    @Test
    void clientIdentifiesItselfAndRetriesOn429() throws Exception {
        AtomicInteger calls = new AtomicInteger();
        AtomicReference<String> agent = new AtomicReference<>();
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/api/rest_v1/feed/onthisday/all/12/08", ex -> {
            agent.set(ex.getRequestHeaders().getFirst("User-Agent"));
            boolean limited = calls.incrementAndGet() == 1;
            byte[] b = (limited ? "slow down" : "{\"events\":[]}").getBytes(StandardCharsets.UTF_8);
            if (limited) ex.getResponseHeaders().add("Retry-After", "7");
            ex.sendResponseHeaders(limited ? 429 : 200, b.length);
            ex.getResponseBody().write(b);
            ex.close();
        });
        server.start();
        try {
            List<Long> slept = new ArrayList<>();
            String base = "http://127.0.0.1:" + server.getAddress().getPort();
            var client = new WikipediaClient(M, "ops@example.org", base, base, 3, slept::add);
            assertEquals(0, client.fetchEnglishFeed("12-08").get("events").size());
            assertEquals(2, calls.get());
            assertEquals(List.of(7000L), slept);
            assertEquals("bhakti-content/0.1 (ops@example.org)", agent.get());

            var noContact = new WikipediaClient(M, "", base, base, 3, slept::add);
            assertThrows(IllegalArgumentException.class, () -> noContact.fetchEnglishFeed("12-08"));
        } finally {
            server.stop(0);
        }
    }

    @Test
    void clientGivesUpAfterRetries() throws Exception {
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", ex -> {
            ex.sendResponseHeaders(429, -1);
            ex.close();
        });
        server.start();
        try {
            String base = "http://127.0.0.1:" + server.getAddress().getPort();
            var client = new WikipediaClient(M, "c", base, base, 2, ms -> { });
            assertTrue(assertThrows(IOException.class, () -> client.fetchEnglishFeed("01-01")).getMessage().contains("429"));
        } finally {
            server.stop(0);
        }
    }
}
