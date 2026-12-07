package com.sablesit.bhakti.voice;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.Optional;

/**
 * The spoken summary for a bundle and its content-address key (port of backend/api/voice-script.mjs).
 * The audio never contains the user's name: it is shared by everyone with the same text.
 */
public final class VoiceScript {
    private VoiceScript() {}

    private static final ObjectMapper MAPPER = new ObjectMapper();

    /** The script, or empty when there is nothing worth speaking (no approved forecast). */
    @SuppressWarnings("unchecked")
    public static Optional<String> of(Map<String, Object> bundle) {
        String lang = (String) bundle.get("lang");
        boolean mr = "mr".equals(lang);
        if (!mr && !"en".equals(lang)) return Optional.empty();
        Map<String, Object> p = card(bundle, "panchang");
        Map<String, Object> r = card(bundle, "rashi_prediction");
        Map<String, Object> d = card(bundle, "dinvishesh");
        if (p == null || r == null) return Optional.empty();

        String paksha = (String) p.get("paksha");
        String pakshaText = mr
            ? ("shukla".equals(paksha) ? "शुक्ल पक्ष" : "krishna".equals(paksha) ? "कृष्ण पक्ष" : paksha)
            : ("shukla".equals(paksha) ? "Shukla paksha" : "krishna".equals(paksha) ? "Krishna paksha" : paksha);
        List<String> parts = new ArrayList<>();
        parts.add(mr ? "शुभ प्रभात." : "Good morning.");
        parts.add(mr ? "आज " + pakshaText + ", " + p.get("tithi") + ", " + p.get("nakshatra") + " नक्षत्र."
            : "Today is " + pakshaText + ", " + p.get("tithi") + ", nakshatra " + p.get("nakshatra") + ".");
        List<Map<String, Object>> specials = (List<Map<String, Object>>) p.get("specials");
        if (specials != null && !specials.isEmpty()) {
            StringBuilder names = new StringBuilder();
            for (Map<String, Object> s : specials) names.append(names.length() > 0 ? ", " : "").append(s.get("name"));
            parts.add(mr ? "आजचे विशेष: " + names + "." : "Today's special: " + names + ".");
        }
        parts.add(String.valueOf(r.get("headline")));
        parts.add(String.valueOf(r.get("overall")));
        if (d != null) {
            List<Map<String, Object>> items = (List<Map<String, Object>>) d.get("items");
            if (items != null && !items.isEmpty()) {
                parts.add((mr ? "दिनविशेष: " : "On this day: ") + items.get(0).get("text"));
            }
        }
        return Optional.of(String.join(" ", parts));
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> card(Map<String, Object> bundle, String type) {
        for (Map<String, Object> c : (List<Map<String, Object>>) bundle.get("cards")) {
            if (type.equals(c.get("type"))) return (Map<String, Object>) c.get("payload");
        }
        return null;
    }

    /** Identical text and voice give the same key, so cities with the same text share one file. */
    public static String key(String script, String lang, String voiceName) {
        try {
            String json = MAPPER.writeValueAsString(List.of(lang, voiceName == null ? "" : voiceName, script));
            byte[] h = MessageDigest.getInstance("SHA-256").digest(json.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(h).substring(0, 32);
        } catch (NoSuchAlgorithmException | com.fasterxml.jackson.core.JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }
}
