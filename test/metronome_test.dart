import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/metronome/metronome_screen.dart';

import 'helpers.dart';

void main() {
  group('metronome controls', () {
    testWidgets('tempo, bar length and click are all the player\'s', (
      tester,
    ) async {
      await openSection(tester, 'METRONOME');

      expect(inScreen(MetronomeScreen, find.text('90')), findsOneWidget);

      // A preset rewrites the big readout.
      await tester.tap(inScreen(MetronomeScreen, find.text('120')));
      await tester.pumpAndSettle();
      expect(inScreen(MetronomeScreen, find.text('120')), findsNWidgets(2));

      await tester.tap(inScreen(MetronomeScreen, find.text('3')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(
              find.ancestor(
                of: inScreen(MetronomeScreen, find.text('3')),
                matching: find.byType(ChoiceChip),
              ),
            )
            .selected,
        isTrue,
      );

      await tester.tap(inScreen(MetronomeScreen, find.text('2 bars')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(
              find.ancestor(
                of: inScreen(MetronomeScreen, find.text('2 bars')),
                matching: find.byType(ChoiceChip),
              ),
            )
            .selected,
        isTrue,
      );

      // Every click voice comes with a sentence saying what it sounds like.
      expect(
        inScreen(
          MetronomeScreen,
          find.text('A short wood block tick, the classic metronome sound.'),
        ),
        findsOneWidget,
      );

      await tester.tap(inScreen(MetronomeScreen, find.text('Cymbal')));
      await tester.pumpAndSettle();

      expect(
        inScreen(
          MetronomeScreen,
          find.text('A ride cymbal: the ping rings on past the beat.'),
        ),
        findsOneWidget,
      );
      expect(
        inScreen(MetronomeScreen, find.text('Hear this sound')),
        findsOneWidget,
      );
    });
  });

  group('metronome accent on beat one', () {
    testWidgets('beat one is stressed until the player says otherwise', (
      tester,
    ) async {
      await openSection(tester, 'METRONOME');
      final stress = inScreen(MetronomeScreen, find.byType(Switch));

      expect(tester.widget<Switch>(stress).value, isTrue);
      expect(
        inScreen(
          MetronomeScreen,
          find.text(
            'Beat one sounds louder and a touch higher, so the bar counts '
            'itself.',
          ),
        ),
        findsOneWidget,
      );

      await tester.tap(stress);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(stress).value, isFalse);
      expect(
        inScreen(MetronomeScreen, find.text('Every beat sounds the same.')),
        findsOneWidget,
      );

      // The count itself does not care what beat one sounds like.
      await tester.tap(inScreen(MetronomeScreen, find.text('1 bar')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(MetronomeScreen, find.text('Start')));
      await tester.pump();

      expect(inScreen(MetronomeScreen, find.text('Stop')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3000));
      await tester.pumpAndSettle();

      expect(inScreen(MetronomeScreen, find.text('Start')), findsOneWidget);
    });
  });

  group('metronome start and stop', () {
    testWidgets('start counts the beats and stop silences the click', (
      tester,
    ) async {
      await openSection(tester, 'METRONOME');

      // Two bars of four at 120 is eight beats, then the player stops itself.
      await tester.tap(inScreen(MetronomeScreen, find.text('120')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(MetronomeScreen, find.text('2 bars')));
      await tester.pumpAndSettle();

      await tester.tap(inScreen(MetronomeScreen, find.text('Start')));
      await tester.pump();

      expect(inScreen(MetronomeScreen, find.text('Stop')), findsOneWidget);

      // Halfway: eight beats at 120 need four seconds, so it is still going.
      await tester.pump(const Duration(milliseconds: 2500));
      expect(inScreen(MetronomeScreen, find.text('Stop')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(inScreen(MetronomeScreen, find.text('Start')), findsOneWidget);
    });
  });
}
