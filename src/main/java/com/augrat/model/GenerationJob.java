package com.augrat.model;

import jakarta.persistence.*;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Entity
@Table(name = "generation_jobs")
@Data
@NoArgsConstructor
public class GenerationJob {

    @Id
    @Column(name = "id", length = 36, nullable = false, updatable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id")
    private User user;

    @Column(name = "package_name", length = 512, nullable = false)
    private String packageName;

    @Column(name = "class_name", length = 256, nullable = false)
    private String className;

    @Column(name = "status", nullable = false)
    private String status; // PENDING, PROCESSING, COMPLETED, FAILED

    @Column(name = "bug_names", length = 1024)
    private String bugNames;

    @Lob
    @Column(name = "generated_code", columnDefinition = "CLOB")
    private String generatedCode;

    @Column(name = "error_message", length = 2048)
    private String errorMessage;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "completed_at")
    private LocalDateTime completedAt;

    @Column(name = "duration_ms")
    private Long durationMs;
    
    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    @PrePersist
    public void prePersist() {
        if(this.createdAt == null) this.createdAt = LocalDateTime.now();
        this.updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    public void preUpdate() {
        this.updatedAt = LocalDateTime.now();
    }

    public GenerationJob(String id, String packageName, String className, String bugNames, User user) {
        this.id = id;
        this.packageName = packageName;
        this.className = className;
        this.bugNames = bugNames;
        this.user = user;
        this.status = "PENDING";
        this.createdAt = LocalDateTime.now();
    }
}
