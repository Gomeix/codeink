import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/booking_model.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../utils/validators.dart';
import '../utils/image_compressor.dart';
import '../widgets/feedback_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    this.clientFeatures = true,
    this.onProfileUpdated,
    this.refreshToken = 0,
    super.key,
  });

  final bool clientFeatures;
  final VoidCallback? onProfileUpdated;
  final int refreshToken;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _cpf;
  final _password = TextEditingController();
  String _profileImage = '';
  bool _saving = false;
  Future<List<BookingModel>>? _history;

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser!;
    _name = TextEditingController(text: user.name);
    _email = TextEditingController(text: user.email);
    _phone = TextEditingController(text: user.phone);
    _cpf = TextEditingController(text: user.cpf);
    _profileImage = user.profileImage;
    if (widget.clientFeatures) {
      _history = BookingService.getCompletedByClient(user.id!);
    }
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clientFeatures &&
        widget.refreshToken != oldWidget.refreshToken) {
      setState(() {
        _history = BookingService.getCompletedByClient(
          AuthService.currentUser!.id!,
        );
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _cpf.dispose();
    _password.dispose();
    super.dispose();
  }

  Uint8List? get _photoBytes {
    if (!_profileImage.startsWith('data:image') ||
        !_profileImage.contains(',')) {
      return null;
    }
    try {
      return base64Decode(_profileImage.split(',').last);
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 700,
      imageQuality: 60,
    );
    if (file == null) return;
    Uint8List bytes;
    try {
      bytes = compressImage(
        await file.readAsBytes(),
        maxBytes: 600 * 1024,
        maxDimension: 900,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível processar a foto.')),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _profileImage = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await AuthService.updateProfile(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
        cpf: _cpf.text,
        password: _password.text,
        profileImage: _profileImage,
      );
      _password.clear();
      widget.onProfileUpdated?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil atualizado com sucesso.')),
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _rate(BookingModel booking) async {
    final scores = await showFeedbackDialog(
      context,
      drawing: booking.drawingRating ?? 0,
      comfort: booking.comfortRating ?? 0,
      tattooer: booking.tattooerRating ?? 0,
      result: booking.resultRating ?? 0,
    );
    if (scores == null || booking.id == null) return;
    try {
      await BookingService.saveFeedback(
        bookingId: booking.id!,
        userId: AuthService.currentUser!.id!,
        drawingRating: scores.drawing,
        comfortRating: scores.comfort,
        tattooerRating: scores.tattooer,
        resultRating: scores.result,
        comment: scores.comment,
      );
      setState(() {
        _history = BookingService.getCompletedByClient(
          AuthService.currentUser!.id!,
        );
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Obrigado pela avaliação!')),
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

  @override
  Widget build(BuildContext context) {
    final bytes = _photoBytes;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 54,
                backgroundImage: bytes == null ? null : MemoryImage(bytes),
                child: bytes == null
                    ? const Icon(Icons.person_outline, size: 54)
                    : null,
              ),
              IconButton.filled(
                tooltip: 'Escolher foto',
                onPressed: _saving ? null : _pickPhoto,
                icon: const Icon(Icons.camera_alt_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: (value) => Validators.required(value, 'Nome'),
              ),
              const SizedBox(height: 12),
              if (widget.clientFeatures) ...[
                TextFormField(
                  controller: _cpf,
                  decoration: const InputDecoration(labelText: 'CPF'),
                  validator: Validators.cpf,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: Validators.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Telefone'),
                validator: Validators.phone,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nova senha',
                  hintText: 'Deixe em branco para manter a atual',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? null
                    : Validators.password(value),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Atualizar cadastro'),
              ),
            ],
          ),
        ),
        if (widget.clientFeatures) ...[
          const SizedBox(height: 32),
          Text(
            'Atendimentos realizados',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<BookingModel>>(
            future: _history!,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Text('Não foi possível carregar seu histórico.');
              }
              final bookings = snapshot.data ?? [];
              if (bookings.isEmpty) {
                return const Text(
                  'Você ainda não possui atendimentos concluídos.',
                );
              }
              return Column(
                children: bookings
                    .map(
                      (booking) => Card(
                        child: ListTile(
                          title: Text(booking.style),
                          subtitle: Text(
                            '${booking.tattooerName} • ${booking.date}',
                          ),
                          trailing: TextButton.icon(
                            onPressed: () => _rate(booking),
                            icon: Icon(
                              booking.drawingRating == null
                                  ? Icons.star_border
                                  : Icons.star,
                            ),
                            label: Text(
                              booking.drawingRating == null
                                  ? 'Avaliar'
                                  : 'Editar',
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ],
    );
  }
}
