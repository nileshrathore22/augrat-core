import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://localhost:8080/api/v1';
  static const Duration _timeout = Duration(seconds: 10);

  // ── Code Generation ────────────────────────────────────────────────────

  Future<String> submitGenerationJob({
    required String packageName,
    required String className,
    required List<Map<String, dynamic>> bugs,
  }) async {
    final body = jsonEncode({
      "packageName": packageName,
      "className": className,
      "bugs": bugs,
    });

    final response = await http
        .post(
          Uri.parse('$baseUrl/generate/async'),
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(_timeout);

    if (response.statusCode == 202) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['jobId'] as String;
    }
    throw Exception('Submit failed [${response.statusCode}]: ${response.body}');
  }

  Future<Map<String, dynamic>> checkJobStatus(String jobId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/generate/status/$jobId'))
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Status check failed [${response.statusCode}]');
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final response = await http
        .get(Uri.parse('$baseUrl/generate/history'))
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('History failed [${response.statusCode}]');
  }

  Future<bool> deleteJob(String jobId) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/generate/$jobId'))
        .timeout(_timeout);
    return response.statusCode == 200;
  }

  // ── Metrics ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getMetricsSummary() async {
    final response = await http
        .get(Uri.parse('$baseUrl/metrics/summary'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Metrics summary failed [${response.statusCode}]');
  }

  Future<List<Map<String, dynamic>>> getMetricsTimeline() async {
    final response = await http
        .get(Uri.parse('$baseUrl/metrics/timeline'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Metrics timeline failed [${response.statusCode}]');
  }

  Future<List<Map<String, dynamic>>> getTopBugs() async {
    final response = await http
        .get(Uri.parse('$baseUrl/metrics/top-bugs'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Top bugs failed [${response.statusCode}]');
  }

  Future<List<Map<String, dynamic>>> getRecentJobs() async {
    final response = await http
        .get(Uri.parse('$baseUrl/metrics/recent'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Recent jobs failed [${response.statusCode}]');
  }

  // ── Bug Catalog ───────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getBugCatalog() async {
    final response = await http
        .get(Uri.parse('$baseUrl/catalog'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Catalog failed [${response.statusCode}]');
  }

  Future<Map<String, dynamic>> getBugDetail(String bugId) async {
    final encoded = Uri.encodeComponent(bugId);
    final response = await http
        .get(Uri.parse('$baseUrl/catalog/$encoded'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Bug detail failed [${response.statusCode}]');
  }

  // ── Health ────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getHealth() async {
    final response = await http
        .get(Uri.parse('$baseUrl/health'))
        .timeout(_timeout);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Health check failed [${response.statusCode}]');
  }
}
