import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../widgets/theme_mode_button.dart';
import 'package:image_picker/image_picker.dart';

import '../models/booking_model.dart';
import '../models/tattoo_model.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/portfolio_service.dart';
import '../utils/image_compressor.dart';
import 'profile_screen.dart';
import 'feedbacks_screen.dart';

enum RoutinePeriod { day, month }

class TattooerDashboardScreen extends StatefulWidget {
  const TattooerDashboardScreen({super.key});

  @override
  State<TattooerDashboardScreen> createState() =>
      _TattooerDashboardScreenState();
}

class _TattooerDashboardScreenState extends State<TattooerDashboardScreen>
    with SingleTickerProviderStateMixin {
  RoutinePeriod _period = RoutinePeriod.day;
  DateTime _reference = DateTime.now();
  List<BookingModel> _bookings = [];
  List<TattooModel> _portfolio = [];
  bool _loading = true;
  String? _error;
  late final TabController _tabController;

  int? get _tattooerId => AuthService.currentUser?.id;

  ImageProvider? get _profileImage {
    final source = AuthService.currentUser?.profileImage ?? '';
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
    _tabController = TabController(length: 4, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging && mounted) setState(() {});
      });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  (DateTime, DateTime) get _range {
    if (_period == RoutinePeriod.day) {
      final day = DateTime(_reference.year, _reference.month, _reference.day);
      return (day, day);
    }
    return (
      DateTime(_reference.year, _reference.month, 1),
      DateTime(_reference.year, _reference.month + 1, 0),
    );
  }

  Future<void> _load() async {
    final id = _tattooerId;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'Sessão do tatuador não encontrada.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final range = _range;
      final results = await Future.wait([
        BookingService.getPeriod(range.$1, range.$2, tattooerId: id),
        PortfolioService.getByTattooer(id),
      ]);
      if (!mounted) return;
      setState(() {
        _bookings = results[0] as List<BookingModel>;
        _portfolio = results[1] as List<TattooModel>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _reference,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      _reference = date;
      await _load();
    }
  }

  Future<void> _addPortfolioImage() async {
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 60,
      maxWidth: 900,
    );
    if (selected == null || !mounted) return;

    Uint8List bytes;
    try {
      bytes = compressImage(await selected.readAsBytes());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível processar a imagem.')),
        );
      }
      return;
    }
    if (!mounted) return;
    final image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    final title = TextEditingController();
    final style = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adicionar ao portfólio'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  bytes,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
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
            ],
          ),
        ),
        actions: [
          const ThemeModeButton(),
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
    );

    if (save != true) return;
    if (title.text.trim().isEmpty || style.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe o título e o estilo.')),
        );
      }
      return;
    }
    try {
      await PortfolioService.create(
        TattooModel(
          tattooerId: _tattooerId,
          title: title.text.trim(),
          style: style.text.trim(),
          image: image,
        ),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  String get _dateLabel => _period == RoutinePeriod.day
      ? '${_reference.day.toString().padLeft(2, '0')}/${_reference.month.toString().padLeft(2, '0')}/${_reference.year}'
      : '${_reference.month.toString().padLeft(2, '0')}/${_reference.year}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Olá, ${AuthService.currentUser?.name ?? 'Tatuador'}'),
      bottom: TabBar(
        controller: _tabController,
        tabs: [
          const Tab(icon: Icon(Icons.calendar_today), text: 'Minha rotina'),
          const Tab(icon: Icon(Icons.photo_library), text: 'Meu portfólio'),
          const Tab(icon: Icon(Icons.reviews_outlined), text: 'Feedbacks'),
          Tab(
            icon: CircleAvatar(
              radius: 12,
              backgroundImage: _profileImage,
              child: _profileImage == null
                  ? const Icon(Icons.person, size: 16)
                  : null,
            ),
            text: 'Meu perfil',
          ),
        ],
      ),
      actions: [
        const ThemeModeButton(),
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
      controller: _tabController,
      children: [
        _routineTab(),
        _portfolioTab(),
        const FeedbacksScreen(),
        ProfileScreen(
          clientFeatures: false,
          onProfileUpdated: () => setState(() {}),
        ),
      ],
    ),
    floatingActionButton: _tabController.index == 1
        ? FloatingActionButton.extended(
            onPressed: _addPortfolioImage,
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Adicionar arte'),
          )
        : null,
  );

  Widget _routineTab() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Dia'),
              selected: _period == RoutinePeriod.day,
              onSelected: (_) {
                _period = RoutinePeriod.day;
                _load();
              },
            ),
            ChoiceChip(
              label: const Text('Mês'),
              selected: _period == RoutinePeriod.month,
              onSelected: (_) {
                _period = RoutinePeriod.month;
                _load();
              },
            ),
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(_dateLabel),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!),
            ),
          ),
        if (!_loading && _bookings.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Nenhum atendimento atribuído para este período.'),
            ),
          ),
        ..._bookings.map(
          (item) => Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                Icons.access_time,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(
                '${_shortTime(item.time)} — ${item.clientName.isEmpty ? 'Cliente' : item.clientName}',
              ),
              subtitle: Text(
                '${item.style}\n${item.status}${item.note.isEmpty ? '' : ' • ${item.note}'}',
              ),
              isThreeLine: true,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _portfolioTab() => RefreshIndicator(
    onRefresh: _load,
    child: _portfolio.isEmpty && !_loading
        ? ListView(
            padding: const EdgeInsets.all(24),
            children: const [
              Text(
                'Seu portfólio ainda está vazio. Use “Adicionar imagem” para começar.',
              ),
            ],
          )
        : GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 320,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .78,
            ),
            itemCount: _portfolio.length,
            itemBuilder: (_, index) {
              final item = _portfolio[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _PortfolioImage(source: item.image)),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            item.style,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
  );

  String _shortTime(String value) =>
      value.substring(0, value.length >= 5 ? 5 : value.length);
}

class _PortfolioImage extends StatelessWidget {
  final String source;

  const _PortfolioImage({required this.source});

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image') && source.contains(',')) {
      try {
        final Uint8List bytes = base64Decode(source.split(',').last);
        return Image.memory(bytes, width: double.infinity, fit: BoxFit.cover);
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
