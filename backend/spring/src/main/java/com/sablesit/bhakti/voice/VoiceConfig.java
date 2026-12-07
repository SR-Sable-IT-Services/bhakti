package com.sablesit.bhakti.voice;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

@Configuration
public class VoiceConfig {
    /** Cloud TTS is wired only when an API key is set; serving existing files needs none. */
    @Bean
    @ConditionalOnExpression("!'${bhakti.voice.google-api-key:}'.isEmpty()")
    Tts googleTts(@Value("${bhakti.voice.google-api-key}") String key,
                  @Value("${bhakti.voice.google-base-url:https://texttospeech.googleapis.com}") String base) {
        RestClient http = RestClient.builder().requestFactory(new JdkClientHttpRequestFactory()).baseUrl(base).build();
        return new GoogleTts(http, key);
    }
}
