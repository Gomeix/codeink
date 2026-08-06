import 'dart:convert';

import 'package:flutter/material.dart';
import '../widgets/theme_mode_button.dart';

import '../models/booking_model.dart';
import '../models/tattoo_model.dart';
import '../models/user_model.dart';
import '../services/booking_service.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    this.embedded = false,
    this.initialTattoo,
    this.refreshToken = 0,
    this.onBookingChanged,
    super.key,
  });

  final bool embedded;
  final TattooModel? initialTattoo;
  final int refreshToken;
  final VoidCallback? onBookingChanged;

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
  late Future<List<UserModel>> _tattooers;
  int? _selectedTattooerId;
  List<UserModel> _loadedTattooers = [];
  bool _saving = false;

  ImageProvider? _profileImage(String source) {
    if (!source.startsWith('data:image') || !source.contains(',')) return null;
    try {
      return MemoryImage(base64Decode(source.split(',').last));
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _tattooers = _loadTattooers();
  }

  @override
  void didUpdateWidget(covariant BookingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTattoo != oldWidget.initialTattoo) {
      _applySuggestedTattoo();
    }
  }

  Future<List<UserModel>> _loadTattooers() async {
    final tattooers = await BookingService.getTattooers();
    _loadedTattooers = tattooers;
    _applySuggestedTattoo();
    return tattooers;
  }

  void _applySuggestedTattoo() {
    final tattoo = widget.initialTattoo;
    if (tattoo == null || _loadedTattooers.isEmpty) return;
    _style.text = tattoo.style;
    UserModel? match;
    for (final tattooer in _loadedTattooers) {
      if ((tattoo.tattooerId != null && tattooer.id == tattoo.tattooerId) ||
          (tattoo.tattooerName.isNotEmpty &&
              tattooer.name == tattoo.tattooerName)) {
        match = tattooer;
        break;
      }
    }
    if (match != null && mounted) {
      setState(() => _selectedTattooerId = match!.id);
    }
  }

  void _reloadTattooers() {
    setState(() {
      _selectedTattooerId = null;
      _tattooers = _loadTattooers();
    });
  }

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
    if (userId == null ||
        _selectedDate == null ||
        _selectedTime == null ||
        _selectedTattooerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione o tatuador, a data e o horário.'),
        ),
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
          tattooerId: _selectedTattooerId,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agendamento enviado com sucesso.')),
      );
      widget.onBookingChanged?.call();
      if (widget.embedded) {
        _formKey.currentState?.reset();
        _date.clear();
        _time.clear();
        _style.clear();
        _note.clear();
        setState(() {
          _selectedDate = null;
          _selectedTime = null;
          _selectedTattooerId = null;
        });
      } else {
        Navigator.pop(context, true);
      }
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
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            if (widget.initialTattoo != null) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.brush_outlined),
                  title: Text(widget.initialTattoo!.title),
                  subtitle: Text(
                    'Arte escolhida • ${widget.initialTattoo!.style}',
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            FutureBuilder<List<UserModel>>(
              future: _tattooers,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const InputDecorator(
                    decoration: InputDecoration(labelText: 'Tatuador'),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Carregando tatuadores...'),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tatuador',
                      errorText: 'Não foi possível carregar os tatuadores',
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _reloadTattooers,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                  );
                }

                final tattooers = snapshot.data ?? [];
                UserModel? selectedTattooer;
                for (final tattooer in tattooers) {
                  if (tattooer.id == _selectedTattooerId) {
                    selectedTattooer = tattooer;
                    break;
                  }
                }
                return Column(
                  children: [
                    if (selectedTattooer != null) ...[
                      CircleAvatar(
                        radius: 42,
                        backgroundImage: _profileImage(
                          selectedTattooer.profileImage,
                        ),
                        child: selectedTattooer.profileImage.isEmpty
                            ? const Icon(Icons.person, size: 40)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selectedTattooer.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<int>(
                      key: ValueKey(_selectedTattooerId),
                      initialValue: _selectedTattooerId,
                      decoration: const InputDecoration(
                        labelText: 'Tatuador',
                        hintText: 'Selecione um tatuador',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: tattooers
                          .map(
                            (tattooer) => DropdownMenuItem<int>(
                              value: tattooer.id,
                              child: Text(tattooer.name),
                            ),
                          )
                          .toList(),
                      onChanged: _saving || tattooers.isEmpty
                          ? null
                          : (value) =>
                                setState(() => _selectedTattooerId = value),
                      validator: (value) {
                        if (tattooers.isEmpty) {
                          return 'Nenhum tatuador cadastrado';
                        }
                        return value == null ? 'Selecione um tatuador' : null;
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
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
    );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agendamento'),
        actions: const [ThemeModeButton()],
      ),
      body: content,
    );
  }
}
