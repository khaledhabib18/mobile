import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_base_url') ?? '';
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final baseUrl = await getBaseUrl();

    if (baseUrl.isEmpty) {
      throw Exception(
        'API base URL not configured. Please set it in Settings.',
      );
    }

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/data'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching data: $e');
    }
  }

  Future<void> deleteEntry() async {
    final baseUrl = await getBaseUrl();

    if (baseUrl.isEmpty) {
      throw Exception(
        'API base URL not configured. Please set it in Settings.',
      );
    }

    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/data'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete entry: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error deleting entry: $e');
    }
  }
}
