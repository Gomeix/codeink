import 'package:flutter/material.dart';

import '../models/tattoo_model.dart';
import '../services/portfolio_service.dart';
import '../widgets/theme_mode_button.dart';

class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  Future<List<TattooModel>> _load() async {
    final items = await PortfolioService.getAll();
    return items.isEmpty
        ? [
            TattooModel(
              id: 0,
              title: 'Neon Tiger',
              style: 'Oriental',
              image:
                  'https://images.unsplash.com/photo-1590246815117-c2c5c0f5dc27?auto=format&fit=crop&w=600&q=80',
            ),
          ]
        : items;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Portifolio'),
      actions: const [ThemeModeButton()],
    ),
    body: FutureBuilder<List<TattooModel>>(
      future: _load(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .78,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Image.network(
                    items[i].image,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        items[i].style,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
