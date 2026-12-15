import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// The card that appears once an answer is in: the verdict, what was typed
/// when that was wrong, and why.
class AnswerReveal extends StatelessWidget {
  const AnswerReveal({
    super.key,
    required this.title,
    this.wrongReply,
    required this.explanation,
  });

  final String title;

  /// Only set when the answer was wrong and the player typed something.
  final String? wrongReply;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            if (wrongReply != null)
              Text(L.f(context, 'You wrote {a}', {'a': '“$wrongReply”'})),
            Text(explanation),
          ],
        ),
      ),
    );
  }
}
