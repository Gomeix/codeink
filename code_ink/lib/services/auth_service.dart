import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  static Future<UserModel?> login(String email, String password) async {
    final res = await http.post(
      Uri.parse(ApiConfig.login),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode >= 400) return null;
    return UserModel.fromJson(jsonDecode(res.body)['user']);
  }

  static Future<UserModel?> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String cpf,
  }) async {
    // ignore: avoid_print
    print('POST ${ApiConfig.register}');
    final res = await http.post(
      Uri.parse(ApiConfig.register),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'phone': phone.trim(),
        'cpf': cpf.trim(),
      }),
    );
    // ignore: avoid_print
    print('Status: ${res.statusCode}');
    // ignore: avoid_print
    print('Body: ${res.body}');
    if (res.statusCode >= 400) {
      var message = 'Nao foi possivel cadastrar';
      try {
        final body = jsonDecode(res.body);
        message = body['message'] ?? message;
      } catch (_) {
        message = res.body.isNotEmpty ? res.body : message;
      }
      throw Exception(message);
    }
    return UserModel.fromJson(jsonDecode(res.body)['user']);
  }
}
