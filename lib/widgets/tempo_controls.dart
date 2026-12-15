import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// The big tempo number with its two nudge buttons, shared by the metronome
/// and the drum machine.
class TempoRow extends StatelessWidget {
  const TempoRow({super.key, required this.bpm, required this.onNudge});

  final int bpm;

  /// Called with -5 or +5; the caller owns the clamp and the engine.
  final ValueChanged<int> onNudge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            '$bpm',
            style: theme.textTheme.displayMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text('BPM', style: theme.textTheme.titleMedium),
        const SizedBox(width: 12),
        IconButton(
          tooltip: L.t(context, 'Slower'),
          onPressed: () => onNudge(-5),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        IconButton(
          tooltip: L.t(context, 'Faster'),
          onPressed: () => onNudge(5),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

/// The same tempo as a draggable range.
class TempoSlider extends StatelessWidget {
  const TempoSlider({
    super.key,
    required this.bpm,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int bpm;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Slider(
      value: bpm.toDouble(),
      min: min.toDouble(),
      max: max.toDouble(),
      divisions: max - min,
      label: '$bpm',
      onChanged: (value) => onChanged(value.round()),
    );
  }
}

/// The five tempos both machines offer as chips.
const List<int> tempoPresets = [60, 80, 100, 120, 160];

/// The preset chips, with an optional widget sitting beside them.
class TempoPresetChips extends StatelessWidget {
  const TempoPresetChips({
    super.key,
    required this.bpm,
    required this.onSelect,
    this.trailing,
  });

  final int bpm;
  final ValueChanged<int> onSelect;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final preset in tempoPresets)
          ChoiceChip(
            label: Text('$preset'),
            selected: bpm == preset,
            onSelected: (_) => onSelect(preset),
          ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}
