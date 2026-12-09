package com.sablesit.bhakti;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import java.util.Optional;

/**
 * Static data, generated from the Node sources by scripts/export-data.mjs:
 * names, cities, curated Dinvishesh and forecast wording.
 */
public final class Data {
    private static final ObjectMapper MAPPER = new ObjectMapper();

    public record Location(String key, String mr, String en, double lat, double lon) {}

    public static final JsonNode NAMES = read("names.json");
    public static final JsonNode TEMPLATES = read("forecast-templates.json");
    public static final JsonNode DINVISHESH = read("dinvishesh-curated.json");
    public static final JsonNode MUHURAT = read("muhurat.json");
    public static final JsonNode DEVOTION = read("devotion.json");
    public static final List<Location> LOCATIONS = readLocations();

    private Data() {}

    private static JsonNode read(String file) {
        try (InputStream in = Data.class.getResourceAsStream("/data/" + file)) {
            if (in == null) throw new IllegalStateException("missing data file " + file);
            return MAPPER.readTree(in);
        } catch (IOException e) {
            throw new IllegalStateException("cannot read " + file, e);
        }
    }

    private static List<Location> readLocations() {
        try (InputStream in = Data.class.getResourceAsStream("/data/locations.json")) {
            return MAPPER.readValue(in, new TypeReference<List<Location>>() {});
        } catch (IOException e) {
            throw new IllegalStateException("cannot read locations.json", e);
        }
    }

    public static Optional<Location> findLocation(String key) {
        return LOCATIONS.stream().filter(l -> l.key().equals(key)).findFirst();
    }

    /** NAMES.<group>.<lang>[index]. */
    public static String name(String group, String lang, int index) {
        return NAMES.get(group).get(lang).get(index).asText();
    }

    /** NAMES.<group>.<lang> as a plain string (PURNIMA, AMAVASYA, ADHIK). */
    public static String name(String group, String lang) {
        return NAMES.get(group).get(lang).asText();
    }

}
