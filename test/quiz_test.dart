import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/quiz/quiz_data.dart';
import 'package:projet_ecole/quiz/quiz_level.dart';
import 'package:projet_ecole/quiz/quiz_screen.dart';
import 'package:projet_ecole/widgets/option_button.dart';

import 'helpers.dart';

Future<void> openQuiz(WidgetTester tester) async {
  await pumpApp(tester);
  await skipToTools(tester);
  await openRail(tester);
  await tester.tap(find.text('QUIZ'));
  await tester.pumpAndSettle();
}

// Expert keeps only the answers worth typing and every level only reaches its
// own tier, so the per-question check runs across every level from here rather
// than nesting three loops inside the test body.
void expectLevelQuestion(Question question, QuizLevel level) {
  expect(
    question.tier,
    lessThanOrEqualTo(level.topTier),
    reason: '${level.name} - ${question.prompt}',
  );
  final answer = question.options[question.answerIndex];
  if (level.isTyped) {
    expect(isTypeable(answer), isTrue, reason: question.prompt);
  }
}

void expectEveryLevelDrawsOnlyWhatItMayAsk() {
  for (final level in QuizLevel.values) {
    final round = quizRound(count: 10, seed: 11, level: level);
    expect(round, hasLength(10), reason: level.name);
    for (final question in round) {
      expectLevelQuestion(question, level);
    }
  }
}

void main() {
  group('quiz intro and level pool', () {
    testWidgets('the intro draws a round of the length you pick', (
      tester,
    ) async {
      await openQuiz(tester);

      expect(
        inScreen(QuizScreen, find.text('A different quiz every time')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.text('Question 1 of 5')), findsNothing);

      await tester.tap(inScreen(QuizScreen, find.text('5')));
      await tester.pumpAndSettle();
      expect(
        inScreen(QuizScreen, find.text('Draw 5 questions')),
        findsOneWidget,
      );

      await tester.tap(inScreen(QuizScreen, find.text('Draw 5 questions')));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.text('Question 1 of 5')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.byType(OptionButton)), findsNWidgets(4));
      expect(inScreen(QuizScreen, find.text('Score: 0')), findsOneWidget);
    });

    testWidgets('the level decides how many questions there are to ask', (
      tester,
    ) async {
      await openQuiz(tester);

      String poolLine() => tester
          .widget<Text>(
            inScreen(QuizScreen, find.textContaining('The app builds')),
          )
          .data!;

      expect(poolLine(), contains('${quizPoolSizeFor(QuizLevel.medium)}'));

      await tester.tap(inScreen(QuizScreen, find.text('Easy')));
      await tester.pumpAndSettle();
      expect(
        poolLine(),
        contains('${quizPoolSizeFor(QuizLevel.easy)} questions at this level'),
      );

      await tester.tap(inScreen(QuizScreen, find.text('Expert')));
      await tester.pumpAndSettle();
      expect(poolLine(), contains('${quizPoolSizeFor(QuizLevel.expert)}'));
      expect(
        inScreen(QuizScreen, find.textContaining('No options to fall back on')),
        findsOneWidget,
      );
    });
  });

  group('quiz expert typed answer', () {
    testWidgets('expert swaps the four options for a typed answer', (
      tester,
    ) async {
      await openQuiz(tester);

      await tester.tap(inScreen(QuizScreen, find.text('Expert')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(QuizScreen, find.text('5')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(QuizScreen, find.text('Draw 5 questions')));
      await tester.pumpAndSettle();

      expect(inScreen(QuizScreen, find.byType(OptionButton)), findsNothing);
      final field = inScreen(QuizScreen, find.byKey(const Key('typed-answer')));
      expect(field, findsOneWidget);
      expect(inScreen(QuizScreen, find.text('Expert')), findsOneWidget);

      await tester.enterText(field, 'a sentence nobody types');
      await tester.tap(inScreen(QuizScreen, find.text('Check that answer')));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.textContaining('Answer:')),
        findsOneWidget,
      );
      expect(
        inScreen(QuizScreen, find.textContaining('You wrote')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.text('Score: 0')), findsOneWidget);
      expect(tester.widget<TextField>(field).enabled, isFalse);

      await tester.tap(inScreen(QuizScreen, find.text('Next question')));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.text('Question 2 of 5')),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(tester.widget<TextField>(field).enabled, isTrue);
    });
  });

  group('quiz on-screen scoring', () {
    testWidgets('the right option scores and moves on', (tester) async {
      await openQuiz(tester);
      await tester.tap(inScreen(QuizScreen, find.text('Draw 10 questions')));
      await tester.pumpAndSettle();

      await tapAnswer(tester, QuizScreen);

      expect(inScreen(QuizScreen, find.text('Correct')), findsOneWidget);
      expect(inScreen(QuizScreen, find.text('Score: 1')), findsOneWidget);

      await tester.tap(find.text('Next question'));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.text('Question 2 of 10')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.text('Score: 1')), findsOneWidget);
    });

    testWidgets('a wrong answer reveals the expected one', (tester) async {
      await openQuiz(tester);
      await tester.tap(inScreen(QuizScreen, find.text('Draw 10 questions')));
      await tester.pumpAndSettle();

      await tapAnswer(tester, QuizScreen, correctly: false);

      expect(
        inScreen(QuizScreen, find.textContaining('Answer:')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.text('Score: 0')), findsOneWidget);
    });

    testWidgets('the round ends on a score and a fresh draw', (tester) async {
      await openQuiz(tester);
      await tester.tap(inScreen(QuizScreen, find.text('5')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(QuizScreen, find.text('Draw 5 questions')));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tapAnswer(tester, QuizScreen);
        await tester.tap(
          inScreen(
            QuizScreen,
            find.text(i == 4 ? 'See my score' : 'Next question'),
          ),
        );
        await tester.pumpAndSettle();
      }

      expect(inScreen(QuizScreen, find.text('5 / 5')), findsOneWidget);
      expect(find.textContaining('Strong.'), findsOneWidget);

      await tester.tap(inScreen(QuizScreen, find.text('New round')));
      await tester.pumpAndSettle();

      expect(
        inScreen(QuizScreen, find.text('Question 1 of 5')),
        findsOneWidget,
      );
      expect(inScreen(QuizScreen, find.text('Score: 0')), findsOneWidget);
    });
  });

  group('quiz pool data', () {
    test('the pool is wide, self-consistent and covers every kind', () {
      expect(quizPool.length, greaterThan(200));
      expect(
        quizPool.map((question) => question.kind).toSet(),
        QuizKind.values.toSet(),
      );

      for (final question in quizPool) {
        expect(question.prompt, isNotEmpty);
        expect(question.explanation, isNotEmpty);
        expect(question.options, hasLength(4), reason: question.prompt);
        expect(question.options.toSet(), hasLength(4), reason: question.prompt);
        expect(
          question.answerIndex,
          inInclusiveRange(0, 3),
          reason: question.prompt,
        );
      }
    });

    test('a draw is repeatable, wide and never the same twice in a row', () {
      final first = quizRound(count: 5, seed: 3);
      expect(
        first.map((question) => question.prompt),
        quizRound(count: 5, seed: 3).map((question) => question.prompt),
      );

      final wide = quizRound(count: 12, seed: 5);
      expect(wide, hasLength(12));
      expect(wide.map((question) => question.prompt).toSet(), hasLength(12));
      expect(
        wide.map((question) => question.kind).toSet().length,
        greaterThan(4),
      );

      // The options get shuffled again on every draw, so the answer moves.
      final slots = <int>{
        for (var seed = 0; seed < 12; seed++)
          quizRound(count: 5, seed: seed).first.answerIndex,
      };
      expect(slots.length, greaterThan(1));

      final draws = <String>{
        for (var seed = 0; seed < 12; seed++)
          quizRound(count: 5, seed: seed).map((q) => q.prompt).join('|'),
      };
      expect(draws.length, greaterThan(4));
    });
  });

  group('quiz level rules and typed matching', () {
    test('every level draws only what it is allowed to ask about', () {
      expect(quizPoolSizeFor(QuizLevel.hard), quizPool.length);
      expect(
        quizPoolSizeFor(QuizLevel.easy),
        lessThan(quizPoolSizeFor(QuizLevel.medium)),
      );
      expect(
        quizPoolSizeFor(QuizLevel.expert),
        lessThan(quizPoolSizeFor(QuizLevel.hard)),
      );

      expectEveryLevelDrawsOnlyWhatItMayAsk();
    });

    test('a typed answer is forgiven for case, octave and spelling', () {
      expect(typedAnswerMatches('c', 'C'), isTrue);
      expect(typedAnswerMatches(' C4 ', 'C'), isTrue);
      expect(typedAnswerMatches('c sharp', 'C#'), isTrue);
      expect(typedAnswerMatches('C#', 'Db'), isFalse);
      expect(typedAnswerMatches('', 'Am7'), isFalse);
      expect(typedAnswerMatches('am7', 'Am7'), isTrue);
      expect(typedAnswerMatches('minor 3rd', 'Minor 3rd'), isTrue);
      expect(typedAnswerMatches('3rd', 'Minor 3rd'), isFalse);
    });
  });
}
