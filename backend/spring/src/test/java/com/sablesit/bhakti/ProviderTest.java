package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sablesit.bhakti.content.AnthropicProvider;
import com.sablesit.bhakti.content.FactsBuilder;
import com.sablesit.bhakti.content.ForecastProvider;
import com.sablesit.bhakti.content.TemplateProvider;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;

class ProviderTest {
    static final ObjectMapper M = new ObjectMapper();
    HttpServer server;
    final AtomicReference<String> lastBody = new AtomicReference<>();
    final AtomicReference<String> lastKey = new AtomicReference<>();
    volatile int status = 200;
    volatile String reply = "";

    @BeforeEach
    void start() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/v1/messages", ex -> {
            lastBody.set(new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            lastKey.set(ex.getRequestHeaders().getFirst("x-api-key") + "|" + ex.getRequestHeaders().getFirst("anthropic-version"));
            byte[] b = reply.getBytes(StandardCharsets.UTF_8);
            ex.getResponseHeaders().add("Content-Type", "application/json");
            ex.sendResponseHeaders(status, b.length);
            ex.getResponseBody().write(b);
            ex.close();
        });
        server.start();
    }

    @AfterEach
    void stop() {
        server.stop(0);
    }

    private AnthropicProvider provider() {
        RestClient http = RestClient.builder().baseUrl("http://127.0.0.1:" + server.getAddress().getPort())
            .defaultHeader("x-api-key", "k").defaultHeader("anthropic-version", "2023-06-01").build();
        return new AnthropicProvider(http, M, new FactsBuilder(M), "test-model");
    }

    private String response(String stop, String text) throws Exception {
        var r = M.createObjectNode();
        r.put("stop_reason", stop);
        r.putArray("content").addObject().put("type", "text").put("text", text);
        return M.writeValueAsString(r);
    }

    @Test
    void factsMatchTheNodeService() throws Exception {
        FactsBuilder facts = new FactsBuilder(M);
        JsonNode cases = M.readTree(getClass().getResourceAsStream("/golden-facts.json"));
        assertTrue(cases.size() >= 6);
        for (JsonNode c : cases) {
            JsonNode got = c.get("kind").asText().equals("week")
                ? facts.week(c.get("weekStart").asText(), c.get("rashi").asText())
                : facts.day(c.get("date").asText(), c.get("rashi").asText());
            assertEquals(c.get("expected"), got, c.toString().substring(0, 60));
        }
    }

    @Test
    void anthropicSendsStructuredRequestAndReturnsContent() throws Exception {
        JsonNode content = new TemplateProvider(M).generate("day", "2026-12-07", "karka");
        reply = response("end_turn", M.writeValueAsString(content));
        JsonNode got = provider().generate("day", "2026-12-07", "karka");
        assertEquals(content, got);

        JsonNode sent = M.readTree(lastBody.get());
        assertEquals("test-model", sent.get("model").asText());
        assertEquals("json_schema", sent.at("/output_config/format/type").asText());
        assertTrue(sent.at("/output_config/format/schema/required").toString().contains("mr"));
        assertTrue(sent.get("system").asText().length() > 200);
        String user = sent.at("/messages/0/content").asText();
        assertTrue(user.startsWith("Write the guidance for this day and rashi.\n\nFacts:\n{"));
        assertTrue(user.contains("\"chandraBala\""));
    }

    @Test
    void monthlyUsesTheMonthlyPromptAndFacts() throws Exception {
        reply = response("end_turn", "{}");
        provider().generate("month", "2026-12-01", "karka");
        JsonNode sent = M.readTree(lastBody.get());
        assertTrue(sent.get("system").asText().contains("MONTHLY outlook"));
        String user = sent.at("/messages/0/content").asText();
        assertTrue(user.startsWith("Write the monthly outlook for this rashi."));
        assertTrue(user.contains("favourableDayCount"));
    }

    @Test
    void weeklyUsesTheWeeklyPrompt() throws Exception {
        reply = response("end_turn", "{}");
        provider().generate("week", "2026-12-07", "karka");
        JsonNode sent = M.readTree(lastBody.get());
        assertTrue(sent.get("system").asText().contains("WEEKLY outlook"));
        assertTrue(sent.at("/messages/0/content").asText().startsWith("Write the weekly outlook for this rashi."));
    }

    @Test
    void refusalTruncationAndBadJsonAreErrors() throws Exception {
        reply = "{\"stop_reason\":\"refusal\",\"stop_details\":{\"category\":\"cyber\"},\"content\":[]}";
        assertTrue(assertThrows(ForecastProvider.ProviderException.class,
            () -> provider().generate("day", "2026-12-07", "karka")).getMessage().contains("refused (cyber)"));
        reply = response("max_tokens", "{\"mr\":");
        assertTrue(assertThrows(ForecastProvider.ProviderException.class,
            () -> provider().generate("day", "2026-12-07", "karka")).getMessage().contains("truncated"));
        reply = response("end_turn", "not json");
        assertThrows(ForecastProvider.ProviderException.class, () -> provider().generate("day", "2026-12-07", "karka"));
        status = 500;
        reply = "{}";
        assertTrue(assertThrows(ForecastProvider.ProviderException.class,
            () -> provider().generate("day", "2026-12-07", "karka")).getMessage().contains("request failed"));
    }
}
