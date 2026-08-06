import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/tattoo_model.dart';
import 'auth_service.dart';

class PortfolioService {
  static Future<List<TattooModel>> getAll() async {
    final res = await http.get(Uri.parse(ApiConfig.portfolio));
    if (res.statusCode >= 400) throw Exception('Erro ao carregar portfólio');
    return (jsonDecode(res.body) as List)
        .map((e) => TattooModel.fromJson(e))
        .toList();
  }

  static Future<List<TattooModel>> getByTattooer(int tattooerId) async {
    final uri = Uri.parse('${ApiConfig.portfolio}?tattooerId=$tattooerId');
    final res = await http.get(uri);
    if (res.statusCode >= 400) throw Exception('Erro ao carregar portfólio');
    return (jsonDecode(res.body) as List)
        .map((e) => TattooModel.fromJson(e))
        .toList();
  }

  static Future<TattooModel?> create(TattooModel tattoo) async {
    final res = await http.post(
      Uri.parse(ApiConfig.portfolio),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(tattoo.toJson()),
    );
    if (res.statusCode >= 400) {
      var message = 'Erro ao salvar imagem';
      try {
        message = jsonDecode(res.body)['message'] ?? message;
      } catch (_) {
        // Mantém a mensagem padrão.
      }
      throw Exception(message);
    }
    return TattooModel.fromJson(jsonDecode(res.body));
  }

  static Future<void> assignTattooer(int portfolioId, int tattooerId) async {
    final res = await http.patch(
      Uri.parse('${ApiConfig.portfolio}/$portfolioId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'tattooerId': tattooerId,
        'adminId': AuthService.currentUser?.id,
      }),
    );
    if (res.statusCode >= 400) throw Exception('Erro ao atribuir tatuador');
  }

  static Future<void> remove(int portfolioId) async {
    final uri = Uri.parse(
      '${ApiConfig.portfolio}/$portfolioId',
    ).replace(queryParameters: {'adminId': '${AuthService.currentUser?.id}'});
    final res = await http.delete(uri);
    if (res.statusCode >= 400) throw Exception('Erro ao remover arte');
  }
}
