import 'package:flutter/material.dart';

class FeedbackScores {
  const FeedbackScores({
    required this.drawing,
    required this.comfort,
    required this.tattooer,
    required this.result,
    required this.comment,
  });

  final int drawing;
  final int comfort;
  final int tattooer;
  final int result;
  final String comment;
}

Future<FeedbackScores?> showFeedbackDialog(
  BuildContext context, {
  int drawing = 0,
  int comfort = 0,
  int tattooer = 0,
  int result = 0,
  String comment = '',
}) => showDialog<FeedbackScores>(
  context: context,
  builder: (_) => _FeedbackDialog(
    drawing: drawing,
    comfort: comfort,
    tattooer: tattooer,
    result: result,
    comment: comment,
  ),
);

class _FeedbackDialog extends StatefulWidget {
  const _FeedbackDialog({
    required this.drawing,
    required this.comfort,
    required this.tattooer,
    required this.result,
    required this.comment,
  });

  final int drawing;
  final int comfort;
  final int tattooer;
  final int result;
  final String comment;

  @override
  State<_FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<_FeedbackDialog> {
  late int _drawing = widget.drawing;
  late int _comfort = widget.comfort;
  late int _tattooer = widget.tattooer;
  late int _result = widget.result;
  late final TextEditingController _comment = TextEditingController(text: widget.comment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Como foi sua experiência?'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RatingRow(
            label: 'Desenho',
            value: _drawing,
            onChanged: (value) => setState(() => _drawing = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Comentário',
              hintText: 'Conte como foi sua experiência',
            ),
          ),
          _RatingRow(
            label: 'Conforto do espaço',
            value: _comfort,
            onChanged: (value) => setState(() => _comfort = value),
          ),
          _RatingRow(
            label: 'Tatuador',
            value: _tattooer,
            onChanged: (value) => setState(() => _tattooer = value),
          ),
          _RatingRow(
            label: 'Resultado final',
            value: _result,
            onChanged: (value) => setState(() => _result = value),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Agora não'),
      ),
      FilledButton.icon(
        onPressed: _drawing > 0 && _comfort > 0 && _tattooer > 0 && _result > 0
            ? () => Navigator.pop(
                context,
                FeedbackScores(
                  drawing: _drawing,
                  comfort: _comfort,
                  tattooer: _tattooer,
                  result: _result,
                  comment: _comment.text.trim(),
                ),
              )
            : null,
        icon: const Icon(Icons.star),
        label: const Text('Enviar avaliação'),
      ),
    ],
  );
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            5,
            (index) => IconButton(
              tooltip: '${index + 1} estrelas',
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(index + 1),
              icon: Icon(
                index < value ? Icons.star : Icons.star_border,
                color: index < value
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
