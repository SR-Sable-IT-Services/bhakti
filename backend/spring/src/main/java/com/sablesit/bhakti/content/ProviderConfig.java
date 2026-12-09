package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Duration;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

/** Chooses the draft provider: bhakti.content.provider = template (default) | anthropic. */
@Configuration
public class ProviderConfig {
    @Bean
    FactsBuilder factsBuilder(ObjectMapper mapper) {
        return new FactsBuilder(mapper);
    }

    @Bean
    ForecastProvider forecastProvider(ObjectMapper mapper, FactsBuilder facts,
            @Value("${bhakti.content.provider:template}") String provider,
            @Value("${bhakti.anthropic.api-key:}") String apiKey,
            @Value("${bhakti.anthropic.model:claude-opus-5-5}") String model,
            @Value("${bhakti.anthropic.base-url:https://api.anthropic.com}") String baseUrl) {
        if (provider.equals("template")) return new TemplateProvider(mapper);
        if (!provider.equals("anthropic")) throw new IllegalStateException("unknown bhakti.content.provider: " + provider);
        if (apiKey.isBlank()) throw new IllegalStateException("bhakti.content.provider=anthropic needs bhakti.anthropic.api-key");
        var factory = new JdkClientHttpRequestFactory();
        factory.setReadTimeout(Duration.ofMinutes(3));
        RestClient http = RestClient.builder().requestFactory(factory).baseUrl(baseUrl)
            .defaultHeaders(h -> AnthropicProvider.headers(apiKey).forEach(h::set)).build();
        return new AnthropicProvider(http, mapper, facts, model);
    }
}
