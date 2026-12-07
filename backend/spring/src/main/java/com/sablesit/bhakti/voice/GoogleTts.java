package com.sablesit.bhakti.voice;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.io.IOException;
import java.util.Base64;
import java.util.Map;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * Google Cloud Text-to-Speech over REST with an API key (port of backend/api/google-tts.mjs).
 * The request shape follows the Node client; it has not been run against the live service.
 */
public class GoogleTts implements Tts {
    private static final Map<String, String> LANG_CODE = Map.of("mr", "mr-IN", "en", "en-IN");
    private final RestClient http;
    private final String apiKey;

    public GoogleTts(RestClient http, String apiKey) {
        this.http = http;
        this.apiKey = apiKey;
    }

    @Override
    public byte[] synthesize(String text, String lang, String voiceName) throws IOException {
        String code = LANG_CODE.get(lang);
        if (code == null) throw new IOException("unsupported language: " + lang);
        var mapper = new com.fasterxml.jackson.databind.ObjectMapper();
        ObjectNode body = mapper.createObjectNode();
        body.putObject("input").put("text", text);
        ObjectNode voice = body.putObject("voice").put("languageCode", code);
        if (voiceName != null && !voiceName.isBlank()) voice.put("name", voiceName);
        body.putObject("audioConfig").put("audioEncoding", "MP3").put("speakingRate", 0.95);
        JsonNode res;
        try {
            res = http.post().uri("/v1/text:synthesize").header("x-goog-api-key", apiKey).body(body)
                .retrieve().body(JsonNode.class);
        } catch (RestClientException e) {
            throw new IOException("Cloud TTS request failed: " + e.getMessage(), e);
        }
        String audio = res == null ? "" : res.path("audioContent").asText("");
        if (audio.isEmpty()) throw new IOException("Cloud TTS returned no audio");
        return Base64.getDecoder().decode(audio);
    }
}
