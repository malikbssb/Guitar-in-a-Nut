import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';

import 'drum_machine_harness.dart';
import 'helpers.dart';

void main() {
  group('drum machine bar strip', () {
    testWidgets('a new bar is empty and only it changes', (tester) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;

      // The page ships with the one bar the rock beat fills.
      expect(barCard(0), findsOneWidget);
      expect(barCard(1), findsNothing);
      expect(barSteps(tester, 0), 5);

      await tester.tap(inScreen(DrumMachineScreen, find.text('Add bar')));
      await tester.pumpAndSettle();

      expect(barCard(1), findsOneWidget);
      // The new bar is the one being written, so the grid under it is empty
      // while the first card keeps its five steps of rock beat.
      expect(litCells(tester, scheme.primary), 0);
      expect(barSteps(tester, 1), 0);
      expect(barSteps(tester, 0), 5);

      await tester.tap(cell(ClickVoice.tom, 3));
      await tester.pumpAndSettle();

      expect(barSteps(tester, 1), 1);
      expect(barSteps(tester, 0), 5);
      expect(litCells(tester, scheme.primary), 1);
    });

    testWidgets('Copy bar repeats the written one and the cards switch', (
      tester,
    ) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;

      await tester.tap(inScreen(DrumMachineScreen, find.text('Copy bar')));
      await tester.pumpAndSettle();

      // The copy lands selected, so the grid still holds the eight rock cells.
      expect(barSteps(tester, 1), 5);
      expect(litCells(tester, scheme.primary), 8);

      // Editing the copy does not reach back into the bar it came from.
      await tester.tap(cell(ClickVoice.tom, 3));
      await tester.pumpAndSettle();

      expect(barSteps(tester, 1), 6);
      expect(barSteps(tester, 0), 5);

      await tester.tap(barCard(0));
      await tester.pumpAndSettle();

      expect(litCells(tester, scheme.primary), 8);
      expect(cellColor(tester, ClickVoice.tom, 3), isNot(scheme.primary));
    });

    testWidgets('the last bar cannot be deleted, and the other survives', (
      tester,
    ) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;

      // One bar is the whole song, so there is nothing to throw away yet.
      expect(
        inScreen(DrumMachineScreen, find.text('Delete bar')),
        findsNothing,
      );

      await tester.tap(inScreen(DrumMachineScreen, find.text('Add bar')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(DrumMachineScreen, find.text('Delete bar')));
      await tester.pumpAndSettle();

      expect(barCard(1), findsNothing);
      expect(
        inScreen(DrumMachineScreen, find.text('Delete bar')),
        findsNothing,
      );
      // Back on the first bar, which the detour left untouched.
      expect(litCells(tester, scheme.primary), 8);
    });
  });

  group('drum machine song playback', () {
    testWidgets('play runs one bar and then the next', (tester) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;
      final dim = scheme.surfaceContainerHighest;

      await tester.tap(inScreen(DrumMachineScreen, find.text('Add bar')));
      await tester.pumpAndSettle();

      // The grid is showing bar 2, the empty one, while bar 1 plays.
      await tester.tap(inScreen(DrumMachineScreen, find.byTooltip('Slower')));
      await tester.pumpAndSettle();
      await tester.tap(
        inScreen(DrumMachineScreen, find.byKey(const Key('run-song'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(barIsSounding(tester, 0), isTrue);
      expect(barIsSounding(tester, 1), isFalse);
      expect(playheadInGrid(tester, scheme.primary), isFalse);
      expect(cellColor(tester, ClickVoice.tom, 0), dim);

      // A bar of steps at 95 BPM is about two and a half seconds, so the
      // playhead has moved on to the bar the grid is showing.
      await tester.pump(const Duration(milliseconds: 2700));

      expect(barIsSounding(tester, 0), isFalse);
      expect(barIsSounding(tester, 1), isTrue);
      expect(playheadInGrid(tester, scheme.primary), isTrue);

      await tester.tap(inScreen(DrumMachineScreen, find.text('Stop')));
      await tester.pumpAndSettle();

      expect(barIsSounding(tester, 0), isFalse);
      expect(barIsSounding(tester, 1), isFalse);
    });

    testWidgets('Play loops only the bar being written', (tester) async {
      await openSection(tester, 'DRUM MACHINE');

      // The bar loop rides with the tempo, the full set with the bars.
      expect(
        tester
            .getTopLeft(
              inScreen(DrumMachineScreen, find.byKey(const Key('run-bar'))),
            )
            .dy,
        lessThan(
          tester
              .getTopLeft(
                inScreen(DrumMachineScreen, find.byKey(const Key('run-song'))),
              )
              .dy,
        ),
      );
      expect(inScreen(DrumMachineScreen, find.text('Play')), findsOneWidget);

      await tester.tap(inScreen(DrumMachineScreen, find.text('Add bar')));
      await tester.pumpAndSettle();

      // Bar 2 is the empty one the grid shows, so the loop runs on silence
      // while the first bar keeps its rocks unplayed.
      await tester.tap(
        inScreen(DrumMachineScreen, find.byKey(const Key('run-bar'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(barIsSounding(tester, 1), isTrue);
      expect(barIsSounding(tester, 0), isFalse);

      // Picking another card moves the loop, with no second button press.
      await tester.tap(barCard(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(barIsSounding(tester, 0), isTrue);
      expect(barIsSounding(tester, 1), isFalse);

      await tester.tap(inScreen(DrumMachineScreen, find.text('Stop')));
      await tester.pumpAndSettle();

      expect(barIsSounding(tester, 0), isFalse);
    });
  });
}
