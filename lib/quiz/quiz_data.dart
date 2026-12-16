import 'dart:math' as math;

import 'quiz_generators.dart';
import 'quiz_level.dart';
import 'quiz_question.dart';

export 'quiz_question.dart';

/// Everything the written quiz can ask, generated once from the models so a
/// new chord, tuning or key group adds questions without touching this file.
final List<Question> quizPool = generatedQuizQuestions(math.Random(11));

/// The questions one level is allowed to ask. Expert also drops anything
/// whose answer is too long to type.
List<Question> _poolFor(QuizLevel level) => [
  for (final question in quizPool)
    if (question.tier <= level.topTier &&
        (!level.isTyped || isTypeable(question.options[question.answerIndex])))
      question,
];

/// How many questions a level can offer, which caps the round length.
int quizPoolSizeFor(QuizLevel level) => _poolFor(level).length;

/// A fresh round: questions taken one kind at a time so the mix stays wide,
/// with the options shuffled again so the right answer never sits in the same
/// slot twice.
List<Question> quizRound({
  int count = quizLength,
  int? seed,
  QuizLevel level = QuizLevel.medium,
}) {
  final random = math.Random(seed);
  final buckets = <QuizKind, List<Question>>{};
  for (final question in _poolFor(level)) {
    (buckets[question.kind] ??= <Question>[]).add(question);
  }
  for (final bucket in buckets.values) {
    bucket.shuffle(random);
  }

  final kinds = buckets.keys.toList()..shuffle(random);
  final round = <Question>[];
  final asked = <String>{};
  var allowRepeats = false;

  // One question per kind per pass keeps the mix wide. Diagram questions
  // share their prompt - "Which chord is drawn here?" for thirty shapes - so
  // a round prefers a prompt it has not used yet and only repeats a wording
  // once the level has nothing left that is new.
  while (round.length < count && buckets.values.any((b) => b.isNotEmpty)) {
    var taken = 0;
    for (final kind in kinds) {
      if (round.length == count) break;
      final candidate = _untried(buckets[kind]!, asked, allowRepeats);
      if (candidate == null) continue;
      asked.add(candidate.prompt);
      round.add(_freshen(candidate, random));
      taken++;
    }
    if (taken == 0) allowRepeats = true;
  }
  return round;
}

/// The first card of a bucket whose wording this round has not used yet, with
/// the ones skipped on the way to it put back at the bottom.
Question? _untried(
  List<Question> bucket,
  Set<String> asked,
  bool allowRepeats,
) {
  final waiting = <Question>[];
  Question? picked;
  while (bucket.isNotEmpty) {
    final candidate = bucket.removeLast();
    if (!allowRepeats && asked.contains(candidate.prompt)) {
      waiting.add(candidate);
      continue;
    }
    picked = candidate;
    break;
  }
  bucket.addAll(waiting);
  return picked;
}

Question _freshen(Question question, math.Random random) {
  final answer = question.options[question.answerIndex];
  final options = List<String>.of(question.options)..shuffle(random);
  return Question(
    prompt: question.prompt,
    kind: question.kind,
    diagram: question.diagram,
    options: options,
    answerIndex: options.indexOf(answer),
    explanation: question.explanation,
  );
}
