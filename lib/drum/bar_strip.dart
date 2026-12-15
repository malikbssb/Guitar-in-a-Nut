import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'drum_patterns.dart';

/// The song as a row of cards: the bar being written is outlined, and the one
/// the playhead has reached lights up step by step.
class BarStrip extends StatelessWidget {
  static const double cellWidth = 5;
  static const double cellGap = 2;

  final List<DrumBar> bars;
  final int writing;
  final int sounding;
  final int stepInBar;
  final ValueChanged<int> onSelect;

  const BarStrip({
    super.key,
    required this.bars,
    required this.writing,
    required this.sounding,
    required this.stepInBar,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('drum-bars'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < bars.length; index++)
            Padding(
              padding: EdgeInsets.only(right: index + 1 == bars.length ? 0 : 8),
              child: _BarCard(
                key: Key('bar-card-$index'),
                index: index,
                bar: bars[index],
                title: '${L.t(context, 'Bar')} ${index + 1}',
                selected: index == writing,
                sounding: index == sounding,
                current: index == sounding ? stepInBar : -1,
                onTap: () => onSelect(index),
              ),
            ),
        ],
      ),
    );
  }
}

/// A bar at a glance: the map under the number is one cell per step, and a
/// cell is as bright as there are drums on that step.
class _BarCard extends StatelessWidget {
  static const double _cell = BarStrip.cellWidth;
  static const double _gap = BarStrip.cellGap;

  /// Sixteen cells at five points with a two-point gap between them.
  static double get _mapWidth => drumSteps * _cell + (drumSteps - 1) * _gap;

  final int index;
  final DrumBar bar;
  final String title;
  final bool selected;
  final bool sounding;
  final int current;
  final VoidCallback onTap;

  const _BarCard({
    super.key,
    required this.index,
    required this.bar,
    required this.title,
    required this.selected,
    required this.sounding,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.12)
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: sounding
                ? scheme.onSurface
                : scheme.primary.withValues(alpha: selected ? 0.8 : 0.18),
            width: sounding ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? scheme.primary : null,
                fontWeight: selected ? FontWeight.w700 : null,
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: _mapWidth,
              child: Row(
                spacing: _gap,
                children: [
                  for (var step = 0; step < drumSteps; step++)
                    Container(
                      key: Key('bar-$index-$step'),
                      width: _cell,
                      height: step % 4 == 0 ? 13 : 9,
                      decoration: BoxDecoration(
                        color: _stepColor(scheme, bar, step),
                        borderRadius: BorderRadius.circular(2),
                        // The step the song is on, marked without changing the
                        // width of the map.
                        border: step == current
                            ? Border.all(color: scheme.onSurface, width: 1.5)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Louder where more drums hit the same step.
  static Color _stepColor(ColorScheme scheme, DrumBar bar, int step) {
    final sounds = bar.soundsOn(step);
    if (sounds == 0) return scheme.onSurface.withValues(alpha: 0.08);
    return scheme.primary.withValues(
      alpha: switch (sounds) {
        1 => 0.45,
        2 => 0.7,
        _ => 1,
      },
    );
  }
}
