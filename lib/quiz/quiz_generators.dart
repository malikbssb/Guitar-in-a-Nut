import 'dart:math' as math;

import '../models/chords.dart';
import '../models/notes.dart';
import '../models/scales.dart';
import 'quiz_question.dart';
import 'quiz_rhythm_keys.dart';
import 'quiz_shapes.dart';

/// Read straight off a diagram.
List<Question> _shapeQuestions(math.Random random) => [
  for (final chord in allChords)
    () {
      final choice = poolOptions(chord.name, [
        for (final other in allChords) other.name,
      ], random);

      return Question(
        prompt: 'Which chord is drawn here?',
        kind: QuizKind.shapes,
        diagram: chord,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation:
            '${chord.name} spells ${chord.spelledNotes()} across '
            '${chord.stringCount} strings. ${chord.blurb}',
      );
    }(),
];

List<Question> _spellingQuestions(math.Random random) => [
  for (final chord in allChords)
    if (chord.stringCount >= 4)
      () {
        final choice = poolOptions(chord.spelledNotes(), [
          for (final other in allChords) other.spelledNotes(),
        ], random);

        return Question(
          prompt: 'Which notes ring out of this shape?',
          kind: QuizKind.spelling,
          diagram: chord,
          options: choice.options,
          answerIndex: choice.answerIndex,
          explanation:
              'Frets ${chord.fretLine} in E standard: '
              '${chord.spelledNotes()}.',
        );
      }(),
];

/// label, size in half steps, and the line the explanation leans on.
const _steps = <(String, int, String, bool)>[
  ('perfect 5th', 7, 'seven half steps, the sound of a power chord', true),
  ('major 3rd', 4, 'four half steps, the note that makes a chord major', true),
  ('minor 3rd', 3, 'three half steps, the sad one', true),
  (
    'perfect 4th',
    5,
    'five half steps, the gap most strings are tuned to',
    true,
  ),
  ('whole step', 2, 'two frets', false),
  ('half step', 1, 'one fret, the smallest jump on the neck', false),
];

List<Question> _intervalQuestions(math.Random random) => [
  for (var root = 0; root < 12; root++)
    for (final (label, size, why, ofChord) in _steps)
      () {
        final answer = noteNames[(root + size) % 12];
        final choice = nearOptions(answer, noteNames, random);

        return Question(
          prompt: ofChord
              ? 'What is the $label of ${noteNames[root]}?'
              : 'Which note sits a $label above ${noteNames[root]}?',
          kind: QuizKind.intervals,
          options: choice.options,
          answerIndex: choice.answerIndex,
          explanation:
              '$label means $why, so ${noteNames[root]} plus $size frets '
              'lands on $answer.',
        );
      }(),
  for (final (label, size, why, _) in _steps)
    () {
      final choice = poolOptions('$size', const [
        '1',
        '2',
        '3',
        '4',
        '5',
        '7',
        '12',
      ], random);

      return Question(
        prompt: 'How many half steps make a $label?',
        kind: QuizKind.intervals,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation: '$size of them: a $label is $why.',
      );
    }(),
  const Question(
    prompt: 'How many half steps make up one octave?',
    kind: QuizKind.theory,
    options: ['7', '10', '12', '16'],
    answerIndex: 2,
    explanation:
        '12 half steps, and the frequency doubles. That is why the 12th fret '
        'usually carries two markers.',
  ),
];

List<Question> _neckQuestions(math.Random random) => [
  for (var string = 0; string < 6; string++)
    for (final fret in const [1, 3, 5, 7, 9, 12])
      () {
        final midi = quizStdTuning[string] + fret;
        final answer = PitchNames.of(midi);
        final choice = nearOptions(answer, noteNames, random);

        return Question(
          prompt:
              'In E standard, which note do you get on the '
              '${stringNumbers[string]} string at fret $fret?',
          kind: QuizKind.neck,
          options: choice.options,
          answerIndex: choice.answerIndex,
          explanation:
              'The open ${stringNumbers[string]} string is '
              '${PitchNames.of(quizStdTuning[string])}; $fret frets up is $answer, '
              'which is ${PitchNames.withOctave(midi)} at '
              '${PitchNames.frequencyOf(midi).toStringAsFixed(1)} Hz.',
        );
      }(),
  for (var string = 0; string < 5; string++)
    () {
      final gap = quizStdTuning[string + 1] - quizStdTuning[string];
      final answer = intervalName(gap);
      final choice = poolOptions(answer, const [
        'half step',
        'whole step',
        'minor 3rd',
        'major 3rd',
        'perfect 4th',
        'perfect 5th',
      ], random);

      return Question(
        prompt:
            'In E standard, how far apart are the open '
            '${stringNumbers[string]} and ${stringNumbers[string + 1]} strings?',
        kind: QuizKind.neck,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation:
            '${PitchNames.of(quizStdTuning[string])} to '
            '${PitchNames.of(quizStdTuning[string + 1])} is $gap frets, a $answer. '
            'Four of the five gaps on a guitar are perfect 4ths; the one '
            'between the 2nd and 1st strings is the exception.',
      );
    }(),
];

List<Question> _scaleQuestions(math.Random random) => [
  for (final scale in commonScales) ...[
    () {
      final choice = poolOptions('${scale.intervals.length}', const [
        '4',
        '5',
        '6',
        '7',
        '8',
        '12',
      ], random);

      return Question(
        prompt:
            'How many notes does the ${scale.name.toLowerCase()} scale use?',
        kind: QuizKind.scales,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation:
            '${scale.intervals.length}, the octave included. ${scale.blurb}',
      );
    }(),
    () {
      final choice = poolOptions(scale.fretPattern, [
        for (final other in commonScales) other.fretPattern,
      ], random);

      return Question(
        prompt:
            'Which gap pattern builds the ${scale.name.toLowerCase()} scale?',
        kind: QuizKind.scales,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation:
            '${scale.fretPattern} frets between the degrees, and the gaps '
            'always add up to 12. ${scale.blurb}',
      );
    }(),
    Question(
      prompt:
          'Where does the ${scale.name.toLowerCase()} pattern start on the '
          'neck?',
      kind: QuizKind.scales,
      options: const [
        'on the note it is named after',
        'always on the low E string',
        'on the 5th fret, whatever the key',
        'on the highest open string',
      ],
      answerIndex: 0,
      explanation:
          'A pattern is a shape: move it so its first note lands on the root '
          'you want and it becomes that key. ${scale.spelledFrom(52)}',
    ),
  ],
  const Question(
    prompt: 'Which scale is usually the first one a guitarist learns?',
    kind: QuizKind.scales,
    options: ['minor pentatonic', 'harmonic minor', 'Mixolydian', 'Dorian'],
    answerIndex: 0,
    explanation:
        'Five notes, two per string, and no wrong ones. The minor pentatonic '
        'fits over most rock and blues backing tracks straight away.',
  ),
  const Question(
    prompt: 'What makes the blues scale different from the minor pentatonic?',
    kind: QuizKind.scales,
    options: [
      'one extra chromatic note',
      'one note fewer',
      'a raised root',
      'it starts on the 5th',
    ],
    answerIndex: 0,
    explanation:
        'It is the five pentatonic notes plus the flat 5th, six in total. '
        'That single passing note is the whole blues sound.',
  ),
];

/// Every question the written quiz can ask, built from the models: a new
/// chord, tuning or key group adds questions without touching this file.
List<Question> generatedQuizQuestions(math.Random random) {
  return [
    ..._shapeQuestions(random),
    ..._spellingQuestions(random),
    ..._intervalQuestions(random),
    ..._neckQuestions(random),
    ..._scaleQuestions(random),
    ...rhythmQuestions(random),
    ...tuningQuestions(random),
    ...keyQuestions(random),
    ...theoryQuestions(random),
  ];
}
