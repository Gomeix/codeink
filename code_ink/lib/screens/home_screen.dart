import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/tattoo_model.dart';
import '../models/booking_notification_model.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../widgets/theme_mode_button.dart';
import '../widgets/feedback_dialog.dart';
import 'booking_screen.dart';
import 'feedbacks_screen.dart';
import 'portfolio_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _selectedIndex = 0;
  TattooModel? _selectedTattoo;
  List<BookingNotificationModel> _notifications = [];
  var _bookingRefresh = 0;
  var _profileRefresh = 0;

  static const _titles = [
    'Portfólio',
    'Agendamentos',
    'Feedbacks',
    'Meu perfil',
  ];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;
    try {
      final items = await BookingService.getNotifications(userId);
      if (mounted) setState(() => _notifications = items);
    } catch (_) {
      // A navegação principal continua disponível se a API estiver offline.
    }
  }

  Future<void> _openNotifications() async {
    await _loadNotifications();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text('Notificações', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (_notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('Nenhuma notificação.')),
              ),
            ..._notifications.map(
              (notification) => Card(
                child: ListTile(
                  leading: Icon(
                    notification.isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                  ),
                  title: Text(notification.title),
                  subtitle: Text(notification.message),
                  trailing: notification.type == 'FEEDBACK'
                      ? const Icon(Icons.star_outline)
                      : Text(
                          'R\$ ${notification.price.toStringAsFixed(2).replaceAll('.', ',')}',
                        ),
                  onTap: () async {
                    if (!sheetContext.mounted) return;
                    Navigator.pop(sheetContext);
                    if (notification.type == 'FEEDBACK') {
                      await _openFeedback(notification);
                      return;
                    }
                    await _openQuote(notification);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openQuote(BookingNotificationModel notification) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null || !mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.request_quote_outlined, size: 36),
        title: const Text('Aceitar orçamento?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(notification.message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Text(
              'R\$ ${notification.price.toStringAsFixed(2).replaceAll('.', ',')}',
              style: Theme.of(dialogContext).textTheme.headlineSmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Agora não'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.check),
            label: const Text('Aceitar orçamento'),
          ),
        ],
      ),
    );
    if (accepted != true) return;
    try {
      await BookingService.acceptQuote(notification.bookingId, userId);
      if (!notification.isRead) {
        await BookingService.markNotificationRead(notification.id, userId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Orçamento aceito com sucesso.')),
      );
      await _loadNotifications();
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

  Future<void> _openFeedback(BookingNotificationModel notification) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return;
    try {
      final history = await BookingService.getCompletedByClient(userId);
      final booking = history
          .where((item) => item.id == notification.bookingId)
          .firstOrNull;
      if (booking == null || !mounted) return;
      final scores = await showFeedbackDialog(
        context,
        drawing: booking.drawingRating ?? 0,
        comfort: booking.comfortRating ?? 0,
        tattooer: booking.tattooerRating ?? 0,
        result: booking.resultRating ?? 0,
      );
      if (scores == null) return;
      await BookingService.saveFeedback(
        bookingId: notification.bookingId,
        userId: userId,
        drawingRating: scores.drawing,
        comfortRating: scores.comfort,
        tattooerRating: scores.tattooer,
        resultRating: scores.result,
        comment: scores.comment,
      );
      if (!notification.isRead) {
        await BookingService.markNotificationRead(notification.id, userId);
      }
      if (!mounted) return;
      setState(() {
        _selectedIndex = 2;
        _profileRefresh++;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Obrigado pela avaliação!')),
      );
      await _loadNotifications();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  ImageProvider? get _avatar {
    final source = AuthService.currentUser?.profileImage ?? '';
    if (!source.startsWith('data:image') || !source.contains(',')) return null;
    try {
      return MemoryImage(base64Decode(source.split(',').last));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_titles[_selectedIndex]),
      actions: [
        Badge(
          isLabelVisible: _notifications.any((item) => !item.isRead),
          label: Text('${_notifications.where((item) => !item.isRead).length}'),
          child: IconButton(
            tooltip: 'Notificações',
            onPressed: _openNotifications,
            icon: const Icon(Icons.notifications_outlined),
          ),
        ),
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
    body: IndexedStack(
      index: _selectedIndex,
      children: [
        PortfolioScreen(
          embedded: true,
          onTattooSelected: (tattoo) => setState(() {
            _selectedTattoo = tattoo;
            _selectedIndex = 1;
          }),
        ),
        BookingScreen(
          embedded: true,
          initialTattoo: _selectedTattoo,
          refreshToken: _bookingRefresh,
          onBookingChanged: _loadNotifications,
        ),
        const FeedbacksScreen(),
        ProfileScreen(
          refreshToken: _profileRefresh,
          onProfileUpdated: () => setState(() {}),
        ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) {
        setState(() {
          _selectedIndex = index;
          if (index == 1) _bookingRefresh++;
        });
        if (index == 1) _loadNotifications();
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.photo_library_outlined),
          selectedIcon: Icon(Icons.photo_library),
          label: 'Portfólio',
        ),
        const NavigationDestination(
          icon: Icon(Icons.event_available_outlined),
          selectedIcon: Icon(Icons.event_available),
          label: 'Agendamentos',
        ),
        const NavigationDestination(
          icon: Icon(Icons.reviews_outlined),
          selectedIcon: Icon(Icons.reviews),
          label: 'Feedbacks',
        ),
        NavigationDestination(
          icon: CircleAvatar(
            radius: 13,
            backgroundImage: _avatar,
            child: _avatar == null
                ? const Icon(Icons.person_outline, size: 18)
                : null,
          ),
          selectedIcon: CircleAvatar(
            radius: 15,
            backgroundImage: _avatar,
            child: _avatar == null ? const Icon(Icons.person, size: 19) : null,
          ),
          label: 'Perfil',
        ),
      ],
    ),
  );
}
