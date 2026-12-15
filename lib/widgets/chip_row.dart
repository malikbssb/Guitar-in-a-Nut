import 'package:flutter/material.dart';

/// One row of choice chips, wrapping when the screen is narrow. The caller
/// passes labels already translated and indexes rather than values, so the
/// same widget serves tempos, bar lengths, runs and click voices alike.
class ChipRow extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelect,
    this.alignment = WrapAlignment.start,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: alignment,
      children: [
        for (var i = 0; i < labels.length; i++)
          ChoiceChip(
            label: Text(labels[i]),
            selected: i == selectedIndex,
            onSelected: (_) => onSelect(i),
          ),
      ],
    );
  }
}
