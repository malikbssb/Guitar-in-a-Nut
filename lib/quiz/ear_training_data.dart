import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'ear_pools.dart';
import 'quiz_level.dart';

/// One sound, played on tap, with the names it could have been.
class EarQuestion {
  final String prompt;
  final String kind;
  final VoidCallback play;
  final List<String> options;
  final int answerIndex;
  final String explanation;

  /// 0 for the sounds a beginner is expected to know, 1 for the open position
  /// and 2 for everything past it. See [QuizLevel.topTier].
  final int tier;

  const EarQuestion({
    required this.prompt,
    required this.kind,
    required this.play,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    this.tier = 1,
  });

  String get answer => options[answerIndex];
}

/// How many sounds a round plays when the player does not choose. Rounds can
/// be longer than this; a pool that runs out simply repeats.
int earRoundLength(EarMode mode) => switch (mode) {
  EarMode.openStrings => 6,
  EarMode.chords => 8,
  EarMode.neckNotes => 10,
  EarMode.everything => 12,
};

/// What the ear training round listens to. The first three narrow the sound
/// down to one skill; the last one mixes everything.
enum EarMode {
  openStrings(
    'Open strings only',
    'All six strings, played open, in a random order. Name the note.',
  ),
  chords(
    'Chords only',
    'Shapes straight off the CHORDS page, strummed one at a time.',
  ),
  neckNotes(
    'Notes across the neck',
    'A fretted note anywhere in the first twelve frets, on any string.',
  ),
  everything(
    'All in one',
    'Chords, notes, intervals, scales and meters, drawn from every pool.',
  );

  const EarMode(this.label, this.blurb);

  final String label;
  final String blurb;
}

/// A fresh round for [mode]: the pools are shuffled, so no two rounds play in
/// the same order or ask about the same sounds. A [count] longer than the
/// pool repeats sounds, never twice in a row.
List<EarQuestion> earQuestionsFor(
  EarMode mode, {
  int? seed,
  int? count,
  QuizLevel level = QuizLevel.medium,
}) {
  final random = math.Random(seed);
  final asked = count ?? earRoundLength(mode);
  final pools = _poolsFor(
    mode,
    random,
    level,
  ).where((p) => p.isNotEmpty).toList();
  if (pools.isEmpty) return const [];
  if (pools.length == 1) return _draw(pools.single, asked, random);
  return _mix(pools, asked, random);
}

/// The pools behind one mode, already cut down to what [level] allows.
List<List<EarQuestion>> _poolsFor(
  EarMode mode,
  math.Random random,
  QuizLevel level,
) {
  List<EarQuestion> keep(List<EarQuestion> pool) => _filter(pool, level);

  return switch (mode) {
    EarMode.openStrings => [keep(openStringPool(random))],
    EarMode.chords => [keep(chordPool(random))],
    EarMode.neckNotes => [keep(neckPool(random))],
    EarMode.everything => [
      keep(openStringPool(random)),
      keep(chordPool(random)),
      keep(neckPool(random)),
      keep(qualityPool(random)),
      keep(intervalPool(random)),
      keep(scalePool(random)),
      keep(rhythmPool(random)),
      keep(texturePool(random)),
    ],
  };
}

/// How many sounds each mode can draw from, for the intro text.
int earPoolSize(EarMode mode, {QuizLevel level = QuizLevel.medium}) {
  final random = math.Random(3);
  var total = 0;
  for (final pool in _poolsFor(mode, random, level)) {
    total += pool.length;
  }
  return total;
}

List<EarQuestion> _filter(List<EarQuestion> pool, QuizLevel level) => [
  for (final question in pool)
    if (question.tier <= level.topTier &&
        (!level.isTyped || isTypeable(question.answer)))
      question,
];

List<EarQuestion> _draw(List<EarQuestion> pool, int count, math.Random random) {
  if (pool.isEmpty) return const [];
  final queue = List<EarQuestion>.of(pool)..shuffle(random);
  final round = <EarQuestion>[];
  while (round.length < count) {
    if (queue.isEmpty) {
      // The six open strings can still carry twenty questions: refill and
      // move the sound the player just heard away from the next draw.
      queue.addAll(pool);
      queue.shuffle(random);
      if (pool.length > 1 && identical(queue.last, round.last)) {
        queue.insert(0, queue.removeLast());
      }
    }
    round.add(queue.removeLast());
  }
  return round;
}

/// Round-robin over the pools so a mixed round never ends up all chords.
/// Pools that run dry are refilled, which is what makes a long round legal.
List<EarQuestion> _mix(
  List<List<EarQuestion>> pools,
  int count,
  math.Random random,
) {
  final buckets = [
    for (final pool in pools)
      if (pool.isNotEmpty)
        (pool: pool, drawn: List<EarQuestion>.of(pool)..shuffle(random)),
  ];
  if (buckets.isEmpty) return const [];
  final round = <EarQuestion>[];
  while (round.length < count) {
    for (final bucket in buckets) {
      if (round.length == count) break;
      if (bucket.drawn.isEmpty) {
        bucket.drawn.addAll(bucket.pool);
        bucket.drawn.shuffle(random);
      }
      round.add(bucket.drawn.removeLast());
    }
  }
  return round..shuffle(random);
}
