import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/app_shell.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/learn/learn_screen.dart';
import 'package:projet_ecole/metronome/metronome_screen.dart';
import 'package:projet_ecole/neck/neck_screen.dart';
import 'package:projet_ecole/quiz/quiz_screen.dart';
import 'package:projet_ecole/roadmap/roadmap_screen.dart';
import 'package:projet_ecole/stats/stats_screen.dart';
import 'package:projet_ecole/theory/theory_screen.dart';
import 'package:projet_ecole/tuner/tuner_screen.dart';
import 'package:projet_ecole/widgets/nav_rail.dart';
import 'package:projet_ecole/widgets/settings_fab.dart';
import 'package:projet_ecole/widgets/wood_logo.dart';

import 'helpers.dart';

void main() {
  group('the entry screen and the beginner path', () {
    testWidgets('the entry screen sends a beginner to the theory page', (
      tester,
    ) async {
      await pumpApp(tester);

      // The brand plate is the logo itself, not a note icon and not a
      // headline that repeats it.
      expect(find.byType(WoodLogo), findsOneWidget);
      expect(find.text('Guitar in a Nut'), findsNothing);
      expect(find.text('Are you a complete beginner?'), findsOneWidget);

      await tester.tap(find.text('Yes, teach me the basics first'));
      await tester.pumpAndSettle();

      expect(find.text('How do I tune?'), findsOneWidget);
      expect(find.text('Which tuning should I use?'), findsOneWidget);
      expect(find.text('How many notes are there?'), findsOneWidget);

      // Interval names belong to the chord lesson, not to this page.
      expect(find.textContaining('3rd'), findsNothing);
      expect(find.textContaining('5th'), findsNothing);

      // Picking another root must rewrite the closing line.
      await tester.tap(inScreen(TheoryScreen, find.text('A#')));
      await tester.pumpAndSettle();

      expect(find.textContaining('From A#: one fret up is B'), findsOneWidget);
      expect(find.textContaining('233.1 Hz to 466.2 Hz'), findsOneWidget);

      await tester.tap(find.text('Now show me the tools'));
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(inScreen(TunerScreen, find.text('Start')), findsOneWidget);
    });
  });

  group('the nav rail', () {
    testWidgets('the hamburger strip widens into the menu', (tester) async {
      await pumpApp(tester);
      await skipToTools(tester);

      expect(find.text('CHORDS / SCALES'), findsNothing);

      await openRail(tester);

      expect(find.text('CHORDS / SCALES'), findsOneWidget);
      expect(find.text('NECK'), findsOneWidget);
      expect(find.text('LEARN'), findsOneWidget);
      expect(find.text('QUIZ'), findsOneWidget);

      await tester.tap(find.text('QUIZ'));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.text('A different quiz every time')),
        findsOneWidget,
      );
    });
  });

  // Its own group: this is the layout regression, not a walk through the menu.
  group('the nav rail in a short window', () {
    testWidgets('the last rail section stays tappable on a phone', (
      tester,
    ) async {
      // A tall desktop window hides this: eight sections then sit well above
      // the corner buttons. On a laptop the strip runs out of room.
      await pumpApp(tester, size: const Size(390, 560));
      await skipToTools(tester);

      final railIcon = find.descendant(
        of: find.byType(NavRail),
        matching: find.byIcon(Icons.insights),
      );
      await tester.scrollUntilVisible(
        railIcon,
        58,
        scrollable: find.descendant(
          of: find.byType(NavRail),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .getRect(find.byType(SettingsFab))
            .overlaps(tester.getRect(railIcon)),
        isFalse,
      );

      await tester.tap(railIcon);
      await tester.pumpAndSettle();

      // The gear used to sit on top of this icon, so the tap opened settings
      // instead of the page.
      expect(find.text('Settings'), findsNothing);
      expect(find.text('Language'), findsNothing);
      expect(inScreen(StatsScreen, find.text('Statistics')), findsOneWidget);
    });
  });

  group('the wooden logo', () {
    testWidgets('the wooden logo returns to the tuner', (tester) async {
      await pumpApp(tester);
      await skipToTools(tester);
      await openRail(tester);
      await tester.tap(find.text('NECK'));
      await tester.pumpAndSettle();

      expect(inScreen(NeckScreen, find.text('note names')), findsOneWidget);

      await tester.tap(find.text('GUITAR'));
      await tester.pumpAndSettle();

      expect(inScreen(TunerScreen, find.text('Start')), findsOneWidget);
    });
  });

  group('the LEARN roadmap', () {
    testWidgets('the from-scratch plan lives in LEARN and walks into the '
        'pages it names', (tester) async {
      await openSection(tester, 'LEARN');

      // The banner on top of the list, not a tab of its own.
      expect(inScreen(LearnScreen, find.text('START HERE')), findsOneWidget);
      expect(inScreen(LearnScreen, find.text('Open the plan')), findsOneWidget);
      await scrollIn(
        tester,
        LearnScreen,
        find.text('I want to become a guitarist from scratch, what do I do?'),
      );
      await tester.tap(
        inScreen(
          LearnScreen,
          find.text('I want to become a guitarist from scratch, what do I do?'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(RoadmapScreen, find.text('Four or five chord shapes')),
        findsOneWidget,
      );

      // A lesson link lands on the merged chord page, strumming included.
      await tester.tap(inScreen(RoadmapScreen, find.text('What is a chord?')));
      await tester.pumpAndSettle();
      await scrollIn(tester, LearnScreen, find.text('Strumming patterns'));
      expect(
        inScreen(LearnScreen, find.text('Strumming patterns')),
        findsOneWidget,
      );
    });

    testWidgets('the rhythm step opens the metronome', (tester) async {
      await openSection(tester, 'LEARN');
      await scrollIn(
        tester,
        LearnScreen,
        find.text('I want to become a guitarist from scratch, what do I do?'),
      );
      await tester.tap(
        inScreen(
          LearnScreen,
          find.text('I want to become a guitarist from scratch, what do I do?'),
        ),
      );
      await tester.pumpAndSettle();

      await scrollIn(tester, RoadmapScreen, find.text('Open the metronome'));
      await tester.tap(
        inScreen(RoadmapScreen, find.text('Open the metronome')),
      );
      await tester.pumpAndSettle();

      expect(inScreen(MetronomeScreen, find.text('90')), findsOneWidget);
    });
  });

  group('settings and language', () {
    testWidgets('the bottom left gear opens the settings sheet', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.text('Settings'), findsNothing);

      await tester.tap(find.byType(SettingsFab));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      // The two choices are the only things in there.
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('the sheet re-renders the interface in French', (tester) async {
      await pumpApp(tester);
      await skipToTools(tester);
      await openRail(tester);

      expect(find.text('NECK'), findsOneWidget);

      // The chords page is the one with the most words on it.
      await tester.tap(find.text('CHORDS / SCALES'));
      await tester.pumpAndSettle();
      expect(find.text('Chords, sorted by key'), findsOneWidget);

      await tester.tap(find.byType(SettingsFab));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();

      // The sheet sits above the navigator, so it translates with the rest.
      expect(find.text('Réglages'), findsOneWidget);
      // The note under the language picker says what the switch covers.
      expect(
        find.textContaining('Seule l\'interface est traduite'),
        findsOneWidget,
      );

      // And the page behind it follows the same switch.
      expect(find.text('Accords, classés par tonalité'), findsOneWidget);
      expect(find.text('Tonalité de C majeur / A mineur'), findsOneWidget);
      // The note names survive the switch, and the story under each group is
      // lesson content, so it keeps English.
      expect(find.textContaining('No sharps, no flats'), findsOneWidget);

      // The rail, still open behind the sheet, renamed every section.
      expect(find.text('MANCHE'), findsOneWidget);
      expect(find.text('NECK'), findsNothing);
      expect(find.text('MÉTRONOME'), findsOneWidget);
      expect(find.text('OREILLE'), findsOneWidget);

      // Dismissing the sheet leaves the whole app in French.
      await tester.tapAt(const Offset(600, 40));
      await tester.pumpAndSettle();

      expect(find.text('Accords, classés par tonalité'), findsOneWidget);
    });

    testWidgets('the sheet holds the light mode switch too', (tester) async {
      await pumpApp(tester);
      await skipToTools(tester);

      ThemeData shellTheme() => Theme.of(tester.element(find.byType(AppShell)));
      expect(shellTheme().brightness, Brightness.dark);

      await tester.tap(find.byType(SettingsFab));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(shellTheme().brightness, Brightness.light);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(shellTheme().brightness, Brightness.dark);
    });
  });

  group('the space bar', () {
    testWidgets('starts and stops the metronome', (tester) async {
      await openSection(tester, 'METRONOME');

      expect(inScreen(MetronomeScreen, find.text('Start')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();

      expect(inScreen(MetronomeScreen, find.text('Stop')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();

      expect(inScreen(MetronomeScreen, find.text('Start')), findsOneWidget);
    });

    testWidgets('runs the bar the drum machine was left on', (tester) async {
      await openSection(tester, 'DRUM MACHINE');

      // The song is the run a page starts on, so the first press is the whole
      // set, and the second one stops it again.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(inScreen(DrumMachineScreen, find.text('Stop')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(
        inScreen(DrumMachineScreen, find.text('Play all bars')),
        findsOneWidget,
      );

      await tester.tap(
        inScreen(DrumMachineScreen, find.byKey(const Key('run-bar'))),
      );
      await tester.pumpAndSettle();
      expect(inScreen(DrumMachineScreen, find.text('Stop')), findsOneWidget);

      // Space answers for the button that is lit, not for the default run.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(inScreen(DrumMachineScreen, find.text('Play')), findsOneWidget);
    });
  });
}
