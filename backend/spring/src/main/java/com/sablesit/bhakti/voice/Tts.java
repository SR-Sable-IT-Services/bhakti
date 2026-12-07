package com.sablesit.bhakti.voice;

/** Turns text into MP3 audio. */
public interface Tts {
    byte[] synthesize(String text, String lang, String voiceName) throws java.io.IOException;
}
