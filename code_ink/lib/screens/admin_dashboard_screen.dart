import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/theme_mode_button.dart';

import '../models/booking_model.dart';
import '../models/dashboard_summary.dart';
import '../models/tattoo_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/portfolio_service.dart';
import '../utils/image_compressor.dart';
import 'feedbacks_screen.dart';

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
  List<TattooModel> _portfolio = [];
  bool _loading = true;
  String? _error;

  Future<Uint8List?> _compressSelectedImage(XFile file) async {
    try {
      return compressImage(await file.readAsBytes());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível processar esta imagem.'),
          ),
        );
      }
      return null;
    }
  }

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
        PortfolioService.getAll(),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as DashboardSummary;
        _bookings = results[1] as List<BookingModel>;
        _tattooers = results[2] as List<UserModel>;
        _portfolio = results[3] as List<TattooModel>;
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
    var profileImage = '';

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
                      FormField<String>(
                        validator: (_) => profileImage.isEmpty
                            ? 'Selecione uma foto do tatuador'
                            : null,
                        builder: (field) => Column(
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundImage: profileImage.isEmpty
                                  ? null
                                  : MemoryImage(
                                      base64Decode(
                                        profileImage.split(',').last,
                                      ),
                                    ),
                              child: profileImage.isEmpty
                                  ? const Icon(Icons.person_outline, size: 48)
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final selected = await ImagePicker().pickImage(
                                  source: ImageSource.gallery,
                                  maxWidth: 800,
                                  imageQuality: 75,
                                );
                                if (selected == null) return;
                                final bytes = await _compressSelectedImage(
                                  selected,
                                );
                                if (bytes == null) return;
                                setDialogState(() {
                                  profileImage =
                                      'data:image/jpeg;base64,${base64Encode(bytes)}';
                                  field.didChange(profileImage);
                                });
                              },
                              icon: const Icon(Icons.add_a_photo_outlined),
                              label: Text(
                                profileImage.isEmpty
                                    ? 'Adicionar foto obrigatória'
                                    : 'Trocar foto',
                              ),
                            ),
                            if (field.hasError)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  field.errorText!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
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
          profileImage: profileImage,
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

  Future<void> _editTattooer(UserModel tattooer) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: tattooer.name);
    final email = TextEditingController(text: tattooer.email);
    final phone = TextEditingController(text: tattooer.phone);
    final password = TextEditingController();
    final biography = TextEditingController(text: tattooer.biography);
    final mainStyle = TextEditingController(text: tattooer.mainStyle);
    final instagram = TextEditingController(text: tattooer.instagram);
    var profileImage = tattooer.profileImage;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Editar ${tattooer.name}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundImage: _dataImage(profileImage),
                      child: profileImage.isEmpty
                          ? const Icon(Icons.person, size: 48)
                          : null,
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final selected = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 800,
                          imageQuality: 75,
                        );
                        if (selected == null) return;
                        final bytes = await _compressSelectedImage(selected);
                        if (bytes == null) return;
                        setDialogState(() {
                          profileImage =
                              'data:image/jpeg;base64,${base64Encode(bytes)}';
                        });
                      },
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Trocar foto'),
                    ),
                    ...[
                      (name, 'Nome completo'),
                      (email, 'E-mail'),
                      (phone, 'Telefone'),
                      (mainStyle, 'Estilo principal'),
                      (instagram, 'Instagram'),
                    ].expand(
                      (field) => [
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: field.$1,
                          decoration: InputDecoration(labelText: field.$2),
                          validator:
                              field.$1 == mainStyle || field.$1 == instagram
                              ? null
                              : (value) => (value ?? '').trim().isEmpty
                                    ? 'Campo obrigatório'
                                    : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nova senha',
                        hintText: 'Deixe em branco para manter',
                      ),
                      validator: (value) =>
                          value != null && value.isNotEmpty && value.length < 6
                          ? 'Use pelo menos 6 caracteres'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: biography,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Biografia'),
                    ),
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
                if (profileImage.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('A foto é obrigatória.')),
                  );
                } else if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (save == true) {
      await AuthService.updateTattooer(
        tattooerId: tattooer.id!,
        name: name.text,
        email: email.text,
        phone: phone.text,
        password: password.text,
        profileImage: profileImage,
        biography: biography.text,
        mainStyle: mainStyle.text,
        instagram: instagram.text,
      );
      await _load();
    }
    for (final controller in [
      name,
      email,
      phone,
      password,
      biography,
      mainStyle,
      instagram,
    ]) {
      controller.dispose();
    }
  }

  Future<void> _removeTattooer(UserModel tattooer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover tatuador?'),
        content: Text(
          'O cadastro de ${tattooer.name} e as artes vinculadas serão removidos. Os agendamentos permanecerão no histórico sem tatuador atribuído.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AuthService.deleteTattooer(tattooer.id!);
      await _load();
    }
  }

  Future<void> _addPortfolioArt() async {
    if (_tattooers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre um tatuador primeiro.')),
      );
      return;
    }
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 60,
    );
    if (selected == null || !mounted) return;
    final bytes = await _compressSelectedImage(selected);
    if (bytes == null || !mounted) return;
    final title = TextEditingController();
    final style = TextEditingController();
    int? tattooerId = _tattooers.first.id;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Adicionar arte ao portfólio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.memory(bytes, height: 180, fit: BoxFit.cover),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: style,
                  decoration: const InputDecoration(labelText: 'Estilo'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: tattooerId,
                  decoration: const InputDecoration(
                    labelText: 'Tatuador responsável',
                  ),
                  items: _tattooers
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(item.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => tattooerId = value),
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
              child: const Text('Publicar'),
            ),
          ],
        ),
      ),
    );
    if (save == true &&
        title.text.trim().isNotEmpty &&
        style.text.trim().isNotEmpty) {
      try {
        await PortfolioService.create(
          TattooModel(
            title: title.text.trim(),
            style: style.text.trim(),
            image: 'data:image/jpeg;base64,${base64Encode(bytes)}',
            tattooerId: tattooerId,
          ),
        );
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Arte adicionada ao catálogo.')),
          );
        }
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
    title.dispose();
    style.dispose();
  }

  Future<void> _assignArt(TattooModel art) async {
    var tattooerId = art.tattooerId;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Atribuir “${art.title}”'),
        content: DropdownButtonFormField<int>(
          initialValue: tattooerId,
          decoration: const InputDecoration(labelText: 'Tatuador responsável'),
          items: _tattooers
              .map(
                (item) =>
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
              )
              .toList(),
          onChanged: (value) => tattooerId = value,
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
    );
    if (save == true && tattooerId != null && art.id != null) {
      await PortfolioService.assignTattooer(art.id!, tattooerId!);
      await _load();
    }
  }

  Future<void> _removeArt(TattooModel art) async {
    if (art.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover arte do catálogo?'),
        content: Text(
          '“${art.title}” deixará de aparecer imediatamente para os clientes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await PortfolioService.remove(art.id!);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arte removida do catálogo.')),
        );
      }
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

  ImageProvider? _dataImage(String source) {
    if (!source.startsWith('data:image') || !source.contains(',')) return null;
    try {
      return MemoryImage(base64Decode(source.split(',').last));
    } catch (_) {
      return null;
    }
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

    final action = await showDialog<String>(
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
                      const [
                            'PENDENTE',
                            'CONFIRMADO',
                            'APROVADO_CLIENTE',
                            'CONCLUIDO',
                            'CANCELADO',
                          ]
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
                    labelText: 'Preço informado ao cliente (R\$)',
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
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('Salvar'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, 'approve'),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Aprovar e notificar'),
            ),
            if (booking.status == 'APROVADO_CLIENTE')
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, 'complete'),
                icon: const Icon(Icons.task_alt),
                label: const Text('Tattoo realizada'),
              ),
          ],
        ),
      ),
    );

    if (action != null) {
      if (action == 'approve') status = 'CONFIRMADO';
      if (action == 'complete') status = 'CONCLUIDO';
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
      if (status == 'CONFIRMADO' && value <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Informe o preço do atendimento antes de aprová-lo.',
              ),
            ),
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
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Painel administrativo'),
        bottom: const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Visão geral'),
            Tab(icon: Icon(Icons.photo_library_outlined), text: 'Portfólio'),
            Tab(icon: Icon(Icons.reviews_outlined), text: 'Feedbacks'),
            Tab(icon: Icon(Icons.people_outline), text: 'Tatuadores'),
          ],
        ),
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
      body: TabBarView(
        children: [
          RefreshIndicator(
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
                      child: Text(
                        'Não foi possível carregar o painel: $_error',
                      ),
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
          _adminPortfolioTab(),
          const FeedbacksScreen(),
          _adminTattooersTab(),
        ],
      ),
    ),
  );

  Widget _adminPortfolioTab() => Scaffold(
    body: RefreshIndicator(
      onRefresh: _load,
      child: _portfolio.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: const [Text('Nenhuma arte cadastrada.')],
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 320,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: .72,
              ),
              itemCount: _portfolio.length,
              itemBuilder: (context, index) {
                final art = _portfolio[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _AdminPortfolioImage(source: art.image)),
                      ListTile(
                        title: Text(art.title),
                        subtitle: Text('${art.style}\n${art.tattooerName}'),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'assign') {
                              await _assignArt(art);
                            } else if (action == 'delete') {
                              await _removeArt(art);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'assign',
                              child: Text('Atribuir tatuador'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Remover arte'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _addPortfolioArt,
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text('Adicionar arte'),
    ),
  );

  Widget _adminTattooersTab() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_tattooers.isEmpty) const Text('Nenhum tatuador cadastrado.'),
        ..._tattooers.map(
          (tattooer) => Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundImage: _dataImage(tattooer.profileImage),
                child: tattooer.profileImage.isEmpty
                    ? const Icon(Icons.person)
                    : null,
              ),
              title: Text(tattooer.name),
              subtitle: Text(
                '${tattooer.mainStyle.isEmpty ? 'Estilo não informado' : tattooer.mainStyle}\n${tattooer.email}',
              ),
              isThreeLine: true,
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: 'Editar tatuador',
                    onPressed: () => _editTattooer(tattooer),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Remover tatuador',
                    onPressed: () => _removeTattooer(tattooer),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _AdminPortfolioImage extends StatelessWidget {
  const _AdminPortfolioImage({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image') && source.contains(',')) {
      try {
        return Image.memory(
          base64Decode(source.split(',').last),
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } catch (_) {
        return const Center(child: Icon(Icons.broken_image));
      }
    }
    return Image.network(
      source,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image)),
    );
  }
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
