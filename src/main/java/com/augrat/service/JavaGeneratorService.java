package com.augrat.service;

import com.augrat.model.JsonBugBlockModels;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.stream.Collectors;

@Service
public class JavaGeneratorService {

    public String generateJavaCode(String packageName, String className, List<JsonBugBlockModels> bugs) {
        StringBuilder importsBuilder = new StringBuilder();
        StringBuilder methodsBuilder = new StringBuilder();
        StringBuilder constructorBuilder = new StringBuilder();

        // 1. Load Templates
        String importTemplate = loadTemplate("templates/import.augrat");
        String bodyTemplate = loadTemplate("templates/body.augrat");

        importsBuilder.append(importTemplate).append("\n");

        if (className == null || className.trim().isEmpty()) {
            className = "Augrat"; // Default
        }

        // 2. Process Bugs
        if (bugs != null) {
            for (JsonBugBlockModels bug : bugs) {
                // Add imports
                if (bug.getHeaders() != null) {
                    for (String header : bug.getHeaders()) {
                        importsBuilder.append("import ").append(header).append(";\n");
                    }
                }

                // Add method body
                if (bug.getBugBlock() != null) {
                    for (String line : bug.getBugBlock()) {
                        methodsBuilder.append("    ").append(line).append("\n");
                    }
                    methodsBuilder.append("\n");
                }

                // Add method call in constructor
                if (bug.getMethodName() != null) {
                    constructorBuilder.append("        ").append(bug.getMethodName()).append("\n");
                }
            }
        }

        // 3. Assemble File
        String finalCodeString = "package " + packageName + ";\n\n" +
                importsBuilder.toString() + "\n" +
                bodyTemplate;

        finalCodeString = finalCodeString.replace("public class Augrat {", "public class " + className + " {");

        // We replace the index tokens. Look at how replace works.
        finalCodeString = finalCodeString.replace("//<<!@AUGRAT Constructor Index@!>>", 
                "//<<!@AUGRAT Constructor Index@!>>\n" + constructorBuilder.toString());

        finalCodeString = finalCodeString.replace("//<<!@AUGRAT Method Index@!>>", 
                "//<<!@AUGRAT Method Index@!>>\n" + methodsBuilder.toString());

        return finalCodeString;
    }

    private String loadTemplate(String path) {
        try (BufferedReader reader = new BufferedReader(
                new InputStreamReader(new ClassPathResource(path).getInputStream(), StandardCharsets.UTF_8))) {
            return reader.lines().collect(Collectors.joining("\n"));
        } catch (Exception e) {
            throw new RuntimeException("Failed to load template: " + path, e);
        }
    }
}
