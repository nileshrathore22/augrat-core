package com.augrat.controller;

import com.augrat.model.GenerationJob;
import com.augrat.model.JsonBugBlockModels;
import com.augrat.service.AsyncGenerationService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.format.DateTimeFormatter;
import java.util.*;

@RestController
@RequestMapping("/api/v1/generate")
@CrossOrigin(origins = "*")
public class CodeGenerationController {

    private final AsyncGenerationService generationService;

    @Autowired
    public CodeGenerationController(AsyncGenerationService generationService) {
        this.generationService = generationService;
    }

    /**
     * POST /api/v1/generate/async
     * Submits a code generation job. Returns a jobId immediately (202 Accepted).
     */
    @PostMapping("/async")
    public ResponseEntity<Map<String, String>> generateAsync(@RequestBody GenerationRequest request) {
        
        String username = null;
        if (org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication() != null &&
            org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication().isAuthenticated() &&
            !(org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication() instanceof org.springframework.security.authentication.AnonymousAuthenticationToken)) {
            username = org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication().getName();
        }

        String jobId = generationService.submitGenerationJob(
                request.getPackageName(),
                request.getClassName(),
                request.getBugs(),
                username
        );

        Map<String, String> response = new LinkedHashMap<>();
        response.put("jobId", jobId);
        response.put("status", "PENDING");
        response.put("message", "Job submitted successfully. Poll /status/" + jobId + " to track progress.");
        return ResponseEntity.accepted().body(response);
    }

    /**
     * GET /api/v1/generate/status/{jobId}
     * Returns full job status + result or error.
     */
    @GetMapping("/status/{jobId}")
    public ResponseEntity<?> checkStatus(@PathVariable String jobId) {
        Optional<GenerationJob> jobOpt = generationService.getJob(jobId);

        if (jobOpt.isEmpty()) {
            Map<String, String> err = new HashMap<>();
            err.put("error", "Job not found: " + jobId);
            return ResponseEntity.status(404).body(err);
        }

        GenerationJob job = jobOpt.get();
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("jobId", job.getId());
        response.put("status", job.getStatus());
        response.put("packageName", job.getPackageName());
        response.put("className", job.getClassName());
        response.put("bugNames", job.getBugNames());
        response.put("durationMs", job.getDurationMs());
        response.put("createdAt", job.getCreatedAt() != null
                ? job.getCreatedAt().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) : null);
        response.put("completedAt", job.getCompletedAt() != null
                ? job.getCompletedAt().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) : null);

        if ("COMPLETED".equals(job.getStatus())) {
            response.put("code", job.getGeneratedCode());
        } else if ("FAILED".equals(job.getStatus())) {
            response.put("error", job.getErrorMessage());
        }

        return ResponseEntity.ok(response);
    }

    /**
     * GET /api/v1/generate/history
     * Returns all jobs (full objects) ordered newest-first.
     */
    @GetMapping("/history")
    public ResponseEntity<List<Map<String, Object>>> getHistory() {
        List<GenerationJob> jobs = generationService.getAllJobs();
        List<Map<String, Object>> result = new ArrayList<>();

        for (GenerationJob job : jobs) {
            Map<String, Object> map = new LinkedHashMap<>();
            map.put("jobId", job.getId());
            map.put("status", job.getStatus());
            map.put("packageName", job.getPackageName());
            map.put("className", job.getClassName());
            map.put("bugNames", job.getBugNames());
            map.put("durationMs", job.getDurationMs());
            map.put("createdAt", job.getCreatedAt() != null
                    ? job.getCreatedAt().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) : null);
            result.add(map);
        }
        return ResponseEntity.ok(result);
    }

    /**
     * DELETE /api/v1/generate/{jobId}
     * Deletes a job record from the database.
     */
    @DeleteMapping("/{jobId}")
    public ResponseEntity<Map<String, String>> deleteJob(@PathVariable String jobId) {
        boolean deleted = generationService.deleteJob(jobId);
        Map<String, String> resp = new HashMap<>();
        if (deleted) {
            resp.put("message", "Job " + jobId + " deleted successfully.");
            return ResponseEntity.ok(resp);
        } else {
            resp.put("error", "Job not found: " + jobId);
            return ResponseEntity.status(404).body(resp);
        }
    }

    // ── Request DTO ──────────────────────────────────────────────────────────
    public static class GenerationRequest {
        private String packageName;
        private String className;
        private List<JsonBugBlockModels> bugs;

        public String getPackageName()                    { return packageName; }
        public void   setPackageName(String packageName)  { this.packageName = packageName; }
        public String getClassName()                      { return className; }
        public void   setClassName(String className)      { this.className = className; }
        public List<JsonBugBlockModels> getBugs()         { return bugs; }
        public void   setBugs(List<JsonBugBlockModels> b) { this.bugs = b; }
    }
}
