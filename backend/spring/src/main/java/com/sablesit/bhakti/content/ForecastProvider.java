package com.sablesit.bhakti.content;

import com.fasterxml.jackson.databind.JsonNode;

/** Produces the {mr, en} forecast text for one (period, key, rashi). May call out over the network. */
public interface ForecastProvider {
    /** Stored on the entry as its source, e.g. "template" or "anthropic:claude-opus-5-5". */
    String name();

    JsonNode generate(String period, String key, String rashi) throws ProviderException;

    /** The provider could not produce content (network, refusal, truncation, bad JSON). */
    class ProviderException extends Exception {
        public ProviderException(String message) {
            super(message);
        }

        public ProviderException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
