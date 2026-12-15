import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.unauthorized = false});
  final String message;
  final bool unauthorized;
}

class Api {
  static String? token;

  static Future<void> loadToken() async {
    token = (await SharedPreferences.getInstance()).getString('token');
  }

  static Future<void> saveToken(String? value) async {
    token = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove('token');
    } else {
      await prefs.setString('token', value);
    }
  }

  static Future<Map<String, dynamic>> get(String action) => _call(action, null);

  static Future<Map<String, dynamic>> post(
    String action, [
    Map<String, dynamic> body = const {},
  ]) => _call(action, body);

  static Future<Map<String, dynamic>> _call(
    String action,
    Map<String, dynamic>? body,
  ) async {
    final url = Uri.parse('$apiUrl?action=$action');
    final headers = {
      'Content-Type': 'application/json',
      'X-Auth-Token': ?token,
    };
    late final http.Response res;
    late final Map<String, dynamic> json;
    try {
      res =
          await (body == null
                  ? http.get(url, headers: headers)
                  : http.post(url, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 10));
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Cannot reach the server. Check the IP address, Wi-Fi and XAMPP.',
      );
    }
    if (json['success'] != true) {
      throw ApiException(
        json['message'] as String,
        unauthorized: res.statusCode == 401,
      );
    }
    return (json['data'] as Map<String, dynamic>?) ?? {};
  }
}
