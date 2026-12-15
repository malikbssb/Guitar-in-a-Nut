import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'roadmap_steps.dart';

/// The step number, its name, why it matters and where to read more.
class StepCard extends StatelessWidget {
  final RoadmapStep step;

  const StepCard({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.12)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading(context),
              const SizedBox(height: 8),
              Text(L.t(context, step.text), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 2,
                children: [for (final link in step.links) StepLink(link)],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          child: Text(
            '${step.number}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            L.t(context, step.title),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// A small text link that jumps to another page of the app.
class StepLink extends StatelessWidget {
  final RoadmapLink link;

  const StepLink(this.link, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return TextButton.icon(
      onPressed: link.onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        visualDensity: VisualDensity.compact,
      ),
      icon: Icon(link.icon, size: 16, color: scheme.primary),
      label: Text(
        L.t(context, link.label),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: scheme.primary,
          decoration: TextDecoration.underline,
          decorationColor: scheme.primary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
