package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

/** Malformed public requests get a clean 4xx, never a 500 or a stack trace. */
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:badinput;MODE=PostgreSQL;DB_CLOSE_DELAY=-1")
@AutoConfigureMockMvc
class BadInputTest {
    @Autowired MockMvc mvc;

    private static final String OK = "&lang=mr&rashi=mesha&location=pune";

    private int status(String url) throws Exception {
        return mvc.perform(get(url)).andReturn().getResponse().getStatus();
    }

    @Test
    void badBundleRequestsAreRejectedWith400() throws Exception {
        for (String url : new String[] {
            "/v1/bundle",
            "/v1/bundle?date=garbage" + OK,
            "/v1/bundle?date=2026-13-45" + OK,
            "/v1/bundle?date=99999-01-01" + OK,
            "/v1/bundle?date=0000-01-01" + OK,
            "/v1/bundle?date=1949-12-31" + OK,
            "/v1/bundle?date=2101-01-01" + OK,
            "/v1/bundle?date=2026-12-08&lang=xx&rashi=mesha&location=pune",
            "/v1/bundle?date=2026-12-08&lang=mr&rashi=zzz&location=pune",
            "/v1/bundle?date=2026-12-08&lang=mr&rashi=mesha&location=nowhere",
            "/v1/bundle?date=2026-12-08&lang=mr&rashi=mesha&location=%00",
            "/v1/bundles?from=2026-12-08&days=100000" + OK,
            "/v1/bundles?from=2026-12-08&days=-5" + OK,
        }) {
            assertEquals(400, status(url), url);
        }
    }

    @Test
    void theSupportedYearsAreStillServed() throws Exception {
        assertEquals(200, status("/v1/bundle?date=1950-01-01" + OK));
        assertEquals(200, status("/v1/bundle?date=2100-12-31" + OK));
        assertEquals(200, status("/v1/calendar?month=2100-12&lang=mr&location=pune"));
    }

    @Test
    void badCalendarRequestsAreRejectedWith400() throws Exception {
        for (String month : new String[] {"2026-99", "abcd", "2026-1", "", "1949-12", "2101-01", "9999-12", "0000-01"}) {
            assertEquals(400, status("/v1/calendar?month=" + month + "&lang=mr&location=pune"), month);
        }
    }

    @Test
    void oddPathsNeverCauseAServerError() throws Exception {
        for (String url : new String[] {"/nope", "/voice/..%2f..%2fetc%2fpasswd", "/v1/voice/../../application.properties"}) {
            int s = status(url);
            assertTrue(s >= 400 && s < 500, url + " answered " + s);
        }
    }
}
