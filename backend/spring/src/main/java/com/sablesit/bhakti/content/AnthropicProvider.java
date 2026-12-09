package com.sablesit.bhakti.content;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.util.DefaultIndenter;
import com.fasterxml.jackson.core.util.DefaultPrettyPrinter;
import com.fasterxml.jackson.core.util.Separators;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.io.IOException;
import java.io.InputStream;
import java.util.Map;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * Drafts forecasts with Claude over the plain Messages API (port of providers/anthropic.mjs).
 * Output is constrained to the forecast JSON schema; refusals and truncation are errors, never
 * partial content. Everything it writes is still a DRAFT that a person must approve.
 */
public class AnthropicProvider implements ForecastProvider {
    private final RestClient http;
    private final ObjectMapper mapper;
    private final FactsBuilder facts;
    private final String model;
    private final JsonNode prompts;

    public AnthropicProvider(RestClient http, ObjectMapper mapper, FactsBuilder facts, String model) {
        this.http = http;
        this.mapper = mapper;
        this.facts = facts;
        this.model = model;
        try (InputStream in = AnthropicProvider.class.getResourceAsStream("/data/prompts.json")) {
            this.prompts = mapper.readTree(in);
        } catch (IOException e) {
            throw new IllegalStateException("prompts.json missing", e);
        }
    }

    @Override
    public String name() {
        return "anthropic:" + model;
    }

    @Override
    public JsonNode generate(String period, String key, String rashi) throws ProviderException {
        boolean week = ForecastEntry.WEEK.equals(period);
        boolean month = ForecastEntry.MONTH.equals(period);
        ObjectNode f = month ? facts.month(key, rashi) : week ? facts.week(key, rashi) : facts.day(key, rashi);
        String system = prompts.get(week ? "weeklySystem" : "system").asText() + (month ? "\n" + monthlyAddendum() : "");
        String user = (month ? "Write the monthly outlook for this rashi." : week ? "Write the weekly outlook for this rashi." : "Write the guidance for this day and rashi.")
            + "\n\nFacts:\n" + pretty(f);

        ObjectNode body = mapper.createObjectNode();
        body.put("model", model);
        body.put("max_tokens", 8000);
        body.put("system", system);
        body.putArray("messages").addObject().put("role", "user").put("content", user);
        ObjectNode format = body.putObject("output_config");
        format.put("effort", "medium");
        ObjectNode fmt = format.putObject("format");
        fmt.put("type", "json_schema");
        fmt.set("schema", prompts.get("schema"));

        JsonNode response;
        try {
            response = http.post().uri("/v1/messages").body(body).retrieve().body(JsonNode.class);
        } catch (RestClientException e) {
            throw new ProviderException("Anthropic request failed: " + e.getMessage(), e);
        }
        return parse(response);
    }

    /** The extra instructions for a monthly outlook (data/monthly-prompt.txt, kept next to the generated prompts). */
    private static String monthlyAddendum() {
        try (InputStream in = AnthropicProvider.class.getResourceAsStream("/data/monthly-prompt.txt")) {
            return new String(in.readAllBytes(), java.nio.charset.StandardCharsets.UTF_8);
        } catch (IOException | NullPointerException e) {
            throw new IllegalStateException("monthly-prompt.txt missing", e);
        }
    }

    /** Extracts the forecast JSON from a Messages API response. */
    JsonNode parse(JsonNode response) throws ProviderException {
        if (response == null) throw new ProviderException("empty response");
        String stop = response.path("stop_reason").asText("");
        if (stop.equals("refusal")) {
            throw new ProviderException("model refused (" + response.path("stop_details").path("category").asText("unknown") + ")");
        }
        if (stop.equals("max_tokens")) throw new ProviderException("response truncated");
        StringBuilder text = new StringBuilder();
        for (JsonNode block : response.path("content")) {
            if ("text".equals(block.path("type").asText())) text.append(block.path("text").asText());
        }
        try {
            return mapper.readTree(text.toString());
        } catch (JsonProcessingException e) {
            throw new ProviderException("response was not valid JSON", e);
        }
    }

    /** JSON.stringify(x, null, 2) look-alike so the prompt matches the Node one. */
    private String pretty(JsonNode node) {
        DefaultPrettyPrinter pp = new DefaultPrettyPrinter()
            .withSeparators(Separators.createDefaultInstance().withObjectFieldValueSpacing(Separators.Spacing.AFTER));
        DefaultIndenter indent = new DefaultIndenter("  ", "\n");
        pp.indentObjectsWith(indent);
        pp.indentArraysWith(indent);
        try {
            return mapper.writer(pp).writeValueAsString(node);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }

    static Map<String, String> headers(String apiKey) {
        return Map.of("x-api-key", apiKey, "anthropic-version", "2023-06-01");
    }
}
