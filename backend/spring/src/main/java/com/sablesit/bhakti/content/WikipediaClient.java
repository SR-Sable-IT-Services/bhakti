package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/**
 * Polite Wikimedia client: identifies itself with a contact in the User-Agent and honours 429 /
 * Retry-After with bounded retries (anonymous clients are rate-limited).
 */
public class WikipediaClient {
    public interface Sleeper {
        void sleep(long millis) throws InterruptedException;
    }

    /** A page's wikitext and revision; wikitext is null when the page does not exist. */
    public record Page(String title, String wikitext, Long revid) {}

    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
    private final ObjectMapper mapper;
    private final String contact;
    private final String mrBase;
    private final String enBase;
    private final int retries;
    private final Sleeper sleeper;

    public WikipediaClient(ObjectMapper mapper, String contact, String mrBase, String enBase, int retries, Sleeper sleeper) {
        this.mapper = mapper;
        this.contact = contact;
        this.mrBase = mrBase;
        this.enBase = enBase;
        this.retries = retries;
        this.sleeper = sleeper;
    }

    public Page fetchMarathiDay(String monthDay) throws IOException {
        String title = WikipediaParsers.pageTitle(monthDay);
        String url = mrBase + "/w/api.php?action=query&prop=revisions&rvprop=content%7Cids&rvslots=main&titles="
            + URLEncoder.encode(title, StandardCharsets.UTF_8) + "&format=json&formatversion=2";
        JsonNode page = get(url).path("query").path("pages").path(0);
        if (page.isMissingNode() || page.path("missing").asBoolean(false)) return new Page(title, null, null);
        JsonNode rev = page.path("revisions").path(0);
        String text = rev.path("slots").path("main").path("content").asText(null);
        return new Page(title, text, rev.hasNonNull("revid") ? rev.get("revid").asLong() : null);
    }

    public JsonNode fetchEnglishFeed(String monthDay) throws IOException {
        String[] p = monthDay.split("-");
        return get(enBase + "/api/rest_v1/feed/onthisday/all/" + p[0] + "/" + p[1]);
    }

    private JsonNode get(String url) throws IOException {
        if (contact == null || contact.isBlank()) {
            throw new IllegalArgumentException("set bhakti.wikimedia.contact to a contact URL or email for the Wikimedia User-Agent");
        }
        HttpRequest req = HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(30))
            .header("User-Agent", "bhakti-content/0.1 (" + contact + ")").header("Accept", "application/json").GET().build();
        for (int attempt = 0; ; attempt++) {
            HttpResponse<byte[]> res;
            try {
                res = http.send(req, HttpResponse.BodyHandlers.ofByteArray());
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new IOException("interrupted", e);
            }
            if (res.statusCode() == 429 && attempt < retries) {
                long wait = res.headers().firstValue("retry-after").map(WikipediaClient::seconds).orElse(0L);
                if (wait <= 0) wait = 20L * (attempt + 1);
                try {
                    sleeper.sleep(wait * 1000);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    throw new IOException("interrupted", e);
                }
                continue;
            }
            if (res.statusCode() / 100 != 2) throw new IOException("Wikipedia returned HTTP " + res.statusCode() + " for " + url);
            return mapper.readTree(res.body());
        }
    }

    private static long seconds(String v) {
        try {
            return Long.parseLong(v.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
