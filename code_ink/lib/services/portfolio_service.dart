import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/tattoo_model.dart';

class PortfolioService {
  static Future<List<TattooModel>> getAll() async {
    final res = await http.get(Uri.parse(ApiConfig.portfolio));
    if (res.statusCode >= 400) return [];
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
    if (res.statusCode >= 400) return null;
    return TattooModel.fromJson(jsonDecode(res.body));
  }
}
