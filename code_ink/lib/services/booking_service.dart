import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/booking_model.dart';
import '../models/dashboard_summary.dart';
import '../models/user_model.dart';

class BookingService {
  static Uri _periodUri(String path, DateTime start, DateTime end, {int? tattooerId}) {
    final tattooer = tattooerId == null ? '' : '&tattooerId=$tattooerId';
    return Uri.parse(
      '${ApiConfig.bookings}$path?start=${_date(start)}&end=${_date(end)}$tattooer',
    );
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  static Future<List<BookingModel>> getAll() async {
    final res = await http.get(Uri.parse(ApiConfig.bookings));
    if (res.statusCode >= 400) return [];
    return (jsonDecode(res.body) as List)
        .map((e) => BookingModel.fromJson(e))
        .toList();
  }

  static Future<BookingModel> create(BookingModel booking) async {
    final res = await http.post(
      Uri.parse(ApiConfig.bookings),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(booking.toJson()),
    );
    if (res.statusCode >= 400) {
      var message = 'Não foi possível salvar o agendamento';
      try {
        final body = jsonDecode(res.body);
        message = body['message'] ?? message;
      } catch (_) {
        // Mantém a mensagem padrão quando a API não retorna JSON.
      }
      throw Exception(message);
    }
    return BookingModel.fromJson(jsonDecode(res.body));
  }

  static Future<bool> remove(int id) async =>
      (await http.delete(Uri.parse('${ApiConfig.bookings}/$id'))).statusCode <
      400;

  static Future<List<BookingModel>> getPeriod(
    DateTime start,
    DateTime end, {
    int? tattooerId,
  }) async {
    final res = await http.get(_periodUri('', start, end, tattooerId: tattooerId));
    if (res.statusCode >= 400) throw Exception('Erro ao carregar agendamentos');
    return (jsonDecode(res.body) as List)
        .map((e) => BookingModel.fromJson(e))
        .toList();
  }

  static Future<DashboardSummary> getDashboard(DateTime start, DateTime end) async {
    final res = await http.get(_periodUri('/dashboard', start, end));
    if (res.statusCode >= 400) throw Exception('Erro ao carregar indicadores');
    return DashboardSummary.fromJson(jsonDecode(res.body));
  }

  static Future<void> updateFinancials(
    int id, {
    required String status,
    required double value,
    required double cost,
    int? tattooerId,
  }) async {
    final res = await http.patch(
      Uri.parse('${ApiConfig.bookings}/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': status,
        'value': value,
        'cost': cost,
        'tattooerId': tattooerId,
      }),
    );
    if (res.statusCode >= 400) throw Exception('Erro ao atualizar agendamento');
  }

  static Future<List<UserModel>> getTattooers() async {
    final res = await http.get(Uri.parse('${ApiConfig.bookings}/tattooers'));
    if (res.statusCode >= 400) throw Exception('Erro ao carregar tatuadores');
    return (jsonDecode(res.body) as List)
        .map((e) => UserModel.fromJson(e))
        .toList();
  }
}
