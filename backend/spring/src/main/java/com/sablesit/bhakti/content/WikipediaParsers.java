package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Turns Wikipedia material into candidate "this day" items. Ports of backend/dinvishesh/ingest.mjs
 * (Marathi wikitext) and ingest-en.mjs (English REST feed). Output is only ever stored as PENDING.
 */
public final class WikipediaParsers {
    private WikipediaParsers() {}

    /** A candidate item. {@code mr} or {@code en} is set, not both; relevance only orders the review queue. */
    public record Candidate(String origin, String kind, Integer year, String mr, String en, int relevance,
                            String sourceName, String sourceUrl, String license) {}

    public record Parsed(List<Candidate> items, int skipped) {}

    public static final List<String> MONTHS_MR = List.of("जानेवारी", "फेब्रुवारी", "मार्च", "एप्रिल", "मे", "जून",
        "जुलै", "ऑगस्ट", "सप्टेंबर", "ऑक्टोबर", "नोव्हेंबर", "डिसेंबर");
    private static final List<String> MONTHS_EN = List.of("January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December");
    private static final String DEVANAGARI_DIGITS = "०१२३४५६७८९";
    private static final String WS = "[\\s\\u00A0\\u2000-\\u200A\\u2028\\u2029\\u202F\\u205F\\u3000\\uFEFF]+";

    private static final List<Map.Entry<Pattern, String>> SECTION_KIND = List.of(
        Map.entry(Pattern.compile("ठळक घटना|घटना"), "event"),
        Map.entry(Pattern.compile("जन्म"), "birth"),
        Map.entry(Pattern.compile("मृत्यू|निधन"), "death"),
        Map.entry(Pattern.compile("प्रतिवार्षिक|सुट्ट्या|उत्सव|पालन"), "festival"));
    private static final List<String> RELEVANT_MR = List.of("भारत", "महाराष्ट्र", "मराठ", "मुंबई", "पुणे", "नाशिक",
        "नागपूर", "कोल्हापूर", "शिवाजी", "संभाजी", "पेशव", "टिळक", "आंबेडकर", "फुले", "गांधी", "संत ", "साहित्य",
        "कवी", "लेखक");
    private static final List<String> RELEVANT_EN = List.of("India", "Indian", "Maharashtra", "Marathi", "Mumbai",
        "Bombay", "Pune", "Gandhi", "Shivaji", "Tilak", "Ambedkar", "Tagore", "Nehru", "Hindu", "Mughal", "Maratha");

    private static final Pattern COMMENT = Pattern.compile("<!--[\\s\\S]*?-->");
    private static final Pattern REF_EMPTY = Pattern.compile("<ref[^>]*/>");
    private static final Pattern REF = Pattern.compile("<ref[\\s\\S]*?</ref>");
    private static final Pattern TAG = Pattern.compile("<[^>]+>");
    private static final Pattern TEMPLATE = Pattern.compile("\\{\\{[^{}]*\\}\\}");
    private static final Pattern LINK = Pattern.compile("\\[\\[(?:[^\\]|]*\\|)?([^\\]]*)\\]\\]");
    private static final Pattern EXT_LINK_TEXT = Pattern.compile("\\[https?://\\S+\\s+([^\\]]+)\\]");
    private static final Pattern EXT_LINK = Pattern.compile("\\[https?://\\S+\\]");
    private static final Pattern QUOTES = Pattern.compile("'{2,}");
    private static final Pattern HEADING = Pattern.compile("^==\\s*([^=].*?)\\s*==\\s*$");
    private static final Pattern BCE = Pattern.compile("^(?:\\[\\[)?इ\\.स\\.पू\\.");
    private static final Pattern YEAR_LINE = Pattern.compile("^(?:इ\\.स\\.\\s*)?([०-९0-9]{1,4})\\s*[-–—]\\s*(.+)$");

    public static String pageTitle(String monthDay) {
        String[] p = monthDay.split("-");
        int m = Integer.parseInt(p[0]);
        StringBuilder day = new StringBuilder();
        for (char c : String.valueOf(Integer.parseInt(p[1])).toCharArray()) day.append(DEVANAGARI_DIGITS.charAt(c - '0'));
        return MONTHS_MR.get(m - 1) + " " + day;
    }

    private static int toInt(String s) {
        StringBuilder b = new StringBuilder();
        for (char c : s.toCharArray()) {
            int i = DEVANAGARI_DIGITS.indexOf(c);
            b.append(i >= 0 ? (char) ('0' + i) : c);
        }
        return Integer.parseInt(b.toString());
    }

    /** Wikitext to plain text: links resolved, templates, refs and markup removed. */
    public static String plain(String wikitext) {
        String t = COMMENT.matcher(wikitext).replaceAll("");
        t = REF_EMPTY.matcher(t).replaceAll("");
        t = REF.matcher(t).replaceAll("");
        t = TAG.matcher(t).replaceAll("");
        for (int i = 0; i < 3; i++) t = TEMPLATE.matcher(t).replaceAll("");
        t = LINK.matcher(t).replaceAll(m -> Matcher.quoteReplacement(m.group(1)));
        t = EXT_LINK_TEXT.matcher(t).replaceAll(m -> Matcher.quoteReplacement(m.group(1)));
        t = EXT_LINK.matcher(t).replaceAll("");
        t = QUOTES.matcher(t).replaceAll("");
        return t.replaceAll(WS, " ").strip();
    }

    private static int relevance(String text, List<String> words) {
        int n = 0;
        for (String w : words) if (text.contains(w)) n++;
        return n;
    }

    /** One Marathi Wikipedia day page ("डिसेंबर ८") to candidates. */
    public static Parsed parseMarathiDayPage(String wikitext, String title, Long revid) {
        List<Candidate> items = new ArrayList<>();
        int skipped = 0;
        String kind = null;
        String url = title == null ? null
            : "https://mr.wikipedia.org/wiki/" + URLEncoder.encode(title.replace(' ', '_'), StandardCharsets.UTF_8).replace("+", "%20");
        for (String line : wikitext.split("\n", -1)) {
            Matcher h = HEADING.matcher(line);
            if (h.matches()) {
                kind = null;
                for (var e : SECTION_KIND) {
                    if (e.getKey().matcher(h.group(1)).find()) {
                        kind = e.getValue();
                        break;
                    }
                }
                continue;
            }
            if (kind == null || !line.startsWith("*")) continue;
            String raw = line.replaceFirst("^\\*+\\s*", "");
            if (BCE.matcher(raw).find()) {
                skipped++;
                continue;
            }
            String text = plain(raw);
            Integer year = null;
            String body = text;
            if (!kind.equals("festival")) {
                Matcher m = YEAR_LINE.matcher(text);
                if (!m.matches()) {
                    skipped++;
                    continue;
                }
                int y = toInt(m.group(1));
                year = y == 0 ? null : y;
                body = m.group(2).strip();
            }
            if (body.codePointCount(0, body.length()) < 8) {
                skipped++;
                continue;
            }
            items.add(new Candidate("wikimedia-mr", kind, year, body, null, relevance(body, RELEVANT_MR),
                "मराठी विकिपीडिया", url, "CC BY-SA 4.0"));
        }
        return new Parsed(items, skipped);
    }

    private static final Map<String, String> EN_KIND = new java.util.LinkedHashMap<>();
    static {
        EN_KIND.put("events", "event");
        EN_KIND.put("births", "birth");
        EN_KIND.put("deaths", "death");
        EN_KIND.put("holidays", "festival");
    }
    private static final int EN_MAX_LEN = 220;
    private static final int EN_MAX_PER_KIND = 8;
    private static final Pattern DEVANAGARI = Pattern.compile("[\\u0900-\\u097F]");

    /** The English "On this day" feed JSON to candidates. */
    public static Parsed parseEnglishFeed(JsonNode feed, String monthDay) {
        List<Candidate> items = new ArrayList<>();
        int skipped = 0;
        String[] p = monthDay.split("-");
        String url = "https://en.wikipedia.org/wiki/" + MONTHS_EN.get(Integer.parseInt(p[0]) - 1) + "_" + Integer.parseInt(p[1]);
        for (var section : EN_KIND.entrySet()) {
            String kind = section.getValue();
            boolean needsYear = !kind.equals("festival");
            List<Candidate> rows = new ArrayList<>();
            for (JsonNode r : feed.path(section.getKey())) {
                String text = r.path("text").asText("").replaceAll(WS, " ").strip();
                JsonNode y = r.get("year");
                boolean yearOk = y != null && y.isIntegralNumber() && y.asInt() >= 1;
                if (text.length() < 8 || text.length() > EN_MAX_LEN || DEVANAGARI.matcher(text).find()
                    || (needsYear && !yearOk)) {
                    skipped++;
                    continue;
                }
                int rel = 0;
                for (String w : RELEVANT_EN) if (Pattern.compile("\\b" + w + "\\b").matcher(text).find()) rel++;
                rows.add(new Candidate("wikimedia-en", kind, needsYear ? y.asInt() : null, null, text, rel,
                    "English Wikipedia", url, "CC BY-SA 4.0"));
            }
            rows.sort(Comparator.comparingInt(Candidate::relevance).reversed()
                .thenComparing(Comparator.comparingInt((Candidate c) -> c.year() == null ? 0 : c.year()).reversed()));
            skipped += Math.max(0, rows.size() - EN_MAX_PER_KIND);
            items.addAll(rows.subList(0, Math.min(EN_MAX_PER_KIND, rows.size())));
        }
        return new Parsed(items, skipped);
    }
}
