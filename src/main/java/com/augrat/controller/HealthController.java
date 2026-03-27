package com.augrat.controller;

import com.augrat.repository.GenerationJobRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.lang.management.ManagementFactory;
import java.lang.management.MemoryMXBean;
import java.lang.management.ThreadMXBean;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;

@RestController
@RequestMapping("/api/v1/health")
@CrossOrigin(origins = "*")
public class HealthController {

    private static final long START_TIME_MS = System.currentTimeMillis();

    private final GenerationJobRepository jobRepository;

    @Autowired
    public HealthController(GenerationJobRepository jobRepository) {
        this.jobRepository = jobRepository;
    }

    /**
     * GET /api/v1/health
     * Returns a full system diagnostics snapshot: memory, threads, uptime, active jobs.
     */
    @GetMapping
    public ResponseEntity<Map<String, Object>> getHealth() {
        MemoryMXBean memBean = ManagementFactory.getMemoryMXBean();
        ThreadMXBean threadBean = ManagementFactory.getThreadMXBean();

        long heapUsed = memBean.getHeapMemoryUsage().getUsed();
        long heapMax  = memBean.getHeapMemoryUsage().getMax();
        long heapCommitted = memBean.getHeapMemoryUsage().getCommitted();
        long nonHeapUsed = memBean.getNonHeapMemoryUsage().getUsed();

        long uptimeMs = System.currentTimeMillis() - START_TIME_MS;
        Duration uptime = Duration.ofMillis(uptimeMs);

        long processingJobs = jobRepository.countByStatus("PROCESSING");
        long pendingJobs    = jobRepository.countByStatus("PENDING");
        long totalJobs      = jobRepository.count();

        Map<String, Object> health = new LinkedHashMap<>();

        // Status
        health.put("status", "UP");
        health.put("applicationName", "AUGRAT API");
        health.put("apiVersion", "1.0.0");

        // Uptime
        Map<String, Object> uptimeMap = new LinkedHashMap<>();
        uptimeMap.put("totalMillis", uptimeMs);
        uptimeMap.put("hours", uptime.toHours());
        uptimeMap.put("minutes", uptime.toMinutesPart());
        uptimeMap.put("seconds", uptime.toSecondsPart());
        uptimeMap.put("formatted", String.format("%02dh %02dm %02ds",
                uptime.toHours(), uptime.toMinutesPart(), uptime.toSecondsPart()));
        health.put("uptime", uptimeMap);

        // Memory (in MB)
        Map<String, Object> memMap = new LinkedHashMap<>();
        memMap.put("heapUsedMB",      Math.round(heapUsed / (1024.0 * 1024.0) * 10) / 10.0);
        memMap.put("heapMaxMB",       Math.round(heapMax  / (1024.0 * 1024.0) * 10) / 10.0);
        memMap.put("heapCommittedMB", Math.round(heapCommitted / (1024.0 * 1024.0) * 10) / 10.0);
        memMap.put("nonHeapUsedMB",   Math.round(nonHeapUsed / (1024.0 * 1024.0) * 10) / 10.0);
        memMap.put("heapUtilizationPercent",
                heapMax > 0 ? Math.round((heapUsed * 100.0 / heapMax) * 10) / 10.0 : 0.0);
        health.put("memory", memMap);

        // Threads
        Map<String, Object> threadMap = new LinkedHashMap<>();
        threadMap.put("liveCount", threadBean.getThreadCount());
        threadMap.put("peakCount", threadBean.getPeakThreadCount());
        threadMap.put("daemonCount", threadBean.getDaemonThreadCount());
        threadMap.put("totalStarted", threadBean.getTotalStartedThreadCount());
        health.put("threads", threadMap);

        // Job queue
        Map<String, Object> jobMap = new LinkedHashMap<>();
        jobMap.put("activeProcessing", processingJobs);
        jobMap.put("pendingInQueue", pendingJobs);
        jobMap.put("totalLifetime", totalJobs);
        health.put("jobQueue", jobMap);

        // Runtime
        Map<String, Object> rtMap = new LinkedHashMap<>();
        rtMap.put("availableProcessors", Runtime.getRuntime().availableProcessors());
        rtMap.put("javaVersion", System.getProperty("java.version"));
        rtMap.put("jvmName", System.getProperty("java.vm.name"));
        health.put("runtime", rtMap);

        return ResponseEntity.ok(health);
    }
}
