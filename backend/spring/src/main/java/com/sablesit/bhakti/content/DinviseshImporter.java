package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

/** Pulls candidates from Marathi and English Wikipedia into the review queue (PENDING only). */
@Service
public class DinviseshImporter {
    private final DinviseshService items;
    private final WikipediaClient client;

    @Autowired
    public DinviseshImporter(DinviseshService items, ObjectMapper mapper,
            @Value("${bhakti.wikimedia.contact:}") String contact,
            @Value("${bhakti.wikimedia.mr-base:https://mr.wikipedia.org}") String mrBase,
            @Value("${bhakti.wikimedia.en-base:https://en.wikipedia.org}") String enBase,
            @Value("${bhakti.wikimedia.retries:5}") int retries) {
        this(items, new WikipediaClient(mapper, contact, mrBase, enBase, retries, Thread::sleep));
    }

    DinviseshImporter(DinviseshService items, WikipediaClient client) {
        this.items = items;
        this.client = client;
    }

    /** Imports one MM-DD from one source ("mr" or "en"). Network not done inside a transaction. */
    public Map<String, Object> importDay(String monthDay, String source) throws IOException {
        if (!monthDay.matches("(0[1-9]|1[0-2])-(0[1-9]|[12]\\d|3[01])")) {
            throw new IllegalArgumentException("monthDay must be MM-DD");
        }
        WikipediaParsers.Parsed parsed;
        boolean found = true;
        if (source.equals("mr")) {
            WikipediaClient.Page page = client.fetchMarathiDay(monthDay);
            if (page.wikitext() == null) {
                parsed = new WikipediaParsers.Parsed(java.util.List.of(), 0);
                found = false;
            } else {
                parsed = WikipediaParsers.parseMarathiDayPage(page.wikitext(), page.title(), page.revid());
            }
        } else if (source.equals("en")) {
            parsed = WikipediaParsers.parseEnglishFeed(client.fetchEnglishFeed(monthDay), monthDay);
        } else {
            throw new IllegalArgumentException("source must be mr or en");
        }
        int added = 0;
        for (WikipediaParsers.Candidate c : parsed.items()) {
            if (items.addPending(monthDay, c.kind(), c.year(), c.mr(), c.en(), c.origin(), c.sourceName(),
                c.sourceUrl(), c.license())) added++;
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("monthDay", monthDay);
        out.put("source", source);
        out.put("found", found);
        out.put("candidates", parsed.items().size());
        out.put("added", added);
        out.put("skipped", parsed.skipped());
        return out;
    }
}
