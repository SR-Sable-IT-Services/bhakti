package com.sablesit.bhakti.content;

import java.time.Year;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

/** Port of backend/dinvishesh/validate.mjs: what an item must satisfy before it may be approved. */
public final class ItemValidator {
    private ItemValidator() {}

    static final List<String> KINDS = List.of("event", "birth", "death", "festival");
    private static final int MAX_LEN = 220;
    private static final Pattern DEVANAGARI = Pattern.compile("[\\u0900-\\u097F]");

    public static List<String> validate(DinviseshItem i) {
        List<String> errors = new ArrayList<>();
        if (!KINDS.contains(i.kind)) errors.add("kind must be one of " + String.join(", ", KINDS));
        if (i.year != null && (i.year < 1 || i.year > Year.now(ZoneOffset.UTC).getValue())) errors.add("year out of range");
        boolean any = false;
        for (String lang : List.of("mr", "en")) {
            String t = lang.equals("mr") ? i.textMr : i.textEn;
            if (t == null || t.isEmpty()) continue;
            any = true;
            if (t.length() > MAX_LEN) errors.add(lang + ": " + t.length() + " chars (max " + MAX_LEN + ")");
            boolean dev = DEVANAGARI.matcher(t).find();
            if (lang.equals("mr") && !dev) errors.add("mr: no Devanagari text");
            if (lang.equals("en") && dev) errors.add("en: contains Devanagari");
        }
        if (!any) errors.add("needs text in at least one language");
        if (i.sourceName == null || i.sourceName.isEmpty()) errors.add("source name is required (attribution)");
        return errors;
    }
}
