import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/chords/chords_screen.dart';
import 'package:projet_ecole/learn/learn_screen.dart';
import 'package:projet_ecole/learn/lessons.dart';
import 'package:projet_ecole/models/notes.dart';

import 'helpers.dart';

void main() {
  group('scales on the chords screen', () {
    testWidgets('a scale shows its fret pattern and can be heard', (
      tester,
    ) async {
      await openSection(tester, 'CHORDS / SCALES');

      await scrollIn(tester, ChordsScreen, find.text('Scales and modes'));
      expect(
        inScreen(ChordsScreen, find.text('Scales and modes')),
        findsOneWidget,
      );

      // The heading repeats the selected name, so tap the chip itself.
      await tester.tap(
        inScreen(
          ChordsScreen,
          find.widgetWithText(ChoiceChip, 'Minor pentatonic'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(
          ChordsScreen,
          find.textContaining('Frets between the degrees: 3 - 2 - 2 - 3 - 2'),
        ),
        findsOneWidget,
      );

      await scrollIn(tester, ChordsScreen, find.text('Hear the scale'));
      await tester.tap(inScreen(ChordsScreen, find.text('Hear the scale')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the scale card says whether it is a scale or a mode', (
      tester,
    ) async {
      await openSection(tester, 'CHORDS / SCALES');
      await scrollIn(
        tester,
        ChordsScreen,
        find.text('Is it a scale or a mode?'),
      );
      await tester.tap(
        inScreen(ChordsScreen, find.text('Is it a scale or a mode?')),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(ChordsScreen, find.textContaining('A mode is one specific')),
        findsOneWidget,
      );
      await scrollIn(
        tester,
        ChordsScreen,
        find.textContaining('6.  A  -  Natural minor'),
      );
      expect(
        inScreen(ChordsScreen, find.textContaining('6.  A  -  Natural minor')),
        findsOneWidget,
      );
    });
  });

  group('modes on the chords screen', () {
    testWidgets('a mode names its parent and a new root rewrites the notes', (
      tester,
    ) async {
      await openSection(tester, 'CHORDS / SCALES');
      await scrollIn(tester, ChordsScreen, find.text('Root note'));

      // The card demos from E3, and E Dorian is the notes of D major.
      await tester.tap(inScreen(ChordsScreen, find.text('Dorian')));
      await tester.pumpAndSettle();
      await scrollIn(
        tester,
        ChordsScreen,
        find.textContaining('Same notes as Major on D'),
      );
      expect(
        inScreen(ChordsScreen, find.textContaining('Same notes as Major on D')),
        findsOneWidget,
      );

      await scrollIn(tester, ChordsScreen, find.text('Root note'));
      await tester.tap(inScreen(ChordsScreen, find.text('B')).last);
      await tester.pumpAndSettle();
      await scrollIn(tester, ChordsScreen, find.textContaining('Dorian on B:'));
      expect(
        inScreen(
          ChordsScreen,
          find.textContaining('Dorian on B: B3 C#4 D4 E4 F#4 G#4 A4 B4'),
        ),
        findsOneWidget,
      );
    });
  });

  group('the learn tab', () {
    testWidgets('the learn tab opens a lesson and its sound buttons', (
      tester,
    ) async {
      await openSection(tester, 'LEARN');

      expect(
        inScreen(LearnScreen, find.text('What is a chord?')),
        findsOneWidget,
      );
      expect(
        inScreen(LearnScreen, find.text('What are time signatures?')),
        findsOneWidget,
      );

      await tester.tap(inScreen(LearnScreen, find.text('What is a chord?')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('three or more notes ringing together'),
        findsOneWidget,
      );

      await tester.tap(inScreen(LearnScreen, find.text('Hear E major')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(inScreen(LearnScreen, find.byIcon(Icons.arrow_back)));
      await tester.pumpAndSettle();
      expect(
        inScreen(LearnScreen, find.text('What is a scale?')),
        findsOneWidget,
      );
    });

    testWidgets('the first lesson is the interactive notes page', (
      tester,
    ) async {
      await openSection(tester, 'LEARN');

      await tester.tap(
        inScreen(LearnScreen, find.text('The four beginner questions')),
      );
      await tester.pumpAndSettle();

      expect(find.text('How do I tune?'), findsOneWidget);
      expect(find.text('How many notes are there?'), findsOneWidget);
    });

    test('the from-scratch plan is the last lesson of LEARN', () {
      final lessons = learnLessons(
        tuning: tunings.first,
        onOpenTuner: () {},
        onOpenChords: () {},
        onOpenNeck: () {},
        onOpenQuiz: () {},
        onOpenEarTraining: () {},
        onOpenMetronome: () {},
        onOpenLesson: (_) {},
      );

      expect(roadmapLessonIndex, lessons.length - 1);
      expect(
        lessons[roadmapLessonIndex].title,
        'I want to become a guitarist from scratch, what do I do?',
      );
    });
  });
}
