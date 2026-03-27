CREATE TABLE users (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE generation_jobs (
    id VARCHAR(36) PRIMARY KEY,
    user_id BIGINT,
    package_name VARCHAR(512) NOT NULL,
    class_name VARCHAR(256) NOT NULL,
    status VARCHAR(20) NOT NULL,
    bug_names VARCHAR(1024),
    generated_code TEXT,
    error_message VARCHAR(2048),
    created_at TIMESTAMP,
    completed_at TIMESTAMP,
    duration_ms BIGINT,
    updated_at TIMESTAMP,
    CONSTRAINT fk_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);

-- Insert default admin user
-- Password is 'admin123' hashed using BCrypt
INSERT INTO users (username, password, role) VALUES ('admin', '$2a$10$rNWe0T4yG/XJk/5sL.t3L.X8VvRYP2x1V01Iq8bOYg.iJ1A1U2a66', 'ROLE_ADMIN');
