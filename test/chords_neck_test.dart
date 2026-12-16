import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/chords/chords_screen.dart';
import 'package:projet_ecole/neck/neck_screen.dart';
import 'package:projet_ecole/tuner/tuner_screen.dart';
import 'package:projet_ecole/widgets/chord_diagram.dart';

import 'helpers.dart';

/// Straight to the chords page, which is where a shape is read up close.
Future<void> openChords(WidgetTester tester) async {
  await pumpApp(tester);
  await skipToTools(tester);
  await openRail(tester);
  await tester.tap(find.text('CHORDS / SCALES'));
  await tester.pumpAndSettle();
}

/// Tap one cell of the board. The thin string (1) is drawn on top and the
/// low E (6) at the bottom, under a 20 px strip of fret numbers. [zoom] is
/// the board's own scale, which multiplies every one of those units.
Future<void> fretTap(
  WidgetTester tester, {
  required int string,
  required int fret,
  required int frets,
  double zoom = 1,
}) async {
  final board = find.byKey(const Key('fretboard'));
  final origin = tester.getTopLeft(board);
  final cellWidth = (tester.getSize(board).width - 46 * zoom) / (frets + 1);
  await tester.tapAt(
    origin +
        Offset(
          46 * zoom + cellWidth * (fret + 0.5),
          (20 + 40 * (string - 0.5)) * zoom,
        ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('chords and neck: the chords page', () {
    testWidgets('a shape spells itself out when tapped', (tester) async {
      await openChords(tester);

      expect(find.text('Chords, sorted by key'), findsOneWidget);
      expect(find.text('Key of C major / A minor'), findsOneWidget);
      expect(inScreen(ChordsScreen, find.byType(ChordDiagram)), findsWidgets);

      // The C group leads the page, and C is its home chord.
      await tester.tap(inScreen(ChordsScreen, find.byType(ChordDiagram)).first);
      await tester.pumpAndSettle();

      await scrollIn(tester, ChordsScreen, find.text('C - C E G C E'));
      expect(
        find.textContaining('Frets, string 6 to 1: x - 3 - 2 - 0 - 1 - 0'),
        findsOneWidget,
      );

      await scrollIn(
        tester,
        ChordsScreen,
        find.textContaining('In Key of C major / A minor it is the I.'),
      );
      expect(
        find.textContaining('In Key of G major / E minor it is the IV.'),
        findsOneWidget,
      );

      // The page keeps going: the last group is the power chords, and their
      // detail says which key family they came from.
      await scrollIn(
        tester,
        ChordsScreen,
        find.text('Power chords: root and 5th'),
      );
      await tester.tap(inScreen(ChordsScreen, find.byType(ChordDiagram)).last);
      await tester.pumpAndSettle();

      await scrollIn(tester, ChordsScreen, find.text('G5 - G D G'));
      expect(
        find.textContaining('In Power chords: root and 5th it is the G.'),
        findsOneWidget,
      );
    });

    testWidgets('a chosen chord loads its string notes onto the tuner', (
      tester,
    ) async {
      await openChords(tester);

      // C leads the first group: x - 3 - 2 - 0 - 1 - 0.
      await tester.tap(inScreen(ChordsScreen, find.byType(ChordDiagram)).first);
      await tester.pumpAndSettle();

      await scrollIn(tester, ChordsScreen, find.text('Check it on the tuner'));
      await tester.tap(find.text('Check it on the tuner'));
      await tester.pumpAndSettle();

      expect(inScreen(TunerScreen, find.text('(C)')), findsOneWidget);
      expect(inScreen(TunerScreen, find.text('x')), findsOneWidget);
      expect(inScreen(TunerScreen, find.text('G')), findsWidgets);
    });
  });

  group('chords and neck: the fretboard', () {
    testWidgets('tapping the neck gives the note, its 5th and its octave', (
      tester,
    ) async {
      await pumpApp(tester);
      await skipToTools(tester);
      await openRail(tester);
      await tester.tap(find.text('NECK'));
      await tester.pumpAndSettle();

      final board = find.byKey(const Key('fretboard'));
      final origin = tester.getTopLeft(board);
      // 13 columns (open string plus 12 frets) after a 46 px label gutter,
      // and a 20 px strip of fret numbers above the first row.
      final cellWidth = (tester.getSize(board).width - 46) / 13;
      // Bottom row is the lowest string: 6th string, fret 2.
      await tester.tapAt(origin + Offset(46 + cellWidth * 2.5, 20 + 40 * 5.5));
      await tester.pumpAndSettle();

      expect(find.text('String 6 - fret 2'), findsOneWidget);
      expect(find.textContaining('F#2 - 92.5 Hz'), findsOneWidget);
      expect(
        find.textContaining('Its 5th is C# and its octave is F#3'),
        findsOneWidget,
      );

      // Top row is the thin string, so the map reads the way the guitar does.
      await tester.tapAt(origin + Offset(46 + cellWidth * 2.5, 20 + 40 * 0.5));
      await tester.pumpAndSettle();

      expect(find.text('String 1 - fret 2'), findsOneWidget);
      expect(find.textContaining('F#4 - 370.0 Hz'), findsOneWidget);
    });
  });

  group('chords and neck: the scales', () {
    testWidgets('the scale switch lights the notes of one scale', (
      tester,
    ) async {
      await openSection(tester, 'NECK');

      expect(inScreen(NeckScreen, find.text('root note')), findsNothing);

      await tester.tap(inScreen(NeckScreen, find.byType(Switch)).last);
      await tester.pumpAndSettle();

      expect(inScreen(NeckScreen, find.text('root note')), findsOneWidget);
      expect(
        inScreen(
          NeckScreen,
          find.textContaining('Minor pentatonic on E3: E G A B D E'),
        ),
        findsOneWidget,
      );

      // A different root has to rewrite every lit cell.
      await tester.tap(inScreen(NeckScreen, find.text('A#')).last);
      await tester.pumpAndSettle();

      expect(
        inScreen(
          NeckScreen,
          find.textContaining('Minor pentatonic on A#3: A# C# D# F G# A#'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a scale heard on the chords page can be opened on the neck', (
      tester,
    ) async {
      await openSection(tester, 'CHORDS / SCALES');

      await scrollIn(tester, ChordsScreen, find.text('Scales and modes'));
      await tester.tap(inScreen(ChordsScreen, find.text('Blues')));
      await tester.pumpAndSettle();

      await scrollIn(
        tester,
        ChordsScreen,
        find.text('Light it up on the neck'),
      );
      await tester.tap(
        inScreen(ChordsScreen, find.text('Light it up on the neck')),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(
          NeckScreen,
          find.textContaining('Blues on E3: E G A A# B D E'),
        ),
        findsOneWidget,
      );
    });
  });

  group('neck display options: the fret count', () {
    testWidgets('the board stretches to 24 frets and folds back', (
      tester,
    ) async {
      await openSection(tester, 'NECK');

      expect(inScreen(NeckScreen, find.text('24 frets')), findsOneWidget);
      expect(
        inScreen(NeckScreen, find.textContaining('up to fret 12')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('frets-switch')));
      await tester.pumpAndSettle();

      expect(
        inScreen(NeckScreen, find.textContaining('up to fret 24')),
        findsOneWidget,
      );

      // Fret 14 of the low string is on the board now: F#3.
      await fretTap(tester, string: 6, fret: 14, frets: 24);
      expect(
        inScreen(NeckScreen, find.text('String 6 - fret 14')),
        findsOneWidget,
      );
      expect(
        inScreen(NeckScreen, find.textContaining('F#3 - 185.0 Hz')),
        findsOneWidget,
      );

      // Folding back drops the selection along with the extra frets.
      await tester.tap(find.byKey(const Key('frets-switch')));
      await tester.pumpAndSettle();

      expect(
        inScreen(NeckScreen, find.textContaining('up to fret 12')),
        findsOneWidget,
      );
      expect(
        inScreen(NeckScreen, find.text('String 6 - fret 14')),
        findsNothing,
      );
    });
  });

  group('neck display options: dots and zoom', () {
    testWidgets('the inlay dots can be switched off', (tester) async {
      await openSection(tester, 'NECK');

      final dots = find.byKey(const Key('dots-switch'));
      expect(tester.widget<Switch>(dots).value, isTrue);

      await tester.tap(dots);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(dots).value, isFalse);
      // The board keeps answering taps without its inlays.
      await fretTap(tester, string: 1, fret: 2, frets: 12);
      expect(
        inScreen(NeckScreen, find.text('String 1 - fret 2')),
        findsOneWidget,
      );
    });

    testWidgets('zoom doubles the board and the taps follow it', (
      tester,
    ) async {
      await openSection(tester, 'NECK');

      final board = find.byKey(const Key('fretboard'));
      final plain = tester.getSize(board);

      await tester.tap(find.byKey(const Key('zoom-switch')));
      await tester.pumpAndSettle();

      expect(tester.getSize(board).width, plain.width * 2);
      expect(tester.getSize(board).height, plain.height * 2);

      // A fret is twice as far along now, and the tap still lands on it.
      await fretTap(tester, string: 1, fret: 3, frets: 12, zoom: 2);
      expect(
        inScreen(NeckScreen, find.text('String 1 - fret 3')),
        findsOneWidget,
      );
    });
  });
}
