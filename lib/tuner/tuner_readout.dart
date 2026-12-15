import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/notes.dart';

/// How far the plucked note sits from what it should be.
class TunerReadout {
  final bool hasPitch;
  final String letter;
  final double distance; // semitones, negative means the note is flat
  final int arrows;

  const TunerReadout({
    required this.hasPitch,
    required this.letter,
    required this.distance,
    required this.arrows,
  });

  bool get inTune => hasPitch && distance.abs() < 0.04;
  bool get isFlat => distance < 0;

  static const TunerReadout silent = TunerReadout(
    hasPitch: false,
    letter: '-',
    distance: 0,
    arrows: 0,
  );

  /// The target closest to [exactMidi] (a fractional MIDI number) and how far
  /// the pitch sits from it. Inside forty cents the arrows stay off.
  static TunerReadout closestTo(double exactMidi, List<int> targets) {
    var best = targets.first;
    for (final midi in targets) {
      if ((midi - exactMidi).abs() < (best - exactMidi).abs()) best = midi;
    }
    final distance = exactMidi - best;

    return TunerReadout(
      hasPitch: true,
      letter: PitchNames.of(exactMidi.round()),
      distance: distance,
      arrows: distance.abs() < 0.04
          ? 0
          : math.min(4, math.max(1, distance.abs().ceil())),
    );
  }
}

/// The readout of a clip-on tuner: a "b" and a "#" at the two ends, the note in
/// the middle, and the arrows of the side you sit on pointing back towards the
/// centre. Flat lights the left hand side and the arrows say "raise it"; sharp
/// lights the right hand side and they say "let it down".
class TunerArrows extends StatelessWidget {
  final TunerReadout readout;

  const TunerArrows({super.key, required this.readout});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = !readout.hasPitch
        ? scheme.onSurfaceVariant
        : readout.inTune
        ? const Color(0xFF3FC98A)
        : const Color(0xFFFF5C5C);
    final count = readout.arrows;
    final showNote = readout.hasPitch;

    Widget chevrons(bool pointRight) {
      if (count == 0) return const SizedBox(width: 30);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Icon(
              pointRight
                  ? Icons.keyboard_arrow_right
                  : Icons.keyboard_arrow_left,
              size: 56,
              color: color,
            ),
        ],
      );
    }

    Widget marker(String glyph, {required bool lit}) {
      return Text(
        glyph,
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: lit ? color : scheme.onSurfaceVariant.withValues(alpha: 0.45),
        ),
      );
    }

    return SizedBox(
      height: 132,
      // Four chevrons next to a 108 pt letter is wider than a phone, so the
      // whole readout scales down instead of overflowing.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            marker('b', lit: showNote && readout.isFlat),
            const SizedBox(width: 6),
            if (readout.isFlat) chevrons(true) else const SizedBox(width: 30),
            SizedBox(
              width: 120,
              child: showNote
                  ? Text(
                      readout.letter,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 108,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    )
                  : Icon(Icons.music_note, size: 72, color: color),
            ),
            if (!readout.isFlat) chevrons(false) else const SizedBox(width: 30),
            const SizedBox(width: 6),
            marker('#', lit: showNote && !readout.isFlat),
          ],
        ),
      ),
    );
  }
}
