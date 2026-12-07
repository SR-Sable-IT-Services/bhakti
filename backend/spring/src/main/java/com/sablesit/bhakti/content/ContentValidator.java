package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

/** Port of backend/content/validate.mjs: what a reviewer should never have to read. */
public final class ContentValidator {
    private ContentValidator() {}

    public static final List<String> LANGS = List.of("mr", "en");
    public static final List<String> FIELDS = List.of("headline", "overall", "career", "money", "health",
        "relations", "luckyColour", "caution");
    static final Map<String, Integer> MAX_LEN = Map.of("headline", 80, "overall", 320, "career", 180,
        "money", 180, "health", 180, "relations", 180, "luckyColour", 30, "caution", 160);

    private static final Map<String, List<String>> BANNED = Map.of(
        "en", List.of("death", "die ", "dead", "kill", "suicide", "cancer", "disease", "surgery", "accident",
            "divorce", "lawsuit", "arrest", "guarantee", "definitely", "certainly", "100%", "will surely",
            "must buy", "invest in"),
        "mr", List.of("मृत्यू", "मरण", "आत्महत्या", "कर्करोग", "अपघात", "घटस्फोट", "खटला", "अटक", "हमखास",
            "निश्चितच", "नक्कीच", "१००%", "शंभर टक्के", "आजारपण", "शस्त्रक्रिया"));

    private static final Pattern DEVANAGARI = Pattern.compile("[\\u0900-\\u097F]");
    private static final Pattern LATIN = Pattern.compile("[A-Za-z]");
    private static final Pattern MONEY = Pattern.compile("[₹$]|\\brs\\.?\\s*\\d|रु\\.?\\s*[\\d०-९]",
        Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);

    public record Result(List<String> errors, List<String> warnings) {}

    private static int count(String s, Pattern p) {
        int n = 0;
        var m = p.matcher(s);
        while (m.find()) n++;
        return n;
    }

    /** Validates a {mr, en} content object. */
    public static Result validate(JsonNode content) {
        List<String> errors = new ArrayList<>();
        List<String> warnings = new ArrayList<>();
        for (String lang : LANGS) {
            JsonNode c = content == null ? null : content.get(lang);
            if (c == null || !c.isObject()) {
                errors.add(lang + ": missing");
                continue;
            }
            for (String f : FIELDS) {
                JsonNode node = c.get(f);
                if (node == null || !node.isTextual() || node.asText().isBlank()) {
                    errors.add(lang + "." + f + ": missing or empty");
                    continue;
                }
                String v = node.asText();
                if (v.length() > MAX_LEN.get(f)) {
                    errors.add(lang + "." + f + ": " + v.length() + " chars (max " + MAX_LEN.get(f) + ")");
                }
                String low = v.toLowerCase();
                for (String bad : BANNED.get(lang)) {
                    if (low.contains(bad.toLowerCase())) errors.add(lang + "." + f + ": contains \"" + bad.trim() + "\"");
                }
                if (MONEY.matcher(v).find()) warnings.add(lang + "." + f + ": mentions an amount of money");
                int dev = count(v, DEVANAGARI);
                int lat = count(v, LATIN);
                if (!f.equals("luckyColour")) {
                    if (lang.equals("mr") && dev < lat) errors.add(lang + "." + f + ": not mainly Devanagari");
                    if (lang.equals("en") && dev > 0) errors.add(lang + "." + f + ": contains Devanagari");
                }
            }
            JsonNode n = c.get("luckyNumber");
            if (n == null || !n.isIntegralNumber() || n.asInt() < 1 || n.asInt() > 9) {
                errors.add(lang + ".luckyNumber: must be 1-9");
            }
        }
        if (content != null && content.has("mr") && content.has("en")
            && !content.get("mr").path("luckyNumber").equals(content.get("en").path("luckyNumber"))) {
            warnings.add("luckyNumber differs between mr and en");
        }
        return new Result(errors, warnings);
    }
}
