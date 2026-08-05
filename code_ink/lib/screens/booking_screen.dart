import 'package:flutter/material.dart';
import '../widgets/theme_mode_button.dart';

import '../models/booking_model.dart';
import '../services/booking_service.dart';
import '../services/auth_service.dart';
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
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _saving = false;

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
    final userId = AuthService.currentUser?.id;
    if (userId == null || _selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione a data e o horário.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await BookingService.create(
        BookingModel(
          date: _databaseDate(_selectedDate!),
          time: _databaseTime(_selectedTime!),
          style: _style.text.trim(),
          note: _note.text.trim(),
          userId: userId,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agendamento enviado com sucesso.')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: today,
      lastDate: DateTime(today.year + 2, 12, 31),
      helpText: 'Selecione a data do atendimento',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (selected != null) {
      setState(() {
        _selectedDate = selected;
        _date.text =
            '${selected.day.toString().padLeft(2, '0')}/'
            '${selected.month.toString().padLeft(2, '0')}/${selected.year}';
      });
    }
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Selecione o horário',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (selected != null) {
      setState(() {
        _selectedTime = selected;
        _time.text =
            '${selected.hour.toString().padLeft(2, '0')}:'
            '${selected.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  String _databaseDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _databaseTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Agendamento'),
      actions: const [ThemeModeButton()],
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _date,
              readOnly: true,
              onTap: _saving ? null : _pickDate,
              decoration: const InputDecoration(
                labelText: 'Data',
                hintText: 'Selecione no calendário',
                suffixIcon: Icon(Icons.calendar_month),
              ),
              validator: (v) => Validators.required(v, 'Data'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _time,
              readOnly: true,
              onTap: _saving ? null : _pickTime,
              decoration: const InputDecoration(
                labelText: 'Hora',
                hintText: 'Selecione o horário',
                suffixIcon: Icon(Icons.access_time),
              ),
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
              decoration: const InputDecoration(labelText: 'Observação'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar agendamento'),
            ),
          ],
        ),
      ),
    ),
  );
}
