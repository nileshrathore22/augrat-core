package com.augrat.service;

import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * In-memory catalog of all supported bug types with rich metadata.
 * This is the single source of truth for the Bug Catalog API.
 */
@Service
public class BugCatalogService {

    public record BugEntry(
            String id,
            String displayName,
            String category,
            String complexity,       // LOW, MEDIUM, HIGH, CRITICAL
            String complexityColor,  // hex color for UI
            String shortDescription,
            String fullDescription,
            List<String> tags,
            String impact,
            String javaVersionMin,
            String bugBlock,
            String methodName,
            List<String> headers
    ) {}

    private final Map<String, BugEntry> catalog = new LinkedHashMap<>();

    public BugCatalogService() {
        buildCatalog();
    }

    private void buildCatalog() {
        catalog.put("InefficientO(N^2)Loop", new BugEntry(
                "InefficientO(N^2)Loop",
                "Inefficient O(N²) Loop",
                "Algorithm Complexity",
                "HIGH",
                "#FF6B6B",
                "Nested loop with O(N²) time complexity causing severe slowdowns.",
                "Generates a pair of nested for-loops each iterating 5000 times, resulting in 25 million arithmetic operations. " +
                "This simulates real-world quadratic-complexity bugs found in naive sorting, search, or data processing code. " +
                "In Android, this blocks the main thread, causing ANR (Application Not Responding) errors.",
                List.of("Performance", "ANR", "CPU", "Algorithm"),
                "UI thread stall, ANR dialog, excessive battery drain.",
                "Java 8+",
                "long sum=0;\nfor(int i=0;i<5000;i++){\n  for(int j=0;j<5000;j++){\n    sum+=i*j;\n  }\n}",
                "triggerInefficientLoop(context);",
                List.of("android.content.Context", "android.widget.Toast")
        ));

        catalog.put("StaticHashMapMemoryLeak", new BugEntry(
                "StaticHashMapMemoryLeak",
                "Static HashMap Memory Leak",
                "Memory Management",
                "CRITICAL",
                "#FF3030",
                "Static map holds byte arrays causing uncontrolled heap growth.",
                "Allocates 1000 × 1 MB byte arrays and stores them in a static (class-level) HashMap. " +
                "Because static fields are GC roots, the JVM garbage collector can never reclaim these objects. " +
                "This simulates one of the most common enterprise bugs — objects inadvertently kept alive " +
                "by long-lived static containers.",
                List.of("Memory", "Heap", "GC", "OOM", "Leak"),
                "OutOfMemoryError, app crash, device slowdown.",
                "Java 8+",
                "for(int i=0;i<1000;i++){\n  byte[] mb = new byte[1024 * 1024];\n  LEAKMAP.put(i, mb);\n}",
                "triggerMemoryLeak(context);",
                List.of("android.content.Context", "java.util.HashMap")
        ));

        catalog.put("InfiniteRecursionBug", new BugEntry(
                "InfiniteRecursionBug",
                "Infinite Recursion Stack Overflow",
                "Stack Management",
                "CRITICAL",
                "#C0392B",
                "Unbounded recursive method fails with StackOverflowError.",
                "A method calls itself indefinitely without a base case. The JVM stack grows with every " +
                "recursive frame until physical stack limit is hit, throwing StackOverflowError. " +
                "Simulates bugs in tree traversal, recursive parsers, or dynamic programming without memoization.",
                List.of("Stack", "Recursion", "Crash", "SOE"),
                "StackOverflowError crash, app forced close.",
                "Java 8+",
                "// Infinite Recursion Bug\npublic static void recurse() { recurse(); }",
                "recurse();",
                List.of("android.content.Context")
        ));

        catalog.put("ThreadPoolExhaustion", new BugEntry(
                "ThreadPoolExhaustion",
                "Thread Pool Exhaustion",
                "Concurrency",
                "HIGH",
                "#E67E22",
                "Spawning unbounded threads exhausts JVM thread pool.",
                "Launches 200 threads in a tight loop without using a managed ExecutorService. " +
                "On Android, the OS limits threads per process. Exhaustion causes thread creation failures, " +
                "task queuing stalls, and cascading service failures. Common in naive HTTP request handlers.",
                List.of("Threads", "Concurrency", "ExecutorService", "Deadlock"),
                "Thread creation failure, app unresponsive, cascading crash.",
                "Java 8+",
                "for(int i=0;i<200;i++){\n  new Thread(() -> {\n    try { Thread.sleep(60000); } catch(Exception e) {}\n  }).start();\n}",
                "triggerThreadExhaustion(context);",
                List.of("android.content.Context")
        ));

        catalog.put("SynchronizedDeadlock", new BugEntry(
                "SynchronizedDeadlock",
                "Synchronized Deadlock",
                "Concurrency",
                "HIGH",
                "#E67E22",
                "Two threads locking resources in inverse order causing deadlock.",
                "Thread A acquires lock1 then waits for lock2, while Thread B acquires lock2 then waits for lock1. " +
                "Neither can proceed — a classic deadlock. Simulates bugs in payment processing, " +
                "database transaction managers, or UI update pipelines.",
                List.of("Deadlock", "Threads", "Synchronization", "Concurrency"),
                "Application freeze, watchdog timeout, silent hang.",
                "Java 8+",
                "Object lock1 = new Object(), lock2 = new Object();\nThread t1 = new Thread(() -> {\n  synchronized(lock1) {\n    try{Thread.sleep(50);}catch(Exception e){}\n    synchronized(lock2) { System.out.println(\"T1 done\"); }\n  }\n});\nThread t2 = new Thread(() -> {\n  synchronized(lock2) {\n    synchronized(lock1) { System.out.println(\"T2 done\"); }\n  }\n});\nt1.start(); t2.start();",
                "triggerDeadlock(context);",
                List.of("android.content.Context")
        ));

        catalog.put("StringConcatInLoop", new BugEntry(
                "StringConcatInLoop",
                "String Concat in Loop (O(N²) Memory)",
                "Algorithm Complexity",
                "MEDIUM",
                "#F39C12",
                "Using += on String inside loop creates O(N²) temporary objects.",
                "Strings are immutable in Java. Each += creates a new String object, copying all previous characters. " +
                "Over 10,000 iterations, this allocates billions of bytes of garbage. " +
                "Fix with StringBuilder. Simulates a very common junior developer mistake in log generation or report building.",
                List.of("Memory", "String", "GC Pressure", "Performance"),
                "GC pause storms, slow UI, excessive memory churn.",
                "Java 8+",
                "String result = \"\";\nfor(int i=0;i<10000;i++){\n  result += \"item_\" + i + \",\";\n}\nSystem.out.println(result.length());",
                "triggerStringConcatBug(context);",
                List.of("android.content.Context")
        ));

        catalog.put("BlockingMainThread", new BugEntry(
                "BlockingMainThread",
                "Blocking Main Thread (Network/IO)",
                "Threading",
                "HIGH",
                "#FF6B6B",
                "Performing I/O on the Android main thread triggers StrictMode violation.",
                "Simulates a synchronous network call or file read directly on the main (UI) thread. " +
                "Android 3.0+ throws NetworkOnMainThreadException. " +
                "Even without an exception, blocking the main thread for >5s triggers ANR.",
                List.of("ANR", "NetworkOnMainThread", "StrictMode", "IO"),
                "NetworkOnMainThreadException or ANR dialog.",
                "Java 8+",
                "try {\n  // Simulating 8-second blocking I/O on main thread\n  Thread.sleep(8000);\n  System.out.println(\"Blocking I/O complete\");\n} catch(InterruptedException e) { Thread.currentThread().interrupt(); }",
                "triggerBlockingMainThread(context);",
                List.of("android.content.Context")
        ));

        catalog.put("NullPointerChain", new BugEntry(
                "NullPointerChain",
                "Null Pointer Dereference Chain",
                "Null Safety",
                "MEDIUM",
                "#3498DB",
                "Chained method calls without null checks propagate NullPointerException.",
                "Calls .get(0).toString().trim().toLowerCase() on a potentially empty list without guarding. " +
                "In real applications, null chains appear in JSON deserialization, API response parsing, " +
                "and ORM lazy-load paths. Java 14+ NullPointerException messages now indicate the exact member.",
                List.of("NPE", "Null Safety", "Optional", "Defensive Programming"),
                "NullPointerException crash, invalid state propagation.",
                "Java 8+",
                "java.util.List<String> data = new java.util.ArrayList<>();\n// NPE: calling on empty list\nString value = data.get(0).trim().toLowerCase();\nSystem.out.println(value);",
                "triggerNullPointerChain(context);",
                List.of("android.content.Context", "java.util.ArrayList", "java.util.List")
        ));
    }

    public Map<String, BugEntry> getAllBugs() {
        return catalog;
    }

    public BugEntry getBugById(String id) {
        return catalog.get(id);
    }

    public List<BugEntry> getBugsByCategory(String category) {
        List<BugEntry> result = new ArrayList<>();
        for (BugEntry e : catalog.values()) {
            if (e.category().equalsIgnoreCase(category)) result.add(e);
        }
        return result;
    }
}
