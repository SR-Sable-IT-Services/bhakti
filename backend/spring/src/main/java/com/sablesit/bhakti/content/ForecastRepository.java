package com.sablesit.bhakti.content;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ForecastRepository extends JpaRepository<ForecastEntry, Long> {
    Optional<ForecastEntry> findByPeriodAndPeriodKeyAndRashi(String period, String periodKey, String rashi);

    List<ForecastEntry> findByPeriodAndPeriodKey(String period, String periodKey);

    List<ForecastEntry> findByStatusOrderByPeriodKeyAscRashiAsc(String status);
    long countByStatus(String status);

    List<ForecastEntry> findTop300ByOrderByUpdatedAtDesc();

    List<ForecastEntry> findByPeriodAndPeriodKeyInAndStatus(String period, java.util.Collection<String> keys, String status);
}
