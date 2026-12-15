import 'package:flutter/material.dart';

/// The end-of-round read-out both quizzes show; each one adds its own
/// buttons underneath.
class ScoreSummary extends StatelessWidget {
  const ScoreSummary({
    super.key,
    required this.score,
    required this.total,
    required this.subtitle,
    required this.verdict,
  });

  final int score;
  final int total;
  final String subtitle;
  final String verdict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$score / $total', style: theme.textTheme.displayMedium),
        const SizedBox(height: 4),
        Text(subtitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(verdict, textAlign: TextAlign.center),
        const SizedBox(height: 24),
      ],
    );
  }
}
