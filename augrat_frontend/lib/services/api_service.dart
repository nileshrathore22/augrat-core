import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:8080/api/v1';
  static const String authUrl = 'http://localhost:8080/api/auth';
  static const Duration _timeout = Duration(seconds: 15);

  // ── Authentication ───────────────────────────────────────────────────────

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
  }

  Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await getToken();
    if (token != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
    }
    return {'Content-Type': 'application/json'};
  }

  Future<bool> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$authUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"username": username, "password": password}),
    ).timeout(_timeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await saveToken(data['token']);
      return true;
    }
    return false;
  }

  Future<bool> register(String username, String password) async {
    final response = await http.post(
      Uri.parse('$authUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"username": username, "password": password, "role": "admin"}),
    ).timeout(_timeout);

    return response.statusCode == 200;
  }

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
          headers: await _headers(),
          body: body,
        )
        .timeout(_timeout);

    if (response.statusCode == 202) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['jobId'] as String;
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Unauthorized! Please log in.');
    }
    throw Exception('Submit failed [${response.statusCode}]: ${response.body}');
  }

  Future<Map<String, dynamic>> checkJobStatus(String jobId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/generate/status/$jobId'), headers: await _headers())
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Status check failed [${response.statusCode}]');
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final response = await http
        .get(Uri.parse('$baseUrl/generate/history'), headers: await _headers())
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('History failed [${response.statusCode}]');
  }

  Future<bool> deleteJob(String jobId) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/generate/$jobId'), headers: await _headers())
        .timeout(_timeout);
    return response.statusCode == 200;
  }

  // ── Catalog ───────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getBugCatalog() async {
    final response = await http
        .get(Uri.parse('$baseUrl/catalog'), headers: await _headers())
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
        .get(Uri.parse('$baseUrl/catalog/$encoded'), headers: await _headers())
        .timeout(_timeout);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Bug detail failed [${response.statusCode}]');
  }
}
