import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';
import 'package:projet_ecole/main.dart';

import 'helpers.dart';

// The drum page is read off its widgets, and those read-offs are shared by the
// grid tests and the bar tests, so they live here rather than in one group.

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

/// Whether the grid is showing the bar the playhead is inside.
bool playheadInGrid(WidgetTester tester, Color primary) => List.generate(
  drumSteps,
  (step) => cellColor(tester, ClickVoice.tom, step),
).contains(primary.withValues(alpha: 0.22));

/// The screen on its own, at thumb size: the shell's own phone behaviour
/// is covered by the navigation tests.
Future<void> pumpPhoneDrum(WidgetTester tester) async {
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
}
