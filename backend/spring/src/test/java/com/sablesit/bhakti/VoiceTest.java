package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sablesit.bhakti.voice.Tts;
import com.sablesit.bhakti.voice.VoiceScript;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.http.MediaType;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:voice;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.admin.token=test-token-123456",
    "bhakti.content.auto-approve-templates=true",
    "bhakti.voice.enabled=true",
    "bhakti.public-base-url=https://api.example.org/",
    "bhakti.voice.name.mr=mr-IN-Wavenet-A",
})
@AutoConfigureMockMvc
class VoiceTest {
    static final Path DIR;
    static final AtomicInteger CALLS = new AtomicInteger();

    static {
        try {
            DIR = Files.createTempDirectory("bhakti-audio");
        } catch (IOException e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry r) {
        r.add("bhakti.voice.dir", DIR::toString);
    }

    @TestConfiguration
    static class Fake {
        @Bean
        Tts tts() {
            return (text, lang, voice) -> {
                if (CALLS.incrementAndGet() == 3) throw new IOException("quota");
                return ("MP3:" + lang + ":" + voice).getBytes(StandardCharsets.UTF_8);
            };
        }
    }

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;

    @Test
    void scriptAndKeyMatchTheNodeService() throws Exception {
        JsonNode golden = mapper.readTree(getClass().getResourceAsStream("/golden-voice.json"));
        JsonNode bundles = mapper.readTree(getClass().getResourceAsStream("/golden-api.json"));
        assertEquals(48, golden.size());
        for (JsonNode g : golden) {
            JsonNode expected = null;
            for (JsonNode b : bundles) if (b.get("path").asText().equals(g.get("path").asText())) expected = b.get("expected");
            @SuppressWarnings("unchecked")
            Map<String, Object> bundle = mapper.convertValue(expected, Map.class);
            String script = VoiceScript.of(bundle).orElseThrow();
            assertEquals(g.get("script").asText(), script, g.get("path").asText());
            assertEquals(g.get("keyDefault").asText(), VoiceScript.key(script, expected.get("lang").asText(), ""));
            assertEquals(g.get("keyNamed").asText(), VoiceScript.key(script, expected.get("lang").asText(), "x-Wavenet-A"));
        }
    }

    @Test
    void noForecastMeansNoScript() {
        assertTrue(VoiceScript.of(Map.of("lang", "en", "cards", java.util.List.of(
            Map.of("type", "panchang", "payload", Map.of("paksha", "shukla", "tithi", "x", "nakshatra", "y"))))).isEmpty());
    }

    @Test
    void renderThenServe() throws Exception {
        String url = "/v1/bundle?date=2026-12-10&rashi=karka&lang=en";
        assertFalse(mapper.readTree(mvc.perform(get(url)).andReturn().getResponse().getContentAsString()).has("voice"));

        CALLS.set(0);
        JsonNode r = mapper.readTree(mvc.perform(post("/admin/api/voice/render")
            .header("Authorization", "Bearer test-token-123456").contentType(MediaType.APPLICATION_JSON)
            .content("{\"from\":\"2026-12-10\",\"days\":1,\"maxNew\":5}")).andExpect(status().isOk())
            .andReturn().getResponse().getContentAsString());
        assertEquals(5, r.get("rendered").asInt());
        assertTrue(r.get("capped").asBoolean());
        assertEquals(1, r.get("failed").size());
        assertTrue(r.get("failed").get(0).asText().contains("quota"));

        // Render the rest (the capped and failed ones) until karka/en is available.
        for (int i = 0; i < 4; i++) {
            mvc.perform(post("/admin/api/voice/render").header("Authorization", "Bearer test-token-123456")
                .contentType(MediaType.APPLICATION_JSON).content("{\"from\":\"2026-12-10\",\"days\":1}")).andExpect(status().isOk());
        }
        JsonNode b = mapper.readTree(mvc.perform(get(url)).andReturn().getResponse().getContentAsString());
        String audioUrl = b.at("/voice/audioUrl").asText();
        assertTrue(audioUrl.startsWith("https://api.example.org/v1/audio/") && audioUrl.endsWith(".mp3"), audioUrl);

        byte[] audio = mvc.perform(get(audioUrl.substring("https://api.example.org".length())))
            .andExpect(status().isOk()).andReturn().getResponse().getContentAsByteArray();
        assertArrayEquals("MP3:en:".getBytes(StandardCharsets.UTF_8), audio);

        // Marathi uses the configured voice name, so it is a different key and file.
        JsonNode mr = mapper.readTree(mvc.perform(get("/v1/bundle?date=2026-12-10&rashi=karka&lang=mr")).andReturn().getResponse().getContentAsString());
        String mrUrl = mr.at("/voice/audioUrl").asText();
        assertArrayEquals("MP3:mr:mr-IN-Wavenet-A".getBytes(StandardCharsets.UTF_8),
            mvc.perform(get(mrUrl.substring("https://api.example.org".length()))).andReturn().getResponse().getContentAsByteArray());
    }

    @Test
    void audioEndpointRejectsBadKeys() throws Exception {
        mvc.perform(get("/v1/audio/../../etc/passwd")).andExpect(status().is4xxClientError());
        mvc.perform(get("/v1/audio/nothex.mp3")).andExpect(status().isNotFound());
        mvc.perform(get("/v1/audio/00000000000000000000000000000000.mp3")).andExpect(status().isNotFound());
    }
}
