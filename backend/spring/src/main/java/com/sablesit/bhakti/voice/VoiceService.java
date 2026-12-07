package com.sablesit.bhakti.voice;

import com.sablesit.bhakti.Bundles;
import com.sablesit.bhakti.Forecasts;
import com.sablesit.bhakti.Weeks;
import java.io.IOException;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

/**
 * Optional server-rendered audio. A bundle gets {@code voice.audioUrl} only when voice is enabled and
 * the audio for exactly this text already exists; otherwise clients use the on-device voice.
 */
@Service
public class VoiceService {
    private final boolean enabled;
    private final String publicBase;
    private final Map<String, String> names;
    private final VoiceStore store;
    private final Tts tts;
    private final Bundles bundles;

    public VoiceService(@Value("${bhakti.voice.enabled:false}") boolean enabled,
                        @Value("${bhakti.voice.dir:./data/audio}") String dir,
                        @Value("${bhakti.public-base-url:}") String publicBase,
                        @Value("${bhakti.voice.name.mr:}") String nameMr,
                        @Value("${bhakti.voice.name.en:}") String nameEn,
                        java.util.Optional<Tts> tts,
                        @Lazy Bundles bundles) {
        this.enabled = enabled;
        this.publicBase = publicBase.replaceAll("/+$", "");
        this.names = Map.of("mr", nameMr, "en", nameEn);
        this.store = new VoiceStore(Path.of(dir));
        this.tts = tts.orElse(null);
        this.bundles = bundles;
    }

    public boolean enabled() {
        return enabled;
    }

    public VoiceStore store() {
        return store;
    }

    private String key(String script, String lang) {
        return VoiceScript.key(script, lang, names.get(lang));
    }

    /** Adds {@code voice: {audioUrl}} to the bundle when this exact audio exists. */
    public void attach(Map<String, Object> bundle) {
        if (!enabled) return;
        Optional<String> script = VoiceScript.of(bundle);
        if (script.isEmpty()) return;
        String key = key(script.get(), (String) bundle.get("lang"));
        if (!store.exists(key)) return;
        if (publicBase.isEmpty() && org.springframework.web.context.request.RequestContextHolder.getRequestAttributes() == null) return;
        String base = publicBase.isEmpty() ? ServletUriComponentsBuilder.fromCurrentContextPath().build().toUriString() : publicBase;
        bundle.put("voice", Map.of("audioUrl", base + "/v1/audio/" + key + ".mp3"));
    }

    public record RenderResult(int rendered, int existing, int noForecast, List<String> failed, boolean capped) {}

    /** Renders missing audio for approved days. At most {@code maxNew} files per run (cost guard). */
    public RenderResult render(String from, int days, List<String> locations, int maxNew) {
        if (tts == null) throw new IllegalStateException("no text-to-speech configured (bhakti.voice.google-api-key)");
        int rendered = 0;
        int existing = 0;
        int none = 0;
        boolean capped = false;
        List<String> failed = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (int i = 0; i < days; i++) {
            String date = Weeks.addDays(from, i);
            for (String lang : List.of("mr", "en")) {
                for (String rashi : Forecasts.RASHIS) {
                    for (String location : locations) {
                        Map<String, Object> b = new LinkedHashMap<>(bundles.bundle(date, lang, rashi, location));
                        Optional<String> script = VoiceScript.of(b);
                        if (script.isEmpty()) {
                            none++;
                            continue;
                        }
                        String key = key(script.get(), lang);
                        if (!seen.add(key)) continue;
                        if (store.exists(key)) {
                            existing++;
                            continue;
                        }
                        if (rendered >= maxNew) {
                            capped = true;
                            continue;
                        }
                        try {
                            store.save(key, tts.synthesize(script.get(), lang, names.get(lang)));
                            rendered++;
                        } catch (IOException e) {
                            failed.add(date + " " + lang + " " + rashi + ": " + e.getMessage());
                        }
                    }
                }
            }
        }
        return new RenderResult(rendered, existing, none, failed, capped);
    }
}
