package com.augrat.service;

import com.augrat.model.JsonBugBlockModels;
import com.augrat.model.GenerationJob;
import com.augrat.repository.GenerationJobRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class AsyncGenerationService {

    private final JavaGeneratorService generatorService;
    private final GenerationJobRepository jobRepository;

    @Autowired
    public AsyncGenerationService(JavaGeneratorService generatorService, GenerationJobRepository jobRepository) {
        this.generatorService = generatorService;
        this.jobRepository = jobRepository;
    }

    /**
     * Submits a new code generation job.  Persists it to DB immediately as PENDING,
     * then triggers async processing. Returns the jobId immediately.
     */
    public String submitGenerationJob(String packageName, String className, List<JsonBugBlockModels> bugs) {
        String jobId = UUID.randomUUID().toString();

        String bugNames = "";
        if (bugs != null) {
            bugNames = bugs.stream()
                    .map(b -> b.getNameOfBug() != null ? b.getNameOfBug() : "Unknown")
                    .collect(Collectors.joining(", "));
        }

        GenerationJob job = new GenerationJob(jobId, packageName, className, bugNames);
        jobRepository.save(job);

        processJobAsync(jobId, packageName, className, bugs);
        return jobId;
    }

    @Async
    protected void processJobAsync(String jobId, String packageName, String className, List<JsonBugBlockModels> bugs) {
        long startMs = System.currentTimeMillis();
        try {
            // Mark as PROCESSING in DB
            GenerationJob job = jobRepository.findById(jobId).orElseThrow();
            job.setStatus("PROCESSING");
            jobRepository.save(job);

            // Simulating real compilation/system design processing delay
            Thread.sleep(2500);

            String generatedCode = generatorService.generateJavaCode(packageName, className, bugs);

            job = jobRepository.findById(jobId).orElseThrow();
            job.setStatus("COMPLETED");
            job.setGeneratedCode(generatedCode);
            job.setCompletedAt(LocalDateTime.now());
            job.setDurationMs(System.currentTimeMillis() - startMs);
            jobRepository.save(job);

        } catch (Exception e) {
            jobRepository.findById(jobId).ifPresent(job -> {
                job.setStatus("FAILED");
                job.setErrorMessage(e.getMessage() != null ? e.getMessage() : "Unknown error");
                job.setCompletedAt(LocalDateTime.now());
                job.setDurationMs(System.currentTimeMillis() - startMs);
                jobRepository.save(job);
            });
        }
    }

    public Optional<GenerationJob> getJob(String jobId) {
        return jobRepository.findById(jobId);
    }

    /** Returns all jobs as {jobId -> status} map for backward compatibility */
    public Map<String, String> getAllJobStatuses() {
        return jobRepository.findAllByOrderByCreatedAtDesc()
                .stream()
                .collect(Collectors.toMap(GenerationJob::getJobId, GenerationJob::getStatus));
    }

    /** Returns full job objects ordered by creation time (newest first) */
    public List<GenerationJob> getAllJobs() {
        return jobRepository.findAllByOrderByCreatedAtDesc();
    }

    public boolean deleteJob(String jobId) {
        if (jobRepository.existsById(jobId)) {
            jobRepository.deleteById(jobId);
            return true;
        }
        return false;
    }
}
