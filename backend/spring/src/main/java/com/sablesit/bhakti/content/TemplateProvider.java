package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sablesit.bhakti.Forecasts;

/** Fixed template wording over the Panchang facts (port of providers/template.mjs). */
public class TemplateProvider implements ForecastProvider {
    private final ObjectMapper mapper;

    public TemplateProvider(ObjectMapper mapper) {
        this.mapper = mapper;
    }

    @Override
    public String name() {
        return "template";
    }

    @Override
    public JsonNode generate(String period, String key, String rashi) {
        ObjectNode content = mapper.createObjectNode();
        for (String lang : ContentValidator.LANGS) {
            var c = ForecastEntry.MONTH.equals(period) ? Forecasts.monthly(key, rashi, lang)
                : ForecastEntry.WEEK.equals(period) ? Forecasts.weekly(key, rashi, lang) : Forecasts.daily(key, rashi, lang);
            content.set(lang, mapper.valueToTree(c));
        }
        return content;
    }
}
