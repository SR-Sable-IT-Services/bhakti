package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:muhurat;MODE=PostgreSQL;DB_CLOSE_DELAY=-1")
@AutoConfigureMockMvc
class MuhuratTest {
    @Autowired MockMvc mvc;

    @Test
    void dayNumbersAgreeWithThePanchangNames() {
        for (int i = 0; i < 60; i++) {
            String date = LocalDate.of(2026, 12, 1).plusDays(i).toString();
            Panchang.DayNumbers n = Panchang.dayNumbers(date, "pune");
            Map<String, Object> p = Panchang.compute(date, "pune", "en");
            assertEquals(Data.name("NAKSHATRA", "en", n.nakshatra()), p.get("nakshatra"), date);
            assertEquals(LocalDate.parse(date).getDayOfWeek().getValue() % 7, n.weekday());
            assertEquals(n.tithi() <= 15 ? "shukla" : "krishna", p.get("paksha"), date);
            assertTrue(n.tithi() >= 1 && n.tithi() <= 30);
        }
    }

    @Test
    void ratingsFollowTheRulesAndExplainThemselves() {
        int good = 0, avoid = 0;
        for (int i = 0; i < 365; i++) {
            String date = LocalDate.of(2026, 1, 1).plusDays(i).toString();
            Map<String, Object> r = Muhurat.rateDay(date, "venture", "en", "pune");
            String rating = (String) r.get("rating");
            @SuppressWarnings("unchecked") List<String> reasons = (List<String>) r.get("reasons");
            assertFalse(reasons.isEmpty(), date);
            Panchang.DayNumbers n = Panchang.dayNumbers(date, "pune");
            if (n.weekday() == 2 || n.weekday() == 6) assertTrue(reasons.contains("Tuesday and Saturday are usually avoided"), date);
            if (n.tithi() == 30) assertTrue(reasons.contains("Amavasya is usually avoided"), date);
            if (rating.equals("good")) {
                good++;
                assertTrue(reasons.stream().noneMatch(s -> s.contains("avoided")), date);
            }
            if (rating.equals("avoid")) avoid++;
        }
        // Neither empty nor everything: the rules actually discriminate.
        assertTrue(good > 20 && good < 200, "good days " + good);
        assertTrue(avoid > 20 && avoid < 250, "avoid days " + avoid);
    }

    @Test
    @SuppressWarnings("unchecked")
    void bestTimeNeverOverlapsRahuYamagandaOrGulika() {
        int none = 0;
        for (int i = 0; i < 365; i++) {
            String date = LocalDate.of(2026, 1, 1).plusDays(i).toString();
            Map<String, Object> r = Muhurat.rateDay(date, "vehicle", "en", "mumbai");
            String best = (String) r.get("bestTime");
            if (best == null) {
                none++;
                continue;
            }
            int bs = Integer.parseInt(best.substring(0, 2)) * 60 + Integer.parseInt(best.substring(3, 5));
            int be = Integer.parseInt(best.substring(6, 8)) * 60 + Integer.parseInt(best.substring(9, 11));
            assertTrue(be > bs, date);
            for (String bad : (List<String>) r.get("avoidTimes")) {
                int s = Integer.parseInt(bad.substring(0, 2)) * 60 + Integer.parseInt(bad.substring(3, 5));
                int e = Integer.parseInt(bad.substring(6, 8)) * 60 + Integer.parseInt(bad.substring(9, 11));
                assertFalse(bs < e && s < be, date + " " + best + " vs " + bad);
            }
        }
        assertTrue(none < 10, "days with no clear window: " + none);
    }

    @Test
    void endpointServesBothLanguagesAndRejectsBadInput() throws Exception {
        mvc.perform(get("/v1/muhurat?date=2026-12-08&activity=home&days=5&lang=mr"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.days.length()").value(5))
            .andExpect(jsonPath("$.activityName").value("गृहप्रवेश / नवीन घर"))
            .andExpect(jsonPath("$.days[0].date").value("2026-12-08"))
            .andExpect(jsonPath("$.disclaimer").exists());
        mvc.perform(get("/v1/muhurat?date=2026-12-08&activity=venture&lang=en"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.days.length()").value(30));
        for (String bad : new String[] {
            "date=2026-12-08&activity=wedding", "date=2026-12-08", "activity=venture",
            "date=2026-12-08&activity=venture&days=0", "date=2026-12-08&activity=venture&days=61",
            "date=2026-12-08&activity=venture&days=x", "date=2026-12-08&activity=venture&lang=fr",
            "date=2026-12-08&activity=venture&location=nowhere", "date=2100-12-31&activity=venture&days=5"}) {
            mvc.perform(get("/v1/muhurat?" + bad)).andExpect(status().isBadRequest());
        }
    }
}
