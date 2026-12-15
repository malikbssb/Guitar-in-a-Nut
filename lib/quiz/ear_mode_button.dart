import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'ear_training_data.dart';
import 'quiz_level.dart';

/// One round of the ear trainer, labelled with what it actually listens to.
class EarModeButton extends StatelessWidget {
  const EarModeButton({
    super.key,
    required this.mode,
    required this.level,
    required this.count,
    required this.onTap,
  });

  final EarMode mode;
  final QuizLevel level;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        alignment: Alignment.centerLeft,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        foregroundColor: theme.colorScheme.onSurface,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.16),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            L.t(context, mode.label),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            L.t(context, mode.blurb),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _poolNote(context),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.tertiary,
            ),
          ),
        ],
      ),
    );
  }

  /// How many sounds the mode holds at this level, and whether that means a
  /// fresh draw or the same ones coming back.
  String _poolNote(BuildContext context) {
    final pool = earPoolSize(mode, level: level);
    if (pool == 0) return L.t(context, 'Nothing at this level');
    if (pool > count) {
      return L.f(context, '{n} sounds, drawn fresh from {m}', {
        'n': '$count',
        'm': '$pool',
      });
    }
    return L.f(context, '{n} sounds from {m}, so they come back', {
      'n': '$count',
      'm': '$pool',
    });
  }
}
