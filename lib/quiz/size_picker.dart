import 'package:flutter/material.dart';

import '../widgets/chip_row.dart';

/// The round-length chip row both quizzes offer. The caller translates the
/// label so the string stays visible to the i18n sweep.
class SizePicker extends StatelessWidget {
  const SizePicker({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<int> values;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        ChipRow(
          labels: [for (final value in values) '$value'],
          selectedIndex: values.indexOf(selected),
          onSelect: (i) => onChanged(values[i]),
          alignment: WrapAlignment.center,
        ),
      ],
    );
  }
}
