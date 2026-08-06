import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/feedback_model.dart';
import '../services/booking_service.dart';

class FeedbacksScreen extends StatefulWidget {
  const FeedbacksScreen({super.key});

  @override
  State<FeedbacksScreen> createState() => _FeedbacksScreenState();
}

class _FeedbacksScreenState extends State<FeedbacksScreen> {
  late Future<List<FeedbackModel>> _feedbacks = BookingService.getFeedbacks();

  ImageProvider? _avatar(String source) {
    if (!source.startsWith('data:image') || !source.contains(',')) return null;
    try {
      return MemoryImage(base64Decode(source.split(',').last));
    } catch (_) {
      return null;
    }
  }

  Future<void> _reload() async {
    setState(() => _feedbacks = BookingService.getFeedbacks());
    await _feedbacks;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<FeedbackModel>>(
        future: _feedbacks,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: FilledButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            );
          }
          final items = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: Text('Ainda não há feedbacks publicados.')),
                  ),
                ...items.map((feedback) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundImage: _avatar(feedback.clientProfileImage),
                                  child: _avatar(feedback.clientProfileImage) == null
                                      ? const Icon(Icons.person)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(feedback.clientName,
                                          style: Theme.of(context).textTheme.titleMedium),
                                      if (feedback.style.isNotEmpty) Text(feedback.style),
                                    ],
                                  ),
                                ),
                                Text(feedback.average.toStringAsFixed(1)),
                                const SizedBox(width: 4),
                                const Icon(Icons.star, color: Colors.amber),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                _score('Desenho', feedback.drawingRating),
                                _score('Conforto', feedback.comfortRating),
                                _score('Tatuador', feedback.tattooerRating),
                                _score('Resultado', feedback.resultRating),
                              ],
                            ),
                            if (feedback.comment.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text('“${feedback.comment}”'),
                            ],
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          );
        },
      );

  Widget _score(String label, int value) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: '),
          const Icon(Icons.star, size: 17, color: Colors.amber),
          Text('$value'),
        ],
      );
}
