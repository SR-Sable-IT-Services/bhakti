package com.sablesit.bhakti.content;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DinviseshRepository extends JpaRepository<DinviseshItem, String> {
    List<DinviseshItem> findByMonthDayAndStatus(String monthDay, String status);

    List<DinviseshItem> findByStatusOrderByMonthDayAscKindAsc(String status);
    long countByStatus(String status);

    List<DinviseshItem> findTop200ByReviewedAtIsNotNullOrderByReviewedAtDesc();
}
