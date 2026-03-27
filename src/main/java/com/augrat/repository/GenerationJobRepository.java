package com.augrat.repository;

import com.augrat.model.GenerationJob;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface GenerationJobRepository extends JpaRepository<GenerationJob, String> {

    List<GenerationJob> findByUser_Id(Long userId);

    List<GenerationJob> findAllByStatusOrderByCreatedAtDesc(String status);

    List<GenerationJob> findAllByOrderByCreatedAtDesc();

    long countByStatus(String status);

    List<GenerationJob> findByCreatedAtBetween(LocalDateTime from, LocalDateTime to);

    @Query("SELECT j.bugNames, COUNT(j) as cnt FROM GenerationJob j GROUP BY j.bugNames ORDER BY cnt DESC")
    List<Object[]> findBugUsageStats();

    @Query("SELECT AVG(j.durationMs) FROM GenerationJob j WHERE j.status = 'COMPLETED' AND j.durationMs IS NOT NULL")
    Double findAverageCompletionDurationMs();
}
