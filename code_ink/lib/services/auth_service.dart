import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  static UserModel? currentUser;

  static Future<UserModel?> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse(ApiConfig.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      if (res.statusCode >= 400) {
        var message = 'Credenciais inválidas';
        try {
          message = jsonDecode(res.body)['message'] ?? message;
        } catch (_) {
          // Mantém a mensagem segura quando a API não devolve JSON.
        }
        throw Exception(message);
      }
      currentUser = UserModel.fromJson(jsonDecode(res.body)['user']);
      return currentUser;
    } on http.ClientException {
      throw Exception(
        'Não foi possível conectar à API. Verifique se o servidor está ligado.',
      );
    } catch (error) {
      if (error is FormatException) {
        throw Exception('A API retornou uma resposta inválida.');
      }
      rethrow;
    }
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

  static Future<UserModel> updateProfile({
    required String name,
    required String email,
    required String phone,
    required String cpf,
    required String profileImage,
    String password = '',
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw Exception('Sessão inválida');
    final res = await http.put(
      Uri.parse(ApiConfig.profile(userId)),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'cpf': cpf.replaceAll(RegExp(r'\D'), ''),
        'profileImage': profileImage,
        if (password.isNotEmpty) 'password': password,
      }),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Não foi possível atualizar o perfil');
    }
    currentUser = UserModel.fromJson(body['user']);
    return currentUser!;
  }

  static Future<UserModel> createStaff({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
    String biography = '',
    String mainStyle = '',
    String instagram = '',
    String profileImage = '',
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
        'profileImage': profileImage,
        'permissionLevel': permissionLevel,
      }),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Não foi possível cadastrar');
    }
    return UserModel.fromJson(body['user']);
  }

  static Future<UserModel> updateTattooer({
    required int tattooerId,
    required String name,
    required String email,
    required String phone,
    required String profileImage,
    required String biography,
    required String mainStyle,
    required String instagram,
    String password = '',
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.staff}/$tattooerId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'adminId': currentUser?.id,
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'profileImage': profileImage,
        'biography': biography.trim(),
        'mainStyle': mainStyle.trim(),
        'instagram': instagram.trim(),
        if (password.isNotEmpty) 'password': password,
      }),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode >= 400) {
      throw Exception(
        body['message'] ?? 'Não foi possível atualizar o tatuador',
      );
    }
    return UserModel.fromJson(body['user']);
  }

  static Future<void> deleteTattooer(int tattooerId) async {
    final uri = Uri.parse(
      '${ApiConfig.staff}/$tattooerId',
    ).replace(queryParameters: {'adminId': '${currentUser?.id}'});
    final res = await http.delete(uri);
    if (res.statusCode >= 400) {
      final body = jsonDecode(res.body);
      throw Exception(body['message'] ?? 'Não foi possível remover o tatuador');
    }
  }
}
