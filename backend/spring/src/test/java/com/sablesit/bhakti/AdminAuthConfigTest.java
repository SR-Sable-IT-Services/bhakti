package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.sablesit.bhakti.content.AdminAuth;
import org.junit.jupiter.api.Test;

class AdminAuthConfigTest {
    @Test
    void rejectsWeakOrMalformedReviewerEntries() {
        assertThrows(IllegalStateException.class, () -> new AdminAuth("", "Asha=short"));
        assertThrows(IllegalStateException.class, () -> new AdminAuth("", "no-equals-sign-token"));
        new AdminAuth("", "Asha=long-enough-token-1, Ravi=another-long-token-2");
    }
}
