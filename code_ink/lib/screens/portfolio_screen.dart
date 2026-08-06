import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/tattoo_model.dart';
import '../services/portfolio_service.dart';
import '../widgets/theme_mode_button.dart';

class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({
    this.embedded = false,
    this.onTattooSelected,
    super.key,
  });

  final bool embedded;
  final ValueChanged<TattooModel>? onTattooSelected;

  static const Set<String> _localImageNames = {
    'portfolio-realismo.png',
    'portfolio-fine-line.png',
    'portfolio-blackwork.png',
    'portfolio-oriental.png',
    'portfolio-mascara-oni-blackwork.png',
    'portfolio-leao-savana-realismo.png',
    'portfolio-adaga-rosa-old-school.png',
    'portfolio-beija-flor-aquarela.png',
  };

  Future<List<TattooModel>> _load() async {
    return PortfolioService.getAll();
  }

  Widget _portfolioImage(String source) {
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
    final uri = Uri.tryParse(source);
    final fileName = uri != null && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : '';
    final isBundledImage = _localImageNames.contains(fileName);
    final image = isBundledImage
        ? Image.asset(
            'assets/images/portfolio/$fileName',
            width: double.infinity,
            fit: BoxFit.cover,
          )
        : Image.network(source, width: double.infinity, fit: BoxFit.cover);

    return image;
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<List<TattooModel>>(
      future: _load(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'O catálogo ainda não possui artes cadastradas.',
                textAlign: TextAlign.center,
              ),
            ),
          );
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
            child: InkWell(
              onTap: onTattooSelected == null
                  ? null
                  : () => onTattooSelected!(items[i]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _portfolioImage(items[i].image)),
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
          ),
        );
      },
    );
    if (embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfólio'),
        actions: const [ThemeModeButton()],
      ),
      body: content,
    );
  }
}
