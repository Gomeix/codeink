import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Portifolio', Icons.photo_library_outlined, '/portfolio'),
      ('Agendar Tattoo', Icons.event_available_outlined, '/booking'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('CodeInk'),
        actions: [
          IconButton(
            onPressed: () =>
                Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seu studio de tattoo',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Escolha uma opcao para continuar.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) => Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(items[i].$2, color: const Color(0xFFFFB000)),
                    title: Text(items[i].$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, items[i].$3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
