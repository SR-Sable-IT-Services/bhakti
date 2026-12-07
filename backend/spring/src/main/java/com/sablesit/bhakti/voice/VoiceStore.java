package com.sablesit.bhakti.voice;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.regex.Pattern;

/** MP3 files on disk, one per content key. Put the directory on a persistent volume. */
public class VoiceStore {
    private static final Pattern KEY = Pattern.compile("[0-9a-f]{32}");
    private final Path dir;

    public VoiceStore(Path dir) {
        this.dir = dir;
    }

    public static boolean validKey(String key) {
        return key != null && KEY.matcher(key).matches();
    }

    public Path path(String key) {
        if (!validKey(key)) throw new IllegalArgumentException("bad audio key");
        return dir.resolve(key + ".mp3");
    }

    public boolean exists(String key) {
        return Files.isRegularFile(path(key));
    }

    /** Atomic: a half-written file is never served. */
    public void save(String key, byte[] mp3) throws IOException {
        Files.createDirectories(dir);
        Path tmp = Files.createTempFile(dir, "upload", ".part");
        try {
            Files.write(tmp, mp3);
            Files.move(tmp, path(key), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
        } finally {
            Files.deleteIfExists(tmp);
        }
    }
}
