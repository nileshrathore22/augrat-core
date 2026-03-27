package com.augrat.controller;

import com.augrat.model.GenerationJob;
import com.augrat.repository.GenerationJobRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

@RestController
@RequestMapping("/api/v1/metrics")
@CrossOrigin(origins = "*")
public class MetricsController {

    private final GenerationJobRepository jobRepository;

    @Autowired
    public MetricsController(GenerationJobRepository jobRepository) {
        this.jobRepository = jobRepository;
    }

    /**
     * GET /api/v1/metrics/summary
     * Returns overall system metrics snapshot.
     */
    @GetMapping("/summary")
    public ResponseEntity<Map<String, Object>> getSummary() {
        long total = jobRepository.count();
        long completed = jobRepository.countByStatus("COMPLETED");
        long failed = jobRepository.countByStatus("FAILED");
        long pending = jobRepository.countByStatus("PENDING");
        long processing = jobRepository.countByStatus("PROCESSING");

        double successRate = total == 0 ? 0.0 : (completed * 100.0 / total);
        Double avgDurationMs = jobRepository.findAverageCompletionDurationMs();

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("totalJobs", total);
        summary.put("completedJobs", completed);
        summary.put("failedJobs", failed);
        summary.put("pendingJobs", pending);
        summary.put("processingJobs", processing);
        summary.put("successRatePercent", Math.round(successRate * 10.0) / 10.0);
        summary.put("avgCompletionMs", avgDurationMs != null ? Math.round(avgDurationMs) : 0);
        summary.put("snapshotTime", LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME));

        return ResponseEntity.ok(summary);
    }

    /**
     * GET /api/v1/metrics/timeline
     * Returns job counts bucketed by hour for the last 24 hours.
     */
    @GetMapping("/timeline")
    public ResponseEntity<List<Map<String, Object>>> getTimeline() {
        LocalDateTime now = LocalDateTime.now();
        List<Map<String, Object>> timeline = new ArrayList<>();

        for (int h = 23; h >= 0; h--) {
            LocalDateTime from = now.minusHours(h + 1);
            LocalDateTime to = now.minusHours(h);
            List<GenerationJob> jobs = jobRepository.findByCreatedAtBetween(from, to);

            long completedCount = jobs.stream().filter(j -> "COMPLETED".equals(j.getStatus())).count();
            long failedCount = jobs.stream().filter(j -> "FAILED".equals(j.getStatus())).count();

            Map<String, Object> bucket = new LinkedHashMap<>();
            bucket.put("hour", from.format(DateTimeFormatter.ofPattern("HH:mm")));
            bucket.put("total", jobs.size());
            bucket.put("completed", completedCount);
            bucket.put("failed", failedCount);
            timeline.add(bucket);
        }

        return ResponseEntity.ok(timeline);
    }

    /**
     * GET /api/v1/metrics/top-bugs
     * Returns bug types ranked by usage frequency.
     */
    @GetMapping("/top-bugs")
    public ResponseEntity<List<Map<String, Object>>> getTopBugs() {
        List<Object[]> rawStats = jobRepository.findBugUsageStats();
        List<Map<String, Object>> result = new ArrayList<>();

        int rank = 1;
        for (Object[] row : rawStats) {
            String bugNames = (String) row[0];
            Long count = (Long) row[1];
            Map<String, Object> entry = new LinkedHashMap<>();
            entry.put("rank", rank++);
            entry.put("bugName", bugNames);
            entry.put("usageCount", count);
            result.add(entry);
        }
        return ResponseEntity.ok(result);
    }

    /**
     * GET /api/v1/metrics/recent
     * Returns the 20 most recent jobs with full metadata.
     */
    @GetMapping("/recent")
    public ResponseEntity<List<Map<String, Object>>> getRecentJobs() {
        List<GenerationJob> jobs = jobRepository.findAllByOrderByCreatedAtDesc();
        List<Map<String, Object>> result = new ArrayList<>();

        for (GenerationJob job : jobs.subList(0, Math.min(jobs.size(), 20))) {
            Map<String, Object> map = new LinkedHashMap<>();
            map.put("jobId", job.getJobId());
            map.put("status", job.getStatus());
            map.put("packageName", job.getPackageName());
            map.put("className", job.getClassName());
            map.put("bugNames", job.getBugNames());
            map.put("durationMs", job.getDurationMs());
            map.put("createdAt", job.getCreatedAt() != null
                    ? job.getCreatedAt().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) : null);
            map.put("completedAt", job.getCompletedAt() != null
                    ? job.getCompletedAt().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) : null);
            result.add(map);
        }
        return ResponseEntity.ok(result);
    }
}
