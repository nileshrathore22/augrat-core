package com.augrat.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

public class AuthDtos {

    @Data
    @NoArgsConstructor
    public static class LoginRequest {
        @NotBlank
        private String username;

        @NotBlank
        private String password;
    }

    @Data
    @NoArgsConstructor
    public static class RegisterRequest {
        @NotBlank
        private String username;

        @NotBlank
        private String password;
        
        private String role;
    }

    @Data
    @AllArgsConstructor
    public static class JwtResponse {
        private String token;
        private Long id;
        private String username;
        private List<String> roles;
    }

    @Data
    @AllArgsConstructor
    public static class MessageResponse {
        private String message;
    }
}
