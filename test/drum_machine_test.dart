import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';
import 'package:projet_ecole/main.dart';

import 'helpers.dart';

void main() {
  group('drum machine', () {
    Finder cell(ClickVoice lane, int step) =>
        inScreen(DrumMachineScreen, find.byKey(Key('drum-${lane.name}-$step')));

    Color cellColor(WidgetTester tester, ClickVoice lane, int step) {
      final box = tester
          .widget<AnimatedContainer>(
            find.descendant(
              of: cell(lane, step),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .decoration;
      return (box as BoxDecoration).color!;
    }

    /// How many cells across the whole grid are lit up as a hit.
    int litCells(WidgetTester tester, Color primary) {
      var lit = 0;
      for (final lane in drumLanes) {
        for (var step = 0; step < drumSteps; step++) {
          if (cellColor(tester, lane, step) == primary) lit++;
        }
      }
      return lit;
    }

    Finder barCard(int index) =>
        inScreen(DrumMachineScreen, find.byKey(Key('bar-card-$index')));

    /// The card whose bar the playhead has reached wears a heavier border.
    bool barIsSounding(WidgetTester tester, int index) {
      final box =
          tester
                  .widget<AnimatedContainer>(
                    find.descendant(
                      of: barCard(index),
                      matching: find.byType(AnimatedContainer),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      return box.border!.top.width > 1.5;
    }

    /// How many of a bar's sixteen steps hold at least one drum, read off the
    /// little map on its card.
    int barSteps(WidgetTester tester, int index) {
      final blank = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme
          .onSurface
          .withValues(alpha: 0.08);
      var lit = 0;
      for (var step = 0; step < drumSteps; step++) {
        final box =
            tester
                    .widget<Container>(
                      inScreen(
                        DrumMachineScreen,
                        find.byKey(Key('bar-$index-$step')),
                      ),
                    )
                    .decoration
                as BoxDecoration;
        if (box.color != blank) lit++;
      }
      return lit;
    }

    testWidgets('the rail opens a grid of every sample', (tester) async {
      await openSection(tester, 'DRUM MACHINE');
      final dim = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme
          .surfaceContainerHighest;

      for (final lane in drumLanes) {
        expect(
          inScreen(DrumMachineScreen, find.text(lane.label)),
          findsOneWidget,
          reason: '${lane.name} should head a lane',
        );
      }

      // Every voice in the grid gets a lane, whatever the count grows to, and
      // the beat lands on every fourth cell. The tom lane is empty in the
      // pattern the page ships with, so its cells show the grid itself.
      expect(cell(ClickVoice.kick, 0), findsOneWidget);
      expect(cell(ClickVoice.stick, drumSteps - 1), findsOneWidget);
      expect(cellColor(tester, ClickVoice.tom, 0), dim);
      expect(cellColor(tester, ClickVoice.tom, 1), dim.withValues(alpha: 0.45));
    });

    testWidgets('a tapped cell stays lit until you tap it again', (
      tester,
    ) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;

      // Two kicks, two snares and four cymbals come with the page, so the
      // first Play is never silence.
      final shipped = litCells(tester, scheme.primary);
      expect(shipped, 8);

      await tester.tap(cell(ClickVoice.snare, 6));
      await tester.pumpAndSettle();

      expect(cellColor(tester, ClickVoice.snare, 6), scheme.primary);
      expect(litCells(tester, scheme.primary), shipped + 1);

      await tester.tap(cell(ClickVoice.snare, 6));
      await tester.pumpAndSettle();

      expect(litCells(tester, scheme.primary), shipped);
    });

    testWidgets('a preset fills the grid and Clear empties it again', (
      tester,
    ) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;

      // The rock beat is two kicks, two snares and four cymbals.
      await tester.tap(inScreen(DrumMachineScreen, find.text('Rock beat')));
      await tester.pumpAndSettle();

      expect(litCells(tester, scheme.primary), 8);
      expect(cellColor(tester, ClickVoice.kick, 10), scheme.primary);
      expect(cellColor(tester, ClickVoice.snare, 4), scheme.primary);
      expect(cellColor(tester, ClickVoice.cymbal, 8), scheme.primary);
      expect(cellColor(tester, ClickVoice.tom, 4), isNot(scheme.primary));

      // Loading another pattern replaces it instead of piling on top.
      await tester.tap(
        inScreen(DrumMachineScreen, find.text('Four on the floor')),
      );
      await tester.pumpAndSettle();

      // Four kicks, two claps, four bells, and the rock beat gone.
      expect(litCells(tester, scheme.primary), 10);
      expect(cellColor(tester, ClickVoice.clap, 12), scheme.primary);
      expect(cellColor(tester, ClickVoice.snare, 4), isNot(scheme.primary));

      await tester.tap(inScreen(DrumMachineScreen, find.text('Clear')));
      await tester.pumpAndSettle();

      expect(litCells(tester, scheme.primary), 0);
    });

    testWidgets('play walks the playhead and stop leaves the grid alone', (
      tester,
    ) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;
      final dim = scheme.surfaceContainerHighest;

      await tester.tap(inScreen(DrumMachineScreen, find.byTooltip('Slower')));
      await tester.pumpAndSettle();

      // 95 beats a minute, so one of the sixteen steps lasts about 158 ms.
      expect(inScreen(DrumMachineScreen, find.text('95')), findsOneWidget);

      await tester.tap(
        inScreen(DrumMachineScreen, find.byKey(const Key('run-song'))),
      );
      await tester.pump();

      expect(inScreen(DrumMachineScreen, find.text('Stop')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        cellColor(tester, ClickVoice.tom, 0),
        scheme.primary.withValues(alpha: 0.22),
      );

      await tester.pump(const Duration(milliseconds: 160));

      expect(
        cellColor(tester, ClickVoice.tom, 1),
        scheme.primary.withValues(alpha: 0.22),
      );
      expect(cellColor(tester, ClickVoice.tom, 0), dim);

      await tester.tap(inScreen(DrumMachineScreen, find.text('Stop')));
      await tester.pumpAndSettle();

      expect(
        inScreen(DrumMachineScreen, find.text('Play all bars')),
        findsOneWidget,
      );
      // Stopping parks the playhead but leaves the written pattern alone.
      expect(litCells(tester, scheme.primary), 8);
      expect(cellColor(tester, ClickVoice.tom, 1), dim.withValues(alpha: 0.45));
    });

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

    testWidgets('play runs one bar and then the next', (tester) async {
      await openSection(tester, 'DRUM MACHINE');
      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;
      final dim = scheme.surfaceContainerHighest;

      /// Whether the grid is showing the bar the playhead is inside.
      bool playheadInGrid(WidgetTester tester) => List.generate(
        drumSteps,
        (step) => cellColor(tester, ClickVoice.tom, step),
      ).contains(scheme.primary.withValues(alpha: 0.22));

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
      expect(playheadInGrid(tester), isFalse);
      expect(cellColor(tester, ClickVoice.tom, 0), dim);

      // A bar of steps at 95 BPM is about two and a half seconds, so the
      // playhead has moved on to the bar the grid is showing.
      await tester.pump(const Duration(milliseconds: 2700));

      expect(barIsSounding(tester, 0), isFalse);
      expect(barIsSounding(tester, 1), isTrue);
      expect(playheadInGrid(tester), isTrue);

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

    testWidgets('a phone gets the steps in a sideways scroll', (tester) async {
      // The screen on its own, at thumb size: the shell's own phone behaviour
      // is covered by the navigation tests.
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: Scaffold(
            body: DrumMachineScreen(book: testBook(), onOpenAccount: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scheme = Theme.of(tester.element(find.byType(DrumMachineScreen)))
          .colorScheme;
      final steps = find.byKey(const Key('drum-steps'));
      final last = cell(ClickVoice.tom, drumSteps - 1);
      final label = inScreen(DrumMachineScreen, find.text('Kick'));

      // The tempo card keeps both of its buttons, even here.
      expect(
        tester
            .getTopRight(inScreen(DrumMachineScreen, find.byTooltip('Faster')))
            .dx,
        lessThan(420),
      );

      // A second play button and the bar strip leave the grid under the fold
      // on a phone, so the page has to be dragged down to it.
      await scrollIn(tester, DrumMachineScreen, steps);

      expect(
        tester.widget<SingleChildScrollView>(steps).scrollDirection,
        Axis.horizontal,
      );

      // Sixteen steps cannot share 420 px, so the far end starts off screen.
      expect(
        tester.getTopLeft(last).dx,
        greaterThan(tester.getTopRight(steps).dx),
      );

      final labelLeft = tester.getTopLeft(label);
      Scrollable.ensureVisible(tester.element(last));
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(last).dx,
        lessThan(tester.getTopRight(steps).dx),
      );
      // The lane names keep their column; only the steps scroll sideways. The
      // thirteen lanes do push the grid past the bottom of a phone, so the page
      // can still slide vertically here.
      expect(tester.getTopLeft(label).dx, labelLeft.dx);

      await tester.tap(last);
      await tester.pumpAndSettle();

      expect(cellColor(tester, ClickVoice.tom, drumSteps - 1), scheme.primary);
    });
  });
}
