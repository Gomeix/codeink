import 'package:flutter/material.dart';

import '../models/booking_model.dart';
import '../services/booking_service.dart';
import '../utils/validators.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _style = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _date.dispose();
    _time.dispose();
    _style.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await BookingService.create(
      BookingModel(
        date: _date.text,
        time: _time.text,
        style: _style.text,
        note: _note.text,
        userId: 1,
      ),
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Agendamento')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _date,
              decoration: const InputDecoration(labelText: 'Data'),
              validator: (v) => Validators.required(v, 'Data'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _time,
              decoration: const InputDecoration(labelText: 'Hora'),
              validator: (v) => Validators.required(v, 'Hora'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _style,
              decoration: const InputDecoration(labelText: 'Estilo'),
              validator: (v) => Validators.required(v, 'Estilo'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Observacao'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Salvar agendamento'),
            ),
          ],
        ),
      ),
    ),
  );
}
