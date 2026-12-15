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
    final lineColor = colors.onSurface.withValues(alpha: 0.45);
    final stringPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.4;
    final fretPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.4;
    final nutPaint = Paint()
      ..color = colors.onSurface
      ..strokeWidth = 5;

    for (var s = 0; s < 6; s++) {
      final y = stringY(s);
      canvas.drawLine(
        Offset(labelWidth, y),
        Offset(size.width - 4, y),
        stringPaint,
      );
    }

    for (var c = 0; c < columns; c++) {
      final x = labelWidth + c * cellWidth;
      canvas.drawLine(
        Offset(x, boardTop + rowHeight * 0.5),
        Offset(x, boardBottom - rowHeight * 0.5),
        c == 0 ? nutPaint : fretPaint,
      );
    }

    _inlays(canvas);
    _fretNumbers(canvas, boardTop, boardBottom);

    final dot = math.min(11.0, cellWidth * 0.36);
    final bigDot = math.min(13.0, cellWidth * 0.42);
    final scaleDot = math.min(11.5, cellWidth * 0.38);
    final openDot = math.min(5.0, cellWidth * 0.17);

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
        final centerX = columnX(c, cellWidth);
        final isSelected =
            selected != null &&
            selected!.stringIndex == s &&
            selected!.fret == c;
        final inScale = scaleClasses.contains(midi % 12);
        final isRoot = inScale && scaleRoot == midi % 12;
        final dimmed = scaleRoot != null && !inScale;

        canvas.drawCircle(
          Offset(centerX, y),
          c == 0
              ? openDot
              : isSelected || isRoot
              ? bigDot
              : inScale
              ? scaleDot
              : dimmed
              ? 4.5
              : dot,
          Paint()
            ..color = isSelected || isRoot
                ? colors.primary
                : inScale
                ? colors.tertiary
                : colors.surfaceContainerHighest.withValues(
                    alpha: dimmed ? 0.35 : 1,
                  ),
        );

        if (c > 0 && (showNotes || inScale)) {
          _label(
            canvas,
            PitchNames.of(midi),
            Offset(centerX, y),
            color: isSelected || isRoot
                ? colors.onPrimary
                : inScale
                ? colors.onTertiary
                : dimmed
                ? colors.onSurface.withValues(alpha: 0.3)
                : colors.onSurface,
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
