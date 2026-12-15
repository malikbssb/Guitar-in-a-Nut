import 'dart:math' as math;

import '../models/notes.dart';

/// The written quiz always means E standard, whatever the visitor has
/// selected in the top right, so a question can never have two answers.
const quizStdTuning = [40, 45, 50, 55, 59, 64];

/// Four options: the answer, then notes sitting either side of it on the
/// circle of fifths, so the wrong ones are genuinely tempting. Topped up from
/// the chromatic ring if the local pool runs dry (open tunings repeat notes).
({List<String> options, int answerIndex}) nearOptions(
  String answer,
  List<String> ring,
  math.Random random,
) {
  final at = ring.indexOf(answer);
  final offsets = [1, -1, 2, -2, 3, -3]..shuffle(random);
  final options = <String>{answer};
  for (final offset in offsets) {
    options.add(ring[(at + offset + ring.length) % ring.length]);
  }
  for (final name in noteNames) {
    if (options.length == 4) break;
    options.add(name);
  }
  final picked = options.take(4).toList()..shuffle(random);
  return (options: picked, answerIndex: picked.indexOf(answer));
}

/// Four options pulled from a flat pool, in a random order.
({List<String> options, int answerIndex}) poolOptions(
  String answer,
  List<String> pool,
  math.Random random,
) {
  final distractors = pool.where((name) => name != answer).toList()
    ..shuffle(random);
  final options = [answer, ...distractors.take(3)]..shuffle(random);
  return (options: options, answerIndex: options.indexOf(answer));
}
