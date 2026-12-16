import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/app_shell.dart';
import 'package:projet_ecole/main.dart';
import 'package:projet_ecole/models/chords.dart';
import 'package:projet_ecole/models/notes.dart';
import 'package:projet_ecole/quiz/ear_training_data.dart';
import 'package:projet_ecole/quiz/ear_training_screen.dart';
import 'package:projet_ecole/quiz/quiz_level.dart';
import 'package:projet_ecole/start/start_screen.dart';
import 'package:projet_ecole/tuner/tuner_screen.dart';
import 'package:projet_ecole/widgets/option_button.dart';
import 'package:projet_ecole/widgets/theme_fab.dart';

import 'helpers.dart';

// Every mode, over several seeds: four unique options, one answer and a
// sentence that explains the sound. The check runs across every round at once,
// so it lives outside the test body rather than as three loops inside each
// other.
void expectGeneratedQuestion(EarQuestion question, String modeName) {
  expect(
    question.options,
    hasLength(4),
    reason: '$modeName - ${question.prompt}',
  );
  expect(
    question.options.toSet(),
    hasLength(4),
    reason: '$modeName - ${question.prompt} - ${question.options}',
  );
  expect(question.answerIndex, inInclusiveRange(0, 3), reason: question.prompt);
  expect(question.explanation, isNotEmpty, reason: question.prompt);
}

void expectEveryGeneratedEarRound() {
  final cases = [
    for (final mode in EarMode.values)
      for (final seed in [7, 21, 88, 500]) (mode, seed),
  ];
  for (final (mode, seed) in cases) {
    final round = earQuestionsFor(mode, seed: seed);
    expect(round, hasLength(earRoundLength(mode)), reason: mode.name);
    for (final question in round) {
      expectGeneratedQuestion(question, mode.name);
    }
  }
}

// At this level the open string round only asks for A, D or G, so one of those
// three is always right and the other two reveal the answer.
void expectExpertOutcome(WidgetTester tester, bool correct) {
  if (correct) {
    expect(inScreen(EarTrainingScreen, find.text('Score: 1')), findsOneWidget);
  } else {
    expect(
      inScreen(EarTrainingScreen, find.textContaining('Answer:')),
      findsOneWidget,
    );
    expect(
      inScreen(EarTrainingScreen, find.textContaining('You wrote')),
      findsOneWidget,
    );
    expect(inScreen(EarTrainingScreen, find.text('Score: 0')), findsOneWidget);
  }
}

void main() {
  group('ear training intro and rounds', () {
    testWidgets('the intro offers four rounds and an answer scores', (
      tester,
    ) async {
      await openSection(tester, 'EAR TRAINING');

      for (final label in [
        'Open strings only',
        'Chords only',
        'Notes across the neck',
        'All in one',
      ]) {
        expect(inScreen(EarTrainingScreen, find.text(label)), findsOneWidget);
      }
      // Every round states the length that was picked.
      expect(
        inScreen(EarTrainingScreen, find.textContaining('10 sounds')),
        findsNWidgets(4),
      );
      // The difficulty and the length are picked once and apply to all four
      // rounds.
      for (final one in QuizLevel.values) {
        expect(
          inScreen(EarTrainingScreen, find.text(one.label)),
          findsOneWidget,
          reason: one.name,
        );
      }

      await tester.tap(inScreen(EarTrainingScreen, find.text('All in one')));
      await tester.pumpAndSettle();

      expect(
        inScreen(EarTrainingScreen, find.text('Sound 1 of 10')),
        findsOneWidget,
      );

      await tapAnswer(tester, EarTrainingScreen);

      expect(inScreen(EarTrainingScreen, find.text('Correct')), findsOneWidget);
      expect(
        inScreen(EarTrainingScreen, find.text('Score: 1')),
        findsOneWidget,
      );

      await tester.tap(inScreen(EarTrainingScreen, find.text('Next sound')));
      await tester.pumpAndSettle();

      expect(
        inScreen(EarTrainingScreen, find.text('Sound 2 of 10')),
        findsOneWidget,
      );
    });

    testWidgets('a round can be longer than the six open strings', (
      tester,
    ) async {
      await openSection(tester, 'EAR TRAINING');

      await tester.tap(inScreen(EarTrainingScreen, find.text('20')));
      await tester.pumpAndSettle();
      await tester.tap(
        inScreen(EarTrainingScreen, find.text('Open strings only')),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(EarTrainingScreen, find.text('Sound 1 of 20')),
        findsOneWidget,
      );

      // Walk the whole round: every sound has four options to choose from and
      // the last one ends on the score page.
      for (var i = 1; i <= 20; i++) {
        expect(
          inScreen(EarTrainingScreen, find.text('Sound $i of 20')),
          findsOneWidget,
          reason: '$i',
        );
        await tapAnswer(tester, EarTrainingScreen);
        await tester.tap(
          inScreen(
            EarTrainingScreen,
            find.text(i == 20 ? 'See my score' : 'Next sound'),
          ),
        );
        await tester.pumpAndSettle();
      }

      expect(inScreen(EarTrainingScreen, find.text('20 / 20')), findsOneWidget);
    });
  });

  group('ear training expert typed answers', () {
    testWidgets('expert asks for a typed answer instead of four options', (
      tester,
    ) async {
      await openSection(tester, 'EAR TRAINING');

      await tester.tap(inScreen(EarTrainingScreen, find.text('Expert')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(EarTrainingScreen, find.text('5')));
      await tester.pumpAndSettle();
      await tester.tap(
        inScreen(EarTrainingScreen, find.text('Open strings only')),
      );
      await tester.pumpAndSettle();

      expect(
        inScreen(EarTrainingScreen, find.byType(OptionButton)),
        findsNothing,
      );
      expect(
        inScreen(EarTrainingScreen, find.byKey(const Key('typed-answer'))),
        findsOneWidget,
      );
      expect(
        inScreen(EarTrainingScreen, find.text('Check that answer')),
        findsOneWidget,
      );

      final notes = inScreen(
        EarTrainingScreen,
        find.byKey(const Key('typed-answer')),
      );
      await tester.tap(notes);
      await tester.enterText(notes, 'A');
      await tester.pumpAndSettle();
      await tester.tap(
        inScreen(EarTrainingScreen, find.text('Check that answer')),
      );
      await tester.pumpAndSettle();

      final correct = inScreen(
        EarTrainingScreen,
        find.textContaining('Correct'),
      ).evaluate().isNotEmpty;
      expectExpertOutcome(tester, correct);
      expect(tester.widget<TextField>(notes).controller!.text, 'A');
      expect(tester.widget<TextField>(notes).enabled, isFalse);
    });
  });

  group('ear training generated round data', () {
    test('each generated round asks about four options of its own kind', () {
      final strings = earQuestionsFor(EarMode.openStrings, seed: 7);
      expect(strings, hasLength(earRoundLength(EarMode.openStrings)));
      for (final question in strings) {
        expect(question.options, hasLength(4));
        expect(question.options.toSet(), hasLength(4));
        expect(
          question.options[question.answerIndex],
          anyOf('E (low)', 'E (high)', 'A', 'D', 'G', 'B'),
        );
      }

      final chords = earQuestionsFor(EarMode.chords, seed: 7);
      expect(chords, hasLength(earRoundLength(EarMode.chords)));
      for (final question in chords) {
        expect(question.options, hasLength(4));
        expect(question.options.toSet(), hasLength(4), reason: question.prompt);
        expect(
          allChords.map((chord) => chord.name),
          contains(question.options[question.answerIndex]),
          reason: question.prompt,
        );
      }

      final neck = earQuestionsFor(EarMode.neckNotes, seed: 7);
      expect(neck, hasLength(earRoundLength(EarMode.neckNotes)));
      for (final question in neck) {
        expect(question.options, hasLength(4));
        expect(question.options.toSet(), hasLength(4), reason: question.prompt);
        expect(noteNames, contains(question.options[question.answerIndex]));
      }

      final mixed = earQuestionsFor(EarMode.everything, seed: 7);
      expect(mixed, hasLength(earRoundLength(EarMode.everything)));
      expect(
        mixed.map((question) => question.kind).toSet().length,
        greaterThan(3),
      );

      expectEveryGeneratedEarRound();

      // The pools are big enough for a fresh order every time.
      expect(
        earPoolSize(EarMode.chords, level: QuizLevel.hard),
        greaterThanOrEqualTo(30),
      );
      expect(
        earPoolSize(EarMode.neckNotes, level: QuizLevel.hard),
        greaterThanOrEqualTo(60),
      );
      String answers(EarMode mode, int seed) => earQuestionsFor(
        mode,
        seed: seed,
      ).map((q) => '${q.prompt} ${q.options.join()}').join(' | ');

      for (final mode in EarMode.values) {
        // A fixed seed replays the exact same round.
        expect(answers(mode, 7), answers(mode, 7));
        // And a different seed lands on different sounds.
        expect(answers(mode, 7), isNot(answers(mode, 1234)), reason: mode.name);
      }
    });
  });

  group('ear training difficulty levels', () {
    test('the difficulty levels narrow what the ear can be asked about', () {
      for (final mode in EarMode.values) {
        final easy = earPoolSize(mode, level: QuizLevel.easy);
        final medium = earPoolSize(mode, level: QuizLevel.medium);
        final hard = earPoolSize(mode, level: QuizLevel.hard);
        expect(easy, greaterThan(0), reason: mode.name);
        expect(easy, lessThanOrEqualTo(medium), reason: mode.name);
        expect(medium, lessThanOrEqualTo(hard), reason: mode.name);
      }

      final easyRound = earQuestionsFor(
        EarMode.everything,
        seed: 9,
        count: 20,
        level: QuizLevel.easy,
      );
      expect(easyRound, hasLength(20));
      for (final question in easyRound) {
        expect(question.tier, 0, reason: question.answer);
      }

      // Expert reads the whole pool but keeps only the answers worth typing.
      final typed = earQuestionsFor(
        EarMode.everything,
        seed: 4,
        count: 12,
        level: QuizLevel.expert,
      );
      expect(typed, hasLength(12));
      for (final question in typed) {
        expect(isTypeable(question.answer), isTrue, reason: question.answer);
      }
    });

    test('a long round repeats sounds but never twice in a row', () {
      final strings = earQuestionsFor(EarMode.openStrings, seed: 3, count: 20);
      expect(strings, hasLength(20));
      for (var i = 1; i < strings.length; i++) {
        expect(identical(strings[i], strings[i - 1]), isFalse, reason: '$i');
      }
      expect(strings.map((q) => q.answer).toSet().length, greaterThan(1));

      final chords = earQuestionsFor(
        EarMode.chords,
        seed: 5,
        count: 40,
        level: QuizLevel.hard,
      );
      expect(chords, hasLength(40));
      for (var i = 1; i < chords.length; i++) {
        expect(identical(chords[i], chords[i - 1]), isFalse, reason: '$i');
      }
    });
  });

  group('theme switching', () {
    testWidgets('the bottom right button switches to light mode', (
      tester,
    ) async {
      await pumpApp(tester);

      // The start screen sits outside the shell, so it needs its own button.
      ThemeData entryTheme() =>
          Theme.of(tester.element(find.byType(StartScreen)));
      expect(entryTheme().brightness, Brightness.dark);

      await tester.tap(find.byType(ThemeFab));
      await tester.pumpAndSettle();

      expect(entryTheme().brightness, Brightness.light);

      await tester.tap(find.text('No, take me to the tools'));
      await tester.pumpAndSettle();

      ThemeData shellTheme() => Theme.of(tester.element(find.byType(AppShell)));
      expect(shellTheme().brightness, Brightness.light);
      expect(
        shellTheme().scaffoldBackgroundColor,
        lightAppTheme.scaffoldBackgroundColor,
      );

      await tester.tap(find.byType(ThemeFab));
      await tester.pumpAndSettle();

      expect(shellTheme().brightness, Brightness.dark);
      expect(
        shellTheme().scaffoldBackgroundColor,
        appTheme.scaffoldBackgroundColor,
      );
      expect(inScreen(TunerScreen, find.text('Start')), findsOneWidget);
    });
  });
}
