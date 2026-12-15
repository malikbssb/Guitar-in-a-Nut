import 'package:flutter/material.dart';

import '../audio/click_voice.dart';
import '../l10n/strings.dart';
import 'drum_patterns.dart';

/// The lanes down the left, the steps across, and the beat every fourth cell.
class DrumGrid extends StatelessWidget {
  /// Wide enough that even 'Semi-closed Hi-hat' keeps to one line.
  static const double labelWidth = 120;
  static const double cellHeight = 30;
  static const double rowGap = 4;

  /// Below this a cell is too small for a thumb, so the steps scroll sideways
  /// instead of shrinking further. The lane names stay put on the left.
  static const double minCellWidth = 40;

  final Map<ClickVoice, Set<int>> hits;
  final int current;
  final void Function(ClickVoice lane, int step) onTapCell;

  const DrumGrid({
    super.key,
    required this.hits,
    required this.current,
    required this.onTapCell,
  });

  /// The steps of one lane, wide enough to tap and scrolling when they are not.
  Widget _lane(
    BuildContext context,
    ClickVoice lane,
    ColorScheme scheme,
    double cell,
  ) {
    return Row(
      children: [
        for (var step = 0; step < drumSteps; step++)
          SizedBox(
            width: cell,
            child: Padding(
              padding: EdgeInsets.only(left: 2, right: step % 4 == 3 ? 6 : 2),
              child: _Cell(
                key: Key('drum-${lane.name}-$step'),
                on: hits[lane]!.contains(step),
                beat: step % 4 == 0,
                playing: step == current,
                color: scheme.primary,
                dim: scheme.surfaceContainerHighest,
                onTap: () => onTapCell(lane, step),
              ),
            ),
          ),
      ],
    );
  }

  /// The lane names, held to the same row height as the cells beside them.
  Widget _laneNames(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;

    return Column(
      children: [
        for (final lane in drumLanes)
          SizedBox(
            width: labelWidth,
            height: cellHeight + rowGap,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(L.t(context, lane.label), style: style),
            ),
          ),
      ],
    );
  }

  Widget _steps(BuildContext context, double room, double cell) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: room,
      height: drumLanes.length * (cellHeight + rowGap),
      child: SingleChildScrollView(
        key: const Key('drum-steps'),
        scrollDirection: Axis.horizontal,
        child: Column(
          children: [
            for (final lane in drumLanes)
              Padding(
                padding: const EdgeInsets.only(bottom: rowGap),
                child: _lane(context, lane, scheme, cell),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - labelWidth;
        final perStep = room / drumSteps;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _laneNames(context),
            _steps(
              context,
              room,
              perStep < minCellWidth ? minCellWidth : perStep,
            ),
          ],
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  final bool on;
  final bool beat;
  final bool playing;
  final Color color;
  final Color dim;
  final VoidCallback onTap;

  const _Cell({
    super.key,
    required this.on,
    required this.beat,
    required this.playing,
    required this.color,
    required this.dim,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        height: DrumGrid.cellHeight,
        decoration: BoxDecoration(
          // The beat cells keep their full colour and the three steps after
          // them fade back, so the eye reads the grid four cells at a time.
          color: on
              ? color
              : playing
              ? color.withValues(alpha: 0.22)
              : beat
              ? dim
              : dim.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: playing
                ? scheme.onSurface
                : color.withValues(alpha: on ? 0.5 : 0.16),
            width: playing ? 2 : 1,
          ),
        ),
      ),
    );
  }
}
