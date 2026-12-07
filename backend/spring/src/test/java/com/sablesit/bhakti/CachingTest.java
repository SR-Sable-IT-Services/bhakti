package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = {
    "spring.datasource.url=jdbc:h2:mem:cache;MODE=PostgreSQL;DB_CLOSE_DELAY=-1",
    "bhakti.content.auto-approve-templates=true",
})
@AutoConfigureMockMvc
class CachingTest {
    static final String URL = "/v1/bundle?date=2026-12-08&rashi=karka&lang=en";
    @Autowired MockMvc mvc;

    @Test
    void publicResponsesCanBeRevalidated() throws Exception {
        var first = mvc.perform(get(URL)).andExpect(status().isOk()).andReturn().getResponse();
        String etag = first.getHeader("ETag");
        assertNotNull(etag);
        assertEquals("public, max-age=300", first.getHeader("Cache-Control"));

        var second = mvc.perform(get(URL).header("If-None-Match", etag)).andExpect(status().isNotModified()).andReturn().getResponse();
        assertEquals(0, second.getContentAsByteArray().length);
    }

    @Test
    void errorsAreNotCached() throws Exception {
        var res = mvc.perform(get("/v1/bundle?date=bad&rashi=karka")).andExpect(status().isBadRequest()).andReturn().getResponse();
        assertNull(res.getHeader("Cache-Control"));
    }

    @Test
    void reviewApiIsNeverCached() throws Exception {
        var res = mvc.perform(get("/admin/api/entries/pending")).andReturn().getResponse();
        assertNull(res.getHeader("ETag"));
        assertEquals("no-store", res.getHeader("Cache-Control"));
    }
}
