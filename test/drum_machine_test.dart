import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';

import 'drum_machine_harness.dart';
import 'helpers.dart';

void main() {
  group('drum machine grid', () {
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
  });

  group('drum machine play buttons', () {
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
  });

  group('drum machine on a phone', () {
    testWidgets('a phone gets the steps in a sideways scroll', (tester) async {
      await pumpPhoneDrum(tester);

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
