
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Android Emulator -> Windows host machine
  static const String baseUrl = 'http://10.0.2.2:8000';

  Future<Map<String, dynamic>> checkHealth() async {
    final response = await http
        .get(Uri.parse('$baseUrl/health'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Backend health check failed: ${response.statusCode}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<dynamic>> getTasks() async {
    final response = await http
        .get(Uri.parse('$baseUrl/tasks'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Unable to retrieve tasks: ${response.statusCode}',
      );
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  Future<Map<String, dynamic>> createTask(
    Map<String, dynamic> task,
  ) async {
    // Do not send SQLite-specific sync_status to the backend.
    final payload = Map<String, dynamic>.from(task)
      ..remove('sync_status');

    final response = await http
        .post(
          Uri.parse('$baseUrl/tasks'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      throw Exception(
        'Task creation failed: ${response.statusCode} '
        '${response.body}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTask(
      String taskId,
      Map<String, dynamic> updates,
      ) async {
    final payload = Map<String, dynamic>.from(updates)
      ..remove('sync_status');

    final response = await http
        .put(
      Uri.parse('$baseUrl/tasks/$taskId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Task update failed: ${response.statusCode} ${response.body}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> deleteTask(String taskId) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/tasks/$taskId'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 &&
        response.statusCode != 404) {
      throw Exception(
        'Task deletion failed: ${response.statusCode} ${response.body}',
      );
    }
  }
}
