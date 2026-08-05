import 'package:flutter/material.dart';
import '../widgets/theme_mode_button.dart';

import '../models/booking_model.dart';
import '../models/dashboard_summary.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';

enum DashboardPeriod { day, month, year }

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  DashboardPeriod _period = DashboardPeriod.month;
  DateTime _reference = DateTime.now();
  DashboardSummary _summary = const DashboardSummary();
  List<BookingModel> _bookings = [];
  List<UserModel> _tattooers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  (DateTime, DateTime) get _range {
    switch (_period) {
      case DashboardPeriod.day:
        final day = DateTime(_reference.year, _reference.month, _reference.day);
        return (day, day);
      case DashboardPeriod.month:
        return (
          DateTime(_reference.year, _reference.month, 1),
          DateTime(_reference.year, _reference.month + 1, 0),
        );
      case DashboardPeriod.year:
        return (
          DateTime(_reference.year, 1, 1),
          DateTime(_reference.year, 12, 31),
        );
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final range = _range;
      final results = await Future.wait([
        BookingService.getDashboard(range.$1, range.$2),
        BookingService.getPeriod(range.$1, range.$2),
        BookingService.getTattooers(),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as DashboardSummary;
        _bookings = results[1] as List<BookingModel>;
        _tattooers = results[2] as List<UserModel>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _reference,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null) {
      _reference = selected;
      await _load();
    }
  }

  Future<void> _createStaff() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final phone = TextEditingController();
    final biography = TextEditingController();
    final mainStyle = TextEditingController();
    final instagram = TextEditingController();
    var role = 'TATUADOR';
    var permissionLevel = 1;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Cadastrar membro da equipe'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: const InputDecoration(labelText: 'Perfil'),
                      items: const [
                        DropdownMenuItem(
                          value: 'TATUADOR',
                          child: Text('Tatuador'),
                        ),
                        DropdownMenuItem(
                          value: 'ADMIN',
                          child: Text('Administrador'),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => role = value ?? role),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Nome completo',
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe o nome'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        return text.contains('@') && text.contains('.')
                            ? null
                            : 'Informe um e-mail válido';
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Telefone'),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe o telefone'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Senha inicial',
                      ),
                      validator: (value) => (value ?? '').length < 6
                          ? 'Use pelo menos 6 caracteres'
                          : null,
                    ),
                    if (role == 'TATUADOR') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: mainStyle,
                        decoration: const InputDecoration(
                          labelText: 'Estilo principal',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: instagram,
                        decoration: const InputDecoration(
                          labelText: 'Instagram',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: biography,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Biografia',
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: permissionLevel,
                        decoration: const InputDecoration(
                          labelText: 'Nível de permissão',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 1,
                            child: Text('1 — Administrador padrão'),
                          ),
                          DropdownMenuItem(
                            value: 2,
                            child: Text('2 — Administrador principal'),
                          ),
                        ],
                        onChanged: (value) =>
                            permissionLevel = value ?? permissionLevel,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Cadastrar'),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      try {
        final created = await AuthService.createStaff(
          name: name.text,
          email: email.text,
          password: password.text,
          phone: phone.text,
          role: role,
          biography: biography.text,
          mainStyle: mainStyle.text,
          instagram: instagram.text,
          permissionLevel: permissionLevel,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${created.name} foi cadastrado como ${created.role}.',
            ),
          ),
        );
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString().replaceFirst('Exception: ', '')),
            ),
          );
        }
      }
    }

    name.dispose();
    email.dispose();
    password.dispose();
    phone.dispose();
    biography.dispose();
    mainStyle.dispose();
    instagram.dispose();
  }

  Future<void> _edit(BookingModel booking) async {
    final valueController = TextEditingController(
      text: booking.value.toStringAsFixed(2),
    );
    final costController = TextEditingController(
      text: booking.cost.toStringAsFixed(2),
    );
    var status = booking.status;
    int? tattooerId = booking.tattooerId;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Atualizar agendamento'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items:
                      const ['PENDENTE', 'CONFIRMADO', 'CONCLUIDO', 'CANCELADO']
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                  onChanged: (value) =>
                      setDialogState(() => status = value ?? status),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: tattooerId,
                  decoration: const InputDecoration(
                    labelText: 'Tatuador responsável',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Não atribuído'),
                    ),
                    ..._tattooers.map(
                      (item) => DropdownMenuItem<int?>(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => tattooerId = value),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: valueController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Valor cobrado (R\$)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Custo (R\$)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      final value = double.tryParse(valueController.text.replaceAll(',', '.'));
      final cost = double.tryParse(costController.text.replaceAll(',', '.'));
      if (value == null || cost == null || value < 0 || cost < 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Informe valores numéricos válidos.')),
          );
        }
        return;
      }
      await BookingService.updateFinancials(
        booking.id!,
        status: status,
        value: value,
        cost: cost,
        tattooerId: tattooerId,
      );
      await _load();
    }
  }

  String _money(double value) =>
      'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

  String get _periodLabel {
    switch (_period) {
      case DashboardPeriod.day:
        return '${_reference.day.toString().padLeft(2, '0')}/${_reference.month.toString().padLeft(2, '0')}/${_reference.year}';
      case DashboardPeriod.month:
        return '${_reference.month.toString().padLeft(2, '0')}/${_reference.year}';
      case DashboardPeriod.year:
        return '${_reference.year}';
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Painel administrativo'),
      actions: [
        const ThemeModeButton(),
        IconButton(
          tooltip: 'Cadastrar administrador ou tatuador',
          onPressed: _createStaff,
          icon: const Icon(Icons.person_add_alt_1),
        ),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        IconButton(
          tooltip: 'Sair',
          onPressed: () {
            AuthService.logout();
            Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
          },
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('Dia'),
                selected: _period == DashboardPeriod.day,
                onSelected: (_) {
                  _period = DashboardPeriod.day;
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text('Mês'),
                selected: _period == DashboardPeriod.month,
                onSelected: (_) {
                  _period = DashboardPeriod.month;
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text('Ano'),
                selected: _period == DashboardPeriod.year,
                onSelected: (_) {
                  _period = DashboardPeriod.year;
                  _load();
                },
              ),
              OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(_periodLabel),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Não foi possível carregar o painel: $_error'),
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricCard(
                label: 'Agendamentos',
                value: '${_summary.totalBookings}',
                icon: Icons.event,
              ),
              _MetricCard(
                label: 'Faturamento',
                value: _money(_summary.revenue),
                icon: Icons.payments,
              ),
              _MetricCard(
                label: 'Custos',
                value: _money(_summary.cost),
                icon: Icons.receipt_long,
              ),
              _MetricCard(
                label: 'Lucro',
                value: _money(_summary.profit),
                icon: Icons.trending_up,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Pendentes: ${_summary.pending}  •  Confirmados: ${_summary.confirmed}  •  Concluídos: ${_summary.completed}  •  Cancelados: ${_summary.canceled}',
          ),
          const SizedBox(height: 20),
          Text(
            'Agendamentos do período',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (!_loading && _bookings.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Nenhum agendamento neste período.'),
              ),
            ),
          ..._bookings.map(
            (booking) => Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Icon(
                  Icons.event_note,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(
                  '${booking.clientName.isEmpty ? 'Cliente não identificado' : booking.clientName} — ${booking.style}',
                ),
                subtitle: Text(
                  '${booking.date} às ${booking.time.substring(0, booking.time.length >= 5 ? 5 : booking.time.length)}\n'
                  '${booking.status} • ${booking.tattooerName.isEmpty ? 'Sem tatuador' : booking.tattooerName}\n'
                  'Valor: ${_money(booking.value)} • Lucro: ${_money(booking.profit)}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(booking),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  Text(value, style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
