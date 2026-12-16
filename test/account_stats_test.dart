import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/accounts/account.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';
import 'package:projet_ecole/quiz/quiz_screen.dart';
import 'package:projet_ecole/stats/stats_screen.dart';
import 'package:projet_ecole/store/memory_backend.dart';

import 'helpers.dart';

/// The shell, with the entry screen stepped past, and the site it reads.
Future<({AccountBook book, MemoryBackend backend})> startShell(
  WidgetTester tester,
) async {
  final backend = MemoryBackend();
  final book = AccountBook(backend);
  await pumpApp(tester, book: book);
  await skipToTools(tester);
  return (book: book, backend: backend);
}

/// One rail tap, which is how a player moves between sections. The app is not
/// pumped again: a second `pumpWidget` keeps the tree, and the entry screen is
/// already behind it.
Future<void> goTo(WidgetTester tester, String label) async {
  if (find.text(label).evaluate().isEmpty) await openRail(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// An account made through the page, which is how the app means it to happen.
Future<void> signUp(WidgetTester tester, String name, String password) async {
  await goTo(tester, 'STATISTICS');
  await tester.tap(find.byKey(const Key('toggle-join')));
  await tester.pumpAndSettle();
  await sendForm(tester, name, password, 'create-account');
}

/// The same form with the toggle left alone, which is what "Sign in" is.
Future<void> signIn(WidgetTester tester, String name, String password) =>
    sendForm(tester, name, password, 'sign-in');

Future<void> sendForm(
  WidgetTester tester,
  String name,
  String password,
  String button,
) async {
  await tester.enterText(find.byKey(const Key('account-name')), name);
  await tester.enterText(find.byKey(const Key('account-password')), password);
  await tester.tap(find.byKey(Key(button)));
  await tester.pumpAndSettle();
}

/// Cells the grid shows as a hit, across every lane of the bar being written.
int litCells(WidgetTester tester) {
  final machine = find.byType(DrumMachineScreen);
  final primary = Theme.of(tester.element(machine)).colorScheme.primary;
  var lit = 0;
  for (final lane in drumLanes) {
    lit += litCellsOf(tester, machine, lane, primary);
  }
  return lit;
}

/// The hits of one lane, which is what the grid paints step by step.
int litCellsOf(
  WidgetTester tester,
  Finder machine,
  ClickVoice lane,
  Color primary,
) {
  var lit = 0;
  for (var step = 0; step < drumSteps; step++) {
    if (isLitCell(tester, machine, lane, step, primary)) lit++;
  }
  return lit;
}

/// A cell counts as hit when it is painted in the accent colour. Below the
/// fold the grid has not built it at all, so there is nothing to read.
bool isLitCell(
  WidgetTester tester,
  Finder machine,
  ClickVoice lane,
  int step,
  Color primary,
) {
  final cell = find.descendant(
    of: machine,
    matching: find.byKey(Key('drum-${lane.name}-$step')),
  );
  if (cell.evaluate().isEmpty) return false;

  final box =
      tester
              .widget<AnimatedContainer>(
                find.descendant(
                  of: cell,
                  matching: find.byType(AnimatedContainer),
                ),
              )
              .decoration
          as BoxDecoration;
  return box.color == primary;
}

void main() {
  group('statistics page', () {
    testWidgets('a visitor keeps the whole site and is only told what is '
        'missing', (tester) async {
      await startShell(tester);
      await goTo(tester, 'STATISTICS');

      expect(find.text('What an account keeps'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      // Nothing is hidden from someone who ignores the recommendation.
      expect(find.text('Everyone who plays here'), findsNothing);
      expect(find.text('Do the levels get harder?'), findsNothing);
    });

    testWidgets('a new account is a player, so it sees only itself', (
      tester,
    ) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');

      expect(find.byType(StatsScreen), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Player'), findsOneWidget);
      // The page no longer explains to a player whose numbers they get to see.
      expect(find.text('Sees only their own scores.'), findsNothing);
      expect(find.text('Everyone who plays here'), findsNothing);
      expect(find.text('Do the levels get harder?'), findsNothing);
    });

    testWidgets('an account made admin sees the class cards', (tester) async {
      final rig = await startShell(tester);
      await signUp(tester, 'prof', 'acoustic');
      await tester.tap(find.byKey(const Key('sign-out')));
      await tester.pumpAndSettle();

      // The role arrives from the database, so signing back in is what shows
      // it: nobody typing can claim it.
      rig.backend.promote('prof', 'admin');
      await goTo(tester, 'STATISTICS');
      await signIn(tester, 'prof', 'acoustic');

      expect(find.text('Teacher'), findsOneWidget);
      expect(
        find.text('Sees how every account on the site is doing.'),
        findsOneWidget,
      );
      expect(find.text('Everyone who plays here'), findsOneWidget);
      expect(find.text('Do the levels get harder?'), findsOneWidget);
      expect(find.text('No rounds played yet.'), findsOneWidget);
    });

    testWidgets('a finished round lands on the page', (tester) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');

      await goTo(tester, 'QUIZ');
      await tester.tap(inScreen(QuizScreen, find.text('5')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(QuizScreen, find.text('Draw 5 questions')));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tapAnswer(tester, QuizScreen, correctly: i != 2);
        await tester.tap(
          inScreen(
            QuizScreen,
            find.text(i == 4 ? 'See my score' : 'Next question'),
          ),
        );
        await tester.pumpAndSettle();
      }
      // The visitor's nudge has nothing to say to a signed-in player.
      expect(inScreen(QuizScreen, find.text('Make an account')), findsNothing);

      await goTo(tester, 'STATISTICS');
      // ana stayed a player, so the only 80% on the page is her own round.
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('1 round'), findsOneWidget);
      expect(find.text('Missed most often'), findsOneWidget);
      expect(find.textContaining('Written quiz - 1 time at'), findsOneWidget);
      expect(find.text('4 / 5'), findsNothing);
    });
  });

  group('saved beats on the machine', () {
    testWidgets('a beat is only kept once there is an account to keep it '
        'for', (tester) async {
      await startShell(tester);
      await goTo(tester, 'DRUM MACHINE');
      await scrollIn(tester, DrumMachineScreen, find.text('Saved beats'));

      expect(find.text('Saved beats'), findsOneWidget);
      expect(find.byKey(const Key('slot-name')), findsNothing);
      expect(find.byKey(const Key('open-account')), findsOneWidget);
    });

    testWidgets('saving names the set and tapping it fills the grid again', (
      tester,
    ) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');
      await goTo(tester, 'DRUM MACHINE');
      await scrollIn(tester, DrumMachineScreen, find.text('Saved beats'));

      expect(litCells(tester), greaterThan(0));
      await tester.enterText(find.byKey(const Key('slot-name')), 'First try');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-slot')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('slot-First try')), findsOneWidget);

      await scrollIn(tester, DrumMachineScreen, find.text('Clear'));
      await tester.tap(inScreen(DrumMachineScreen, find.text('Clear')));
      await tester.pumpAndSettle();
      expect(litCells(tester), 0);

      await scrollIn(tester, DrumMachineScreen, find.text('First try - 1 bar'));
      await tester.tap(find.byKey(const Key('slot-First try')));
      await tester.pumpAndSettle();
      expect(litCells(tester), greaterThan(0));
    });
  });
}
