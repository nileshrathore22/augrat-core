package com.augrat.service;

import com.augrat.model.GenerationJob;
import com.augrat.model.JsonBugBlockModels;
import com.augrat.model.User;
import com.augrat.repository.GenerationJobRepository;
import com.augrat.repository.UserRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.messaging.simp.SimpMessagingTemplate;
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
    private final UserRepository userRepository;
    private final SimpMessagingTemplate messagingTemplate;

    @Autowired
    public AsyncGenerationService(
            JavaGeneratorService generatorService,
            GenerationJobRepository jobRepository,
            UserRepository userRepository,
            SimpMessagingTemplate messagingTemplate) {
        this.generatorService = generatorService;
        this.jobRepository = jobRepository;
        this.userRepository = userRepository;
        this.messagingTemplate = messagingTemplate;
    }

    /**
     * Submits a new code generation job. Persists to DB as PENDING immediately,
     * then triggers async processing. Returns the jobId immediately (non-blocking).
     */
    public String submitGenerationJob(String packageName, String className,
                                       List<JsonBugBlockModels> bugs, String username) {
        String jobId = UUID.randomUUID().toString();

        String bugNames = "";
        if (bugs != null) {
            bugNames = bugs.stream()
                    .map(b -> b.getNameOfBug() != null ? b.getNameOfBug() : "Unknown")
                    .collect(Collectors.joining(", "));
        }

        // Proper Spring DI — no WebApplicationContextUtils hack
        User user = null;
        if (username != null && !username.isBlank()) {
            user = userRepository.findByUsername(username).orElse(null);
        }

        GenerationJob job = new GenerationJob(jobId, packageName, className, bugNames, user);
        jobRepository.save(job);
        broadcast(jobId, job);

        processJobAsync(jobId, packageName, className, bugs);
        return jobId;
    }

    @Async
    protected void processJobAsync(String jobId, String packageName, String className,
                                    List<JsonBugBlockModels> bugs) {
        long startMs = System.currentTimeMillis();
        try {
            GenerationJob job = jobRepository.findById(jobId).orElseThrow();
            job.setStatus("PROCESSING");
            jobRepository.save(job);
            broadcast(jobId, job);

            Thread.sleep(2500); // Realistic processing delay

            String generatedCode = generatorService.generateJavaCode(packageName, className, bugs);

            job = jobRepository.findById(jobId).orElseThrow();
            job.setStatus("COMPLETED");
            job.setGeneratedCode(generatedCode);
            job.setCompletedAt(LocalDateTime.now());
            job.setDurationMs(System.currentTimeMillis() - startMs);
            jobRepository.save(job);
            broadcast(jobId, job);

        } catch (Exception e) {
            jobRepository.findById(jobId).ifPresent(job -> {
                job.setStatus("FAILED");
                job.setErrorMessage(e.getMessage() != null ? e.getMessage() : "Unknown error");
                job.setCompletedAt(LocalDateTime.now());
                job.setDurationMs(System.currentTimeMillis() - startMs);
                jobRepository.save(job);
                broadcast(jobId, job);
            });
        }
    }

    private void broadcast(String jobId, GenerationJob job) {
        try {
            messagingTemplate.convertAndSend("/topic/jobs/" + jobId, job);
        } catch (Exception ignored) {
            // WebSocket broadcast is best-effort
        }
    }

    public Optional<GenerationJob> getJob(String jobId) {
        return jobRepository.findById(jobId);
    }

    public Map<String, String> getAllJobStatuses() {
        return jobRepository.findAllByOrderByCreatedAtDesc()
                .stream()
                .collect(Collectors.toMap(GenerationJob::getId, GenerationJob::getStatus));
    }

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
