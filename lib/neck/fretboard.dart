import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/notes.dart';
import 'fretboard_painter.dart';
import 'neck_geometry.dart';

/// The scrollable neck board. Tapping anywhere resolves to the string and
/// fret under the finger.
class Fretboard extends StatelessWidget {
  final Tuning tuning;
  final int fretsShown;
  final bool showNotes;
  final bool showDots;
  final NeckCell? selected;
  final Set<int> scaleClasses;
  final int? scaleRoot;
  final ValueChanged<NeckCell> onTapCell;

  /// How much bigger than the space on screen the board is drawn. One number
  /// for the whole board, so the frets, the dots and the names grow together.
  final double zoom;

  const Fretboard({
    super.key,
    required this.tuning,
    required this.fretsShown,
    required this.showNotes,
    required this.showDots,
    required this.selected,
    required this.scaleClasses,
    required this.scaleRoot,
    required this.onTapCell,
    this.zoom = 1,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = fretsShown + 1;
        // Measured before the zoom: the zoom is what the reader asked for, not
        // what the window happens to offer.
        final width = math.max(
          constraints.maxWidth,
          labelWidth + columns * minCellWidth,
        );
        final cellWidth = (width - labelWidth) / columns;
        final height = numbersHeight * 2 + rowHeight * 6;

        // Twenty-four frets never fit a phone, so the board keeps its
        // readable cell width and the reader scrolls to the high notes.
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width * zoom,
            child: GestureDetector(
              key: const Key('fretboard'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) =>
                  _tap(details.localPosition, columns, cellWidth),
              child: CustomPaint(
                size: Size(width * zoom, height * zoom),
                painter: FretboardPainter(
                  tuning: tuning,
                  columns: columns,
                  fretsShown: fretsShown,
                  cellWidth: cellWidth,
                  zoom: zoom,
                  showNotes: showNotes,
                  showDots: showDots,
                  selected: selected,
                  scaleClasses: scaleClasses,
                  scaleRoot: scaleRoot,
                  colors: Theme.of(context).colorScheme,
                  stringLabel: (number) =>
                      L.f(context, 'str {n}', {'n': '$number'}),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _tap(Offset at, int columns, double cellWidth) {
    final x = at.dx / zoom;
    final y = at.dy / zoom;
    final col = ((x - labelWidth) / cellWidth).floor();
    final row = ((y - numbersHeight) / rowHeight).floor();
    if (col < 0 || col >= columns || row < 0 || row >= 6) return;
    // The lowest string is drawn last, so the top row is the thin one.
    onTapCell(NeckCell(5 - row, col));
  }
}
