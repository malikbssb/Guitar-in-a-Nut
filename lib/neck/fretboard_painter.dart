import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/notes.dart';
import 'neck_geometry.dart';

/// Draws the board: strings, frets, the nut, inlay dots, the numbers on both
/// edges and one dot per playable position.
class FretboardPainter extends CustomPainter {
  final Tuning tuning;
  final int columns;
  final int fretsShown;
  final double cellWidth;

  /// The board is drawn in its own units and scaled once here, so a zoomed
  /// neck is the same picture rather than a re-laid-out one.
  final double zoom;
  final bool showNotes;
  final bool showDots;
  final NeckCell? selected;
  final Set<int> scaleClasses;
  final int? scaleRoot;
  final ColorScheme colors;
  final String Function(int stringNumber) stringLabel;

  FretboardPainter({
    required this.tuning,
    required this.columns,
    required this.fretsShown,
    required this.cellWidth,
    this.zoom = 1,
    required this.showNotes,
    required this.showDots,
    required this.selected,
    required this.scaleClasses,
    required this.scaleRoot,
    required this.colors,
    required this.stringLabel,
  });

  @override
  void paint(Canvas canvas, Size painted) {
    canvas.scale(zoom);
    final size = Size(painted.width / zoom, painted.height / zoom);
    final boardTop = numbersHeight;
    final boardBottom = size.height - numbersHeight;

    _strings(canvas, size);
    _frets(canvas, boardTop, boardBottom);
    _inlays(canvas);
    _fretNumbers(canvas, boardTop, boardBottom);
    _positions(canvas);
  }

  /// The six open strings, drawn edge to edge.
  void _strings(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _lineColor
      ..strokeWidth = 1.4;

    for (var s = 0; s < 6; s++) {
      final y = stringY(s);
      canvas.drawLine(Offset(labelWidth, y), Offset(size.width - 4, y), paint);
    }
  }

  /// One vertical line per fret, the first one thick enough to read as a nut.
  void _frets(Canvas canvas, double boardTop, double boardBottom) {
    final fretPaint = Paint()
      ..color = _lineColor
      ..strokeWidth = 1.4;
    final nutPaint = Paint()
      ..color = colors.onSurface
      ..strokeWidth = 5;

    for (var c = 0; c < columns; c++) {
      final x = labelWidth + c * cellWidth;
      canvas.drawLine(
        Offset(x, boardTop + rowHeight * 0.5),
        Offset(x, boardBottom - rowHeight * 0.5),
        c == 0 ? nutPaint : fretPaint,
      );
    }
  }

  Color get _lineColor => colors.onSurface.withValues(alpha: 0.45);

  /// One dot, and its name, on every playable position.
  void _positions(Canvas canvas) {
    for (var s = 0; s < 6; s++) {
      final y = stringY(s);
      _label(
        canvas,
        stringLabel(stringNumbers[s]),
        Offset(labelWidth - 8, y),
        color: colors.onSurfaceVariant,
        fontSize: 11,
        alignRight: true,
      );

      for (var c = 0; c < columns; c++) {
        final midi = tuning.openMidis[s] + c;
        final state = _CellState.of(this, string: s, column: c, midi: midi);
        final centerX = columnX(c, cellWidth);

        canvas.drawCircle(
          Offset(centerX, y),
          state.radius(cellWidth),
          Paint()..color = state.dotColor(colors),
        );

        if (c > 0 && state.showName) {
          _label(
            canvas,
            PitchNames.of(midi),
            Offset(centerX, y),
            color: state.nameColor(colors),
            fontSize: 10,
          );
        }
      }
    }
  }

  /// Fret numbers on both sides of the board, so they stay readable while
  /// you follow a shape with your eye.
  void _fretNumbers(Canvas canvas, double boardTop, double boardBottom) {
    for (var c = 1; c < columns; c++) {
      for (final y in [
        boardTop - numbersHeight / 2,
        boardBottom + numbersHeight / 2,
      ]) {
        _label(
          canvas,
          '$c',
          Offset(columnX(c, cellWidth), y),
          color: colors.onSurfaceVariant,
          fontSize: 11,
        );
      }
    }
  }

  /// The dots a player uses to find their place without counting.
  void _inlays(Canvas canvas) {
    if (!showDots) return;
    final mid = numbersHeight + rowHeight * 3;
    final upper = numbersHeight + rowHeight * 2;
    final lower = numbersHeight + rowHeight * 4;
    final paint = Paint()..color = colors.onSurface.withValues(alpha: 0.22);

    for (var fret = 1; fret <= fretsShown; fret++) {
      if (singleDots.contains(fret)) {
        canvas.drawCircle(Offset(columnX(fret, cellWidth), mid), 4.5, paint);
      } else if (doubleDots.contains(fret)) {
        canvas.drawCircle(Offset(columnX(fret, cellWidth), upper), 4.5, paint);
        canvas.drawCircle(Offset(columnX(fret, cellWidth), lower), 4.5, paint);
      }
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset anchor, {
    required Color color,
    required double fontSize,
    bool alignRight = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        alignRight ? anchor.dx - painter.width : anchor.dx - painter.width / 2,
        anchor.dy - painter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(FretboardPainter oldDelegate) =>
      oldDelegate.tuning != tuning ||
      oldDelegate.showNotes != showNotes ||
      oldDelegate.showDots != showDots ||
      oldDelegate.selected != selected ||
      oldDelegate.cellWidth != cellWidth ||
      oldDelegate.zoom != zoom ||
      oldDelegate.fretsShown != fretsShown ||
      oldDelegate.scaleRoot != scaleRoot ||
      !setEquals(oldDelegate.scaleClasses, scaleClasses);
}

/// How one cell of the board looks, worked out once so the paint loops stay
/// short: a plain scale note, a root, the selected note, or a note the
/// highlighted scale leaves out.
class _CellState {
  final int column;
  final bool isSelected;
  final bool inScale;
  final bool isRoot;
  final bool dimmed;
  final bool showName;

  const _CellState({
    required this.column,
    required this.isSelected,
    required this.inScale,
    required this.isRoot,
    required this.dimmed,
    required this.showName,
  });

  factory _CellState.of(
    FretboardPainter board, {
    required int string,
    required int column,
    required int midi,
  }) {
    final isSelected =
        board.selected != null &&
        board.selected!.stringIndex == string &&
        board.selected!.fret == column;
    final inScale = board.scaleClasses.contains(midi % 12);

    return _CellState(
      column: column,
      isSelected: isSelected,
      inScale: inScale,
      isRoot: inScale && board.scaleRoot == midi % 12,
      dimmed: board.scaleRoot != null && !inScale,
      showName: board.showNotes || inScale,
    );
  }

  double radius(double cellWidth) {
    if (column == 0) return math.min(5.0, cellWidth * 0.17);
    if (isSelected || isRoot) return math.min(13.0, cellWidth * 0.42);
    if (inScale) return math.min(11.5, cellWidth * 0.38);
    if (dimmed) return 4.5;
    return math.min(11.0, cellWidth * 0.36);
  }

  Color dotColor(ColorScheme colors) {
    if (isSelected || isRoot) return colors.primary;
    if (inScale) return colors.tertiary;
    return colors.surfaceContainerHighest.withValues(alpha: dimmed ? 0.35 : 1);
  }

  Color nameColor(ColorScheme colors) {
    if (isSelected || isRoot) return colors.onPrimary;
    if (inScale) return colors.onTertiary;
    if (dimmed) return colors.onSurface.withValues(alpha: 0.3);
    return colors.onSurface;
  }
}
