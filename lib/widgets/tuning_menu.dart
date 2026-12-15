import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/notes.dart';

/// The tuning pill in the top bar.
class TuningMenu extends StatelessWidget {
  final Tuning tuning;
  final ValueChanged<Tuning> onChanged;

  /// Long names are truncated at this width so the pill never pushes the top
  /// bar off a narrow screen.
  final double maxLabelWidth;

  const TuningMenu({
    super.key,
    required this.tuning,
    required this.onChanged,
    this.maxLabelWidth = 190,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.18),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: tuning.name,
          isDense: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: theme.colorScheme.surfaceContainerHighest,
          icon: Icon(Icons.expand_more, color: theme.colorScheme.onSurface),
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
          // Long names such as "Standard (E A D G B E)" are truncated so the
          // pill never pushes the top bar off a narrow screen.
          items: [
            for (final option in tunings)
              DropdownMenuItem(
                value: option.name,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxLabelWidth),
                  child: Text(
                    L.t(context, option.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
          onChanged: (name) =>
              onChanged(tunings.firstWhere((option) => option.name == name)),
        ),
      ),
    );
  }
}
