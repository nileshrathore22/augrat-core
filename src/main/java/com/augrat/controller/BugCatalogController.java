package com.augrat.controller;

import com.augrat.service.BugCatalogService;
import com.augrat.service.BugCatalogService.BugEntry;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/v1/catalog")
@CrossOrigin(origins = "*")
public class BugCatalogController {

    private final BugCatalogService catalogService;

    @Autowired
    public BugCatalogController(BugCatalogService catalogService) {
        this.catalogService = catalogService;
    }

    /**
     * GET /api/v1/catalog
     * Returns a list of all available bug templates with rich metadata.
     */
    @GetMapping
    public ResponseEntity<List<Map<String, Object>>> getAllBugs() {
        List<Map<String, Object>> result = new ArrayList<>();
        for (BugEntry entry : catalogService.getAllBugs().values()) {
            result.add(bugToMap(entry, false));
        }
        return ResponseEntity.ok(result);
    }

    /**
     * GET /api/v1/catalog/{bugName}
     * Returns full detail for a specific bug type.
     */
    @GetMapping("/{bugName}")
    public ResponseEntity<?> getBugDetail(@PathVariable String bugName) {
        BugEntry entry = catalogService.getBugById(bugName);
        if (entry == null) {
            Map<String, String> err = new HashMap<>();
            err.put("error", "Bug type not found: " + bugName);
            return ResponseEntity.status(404).body(err);
        }
        return ResponseEntity.ok(bugToMap(entry, true));
    }

    /**
     * GET /api/v1/catalog/category/{category}
     * Returns all bugs filtered by category.
     */
    @GetMapping("/category/{category}")
    public ResponseEntity<List<Map<String, Object>>> getByCategory(@PathVariable String category) {
        List<Map<String, Object>> result = new ArrayList<>();
        for (BugEntry entry : catalogService.getBugsByCategory(category)) {
            result.add(bugToMap(entry, false));
        }
        return ResponseEntity.ok(result);
    }

    private Map<String, Object> bugToMap(BugEntry e, boolean includeCodeBlock) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("id", e.id());
        map.put("displayName", e.displayName());
        map.put("category", e.category());
        map.put("complexity", e.complexity());
        map.put("complexityColor", e.complexityColor());
        map.put("shortDescription", e.shortDescription());
        map.put("tags", e.tags());
        map.put("impact", e.impact());
        map.put("javaVersionMin", e.javaVersionMin());
        map.put("methodName", e.methodName());
        map.put("headers", e.headers());
        if (includeCodeBlock) {
            map.put("fullDescription", e.fullDescription());
            map.put("bugBlock", e.bugBlock());
        }
        return map;
    }
}
