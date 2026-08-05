import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  static UserModel? currentUser;

  static Future<UserModel?> login(String email, String password) async {
    final res = await http.post(
      Uri.parse(ApiConfig.login),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode >= 400) return null;
    currentUser = UserModel.fromJson(jsonDecode(res.body)['user']);
    return currentUser;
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
    currentUser = UserModel.fromJson(jsonDecode(res.body)['user']);
    return currentUser;
  }

  static void logout() => currentUser = null;

  static Future<UserModel> createStaff({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
    String biography = '',
    String mainStyle = '',
    String instagram = '',
    int permissionLevel = 1,
  }) async {
    final adminId = currentUser?.id;
    if (adminId == null || currentUser?.role != 'ADMIN') {
      throw Exception('Sessão de administrador inválida');
    }
    final res = await http.post(
      Uri.parse(ApiConfig.staff),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'adminId': adminId,
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'phone': phone.trim(),
        'role': role,
        'biography': biography.trim(),
        'mainStyle': mainStyle.trim(),
        'instagram': instagram.trim(),
        'permissionLevel': permissionLevel,
      }),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Não foi possível cadastrar');
    }
    return UserModel.fromJson(body['user']);
  }
}
