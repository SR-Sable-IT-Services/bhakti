package com.sablesit.bhakti.content;

import com.sablesit.bhakti.Forecasts;
import com.sablesit.bhakti.Weeks;
import com.sablesit.bhakti.voice.VoiceService;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** What a reviewer needs at a glance: queues, upcoming coverage gaps, provider and job health. */
@Service
public class StatusService {
    private final ForecastRepository forecasts;
    private final DinviseshRepository items;
    private final ForecastProvider provider;
    private final VoiceService voice;
    private final JobStatus jobs;

    public StatusService(ForecastRepository forecasts, DinviseshRepository items, ForecastProvider provider,
                         VoiceService voice, JobStatus jobs) {
        this.forecasts = forecasts;
        this.items = items;
        this.provider = provider;
        this.voice = voice;
        this.jobs = jobs;
    }

    @Transactional(readOnly = true)
    public Map<String, Object> status(int days) {
        LocalDate today = LocalDate.now(ZoneId.of("Asia/Kolkata"));
        List<String> dates = new ArrayList<>();
        for (int i = 0; i < days; i++) dates.add(today.plusDays(i).toString());
        Set<String> weeks = dates.stream().map(Weeks::weekStartOf).collect(Collectors.toCollection(java.util.LinkedHashSet::new));

        Map<String, Integer> approvedByDay = new LinkedHashMap<>();
        dates.forEach(d -> approvedByDay.put(d, 0));
        for (ForecastEntry e : forecasts.findByPeriodAndPeriodKeyInAndStatus(ForecastEntry.DAY, dates, ForecastEntry.APPROVED)) {
            approvedByDay.merge(e.periodKey, 1, Integer::sum);
        }
        Map<String, Integer> approvedByWeek = new LinkedHashMap<>();
        weeks.forEach(w -> approvedByWeek.put(w, 0));
        for (ForecastEntry e : forecasts.findByPeriodAndPeriodKeyInAndStatus(ForecastEntry.WEEK, weeks, ForecastEntry.APPROVED)) {
            approvedByWeek.merge(e.periodKey, 1, Integer::sum);
        }
        int total = Forecasts.RASHIS.size();
        List<Map<String, Object>> coverage = new ArrayList<>();
        approvedByDay.forEach((d, n) -> coverage.add(Map.of("period", "day", "key", d, "approved", n, "of", total)));
        approvedByWeek.forEach((w, n) -> coverage.add(Map.of("period", "week", "key", w, "approved", n, "of", total)));

        Map<String, Object> out = new LinkedHashMap<>();
        Map<String, Object> f = new LinkedHashMap<>();
        f.put("draft", forecasts.countByStatus(ForecastEntry.DRAFT));
        f.put("approved", forecasts.countByStatus(ForecastEntry.APPROVED));
        f.put("rejected", forecasts.countByStatus(ForecastEntry.REJECTED));
        out.put("forecasts", f);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("pending", items.countByStatus(DinviseshItem.PENDING));
        d.put("approved", items.countByStatus(DinviseshItem.APPROVED));
        d.put("rejected", items.countByStatus(DinviseshItem.REJECTED));
        out.put("dinvishesh", d);
        out.put("coverage", coverage);
        out.put("coverageComplete", coverage.stream().allMatch(c -> c.get("approved").equals(total)));
        out.put("provider", provider.name());
        out.put("voiceEnabled", voice.enabled());
        out.put("jobs", jobs.snapshot());
        return out;
    }
}
