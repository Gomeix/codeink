import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/booking_model.dart';

class BookingService {
  static Future<List<BookingModel>> getAll() async {
    final res = await http.get(Uri.parse(ApiConfig.bookings));
    if (res.statusCode >= 400) return [];
    return (jsonDecode(res.body) as List)
        .map((e) => BookingModel.fromJson(e))
        .toList();
  }

  static Future<BookingModel?> create(BookingModel booking) async {
    final res = await http.post(
      Uri.parse(ApiConfig.bookings),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(booking.toJson()),
    );
    if (res.statusCode >= 400) return null;
    return BookingModel.fromJson(jsonDecode(res.body));
  }

  static Future<bool> remove(int id) async =>
      (await http.delete(Uri.parse('${ApiConfig.bookings}/$id'))).statusCode <
      400;
}
