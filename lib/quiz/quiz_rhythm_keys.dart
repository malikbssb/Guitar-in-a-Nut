import 'dart:math' as math;

import '../models/chords.dart';
import '../models/notes.dart';
import 'quiz_question.dart';
import 'quiz_shapes.dart';

/// Rhythm, tuning, key and theory questions - the half of the written quiz
/// that is not about a note on the neck.
const _meters = <(String, String, String)>[
  ('4/4', '1 2 3 4', 'rock, pop and blues'),
  ('3/4', '1 2 3', 'waltzes and ballads'),
  ('6/8', '1 2 3 4 5 6', 'folk and slow blues'),
  ('2/4', '1 2', 'marches and punk'),
];

const _noteValues = <(String, String)>[
  ('whole note', 'four beats'),
  ('half note', 'two beats'),
  ('quarter note', 'one beat'),
  ('eighth note', 'half a beat'),
  ('dotted quarter note', 'one and a half beats'),
];

List<Question> rhythmQuestions(math.Random random) => [
  for (final (signature, count, where) in _meters) ...[
    () {
      final choice = poolOptions(signature.split('/').first, const [
        '2',
        '3',
        '4',
        '6',
        '12',
      ], random);

      return Question(
        prompt: 'How many beats does a bar of $signature hold?',
        kind: QuizKind.rhythm,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation:
            'The top number says how many, so $signature counts $count. You '
            'meet it in $where.',
      );
    }(),
    () {
      final choice = poolOptions(signature, const [
        '4/4',
        '3/4',
        '6/8',
        '2/4',
      ], random);

      return Question(
        prompt: 'Which meter counts "$count"?',
        kind: QuizKind.rhythm,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation: '$signature, the one you meet in $where.',
      );
    }(),
  ],
  for (final (value, length) in _noteValues)
    () {
      final choice = poolOptions(length, [
        for (final entry in _noteValues) entry.$2,
      ], random);

      return Question(
        prompt: 'In 4/4, how long does a $value last?',
        kind: QuizKind.rhythm,
        options: choice.options,
        answerIndex: choice.answerIndex,
        explanation: value == 'dotted quarter note'
            ? 'The dot adds half the note again: one beat plus half a beat. '
                  'It is the reason a lyric can start on the "and".'
            : 'A $value holds $length in 4/4, and four quarter notes fill '
                  'the bar.',
      );
    }(),
  const Question(
    prompt: 'What does the top line of a tab staff show?',
    kind: QuizKind.rhythm,
    options: [
      'the thin high E string',
      'the thick low E string',
      'whatever string is easiest',
      'the melody note only',
    ],
    answerIndex: 0,
    explanation:
        'Tab is drawn like the neck lying on your lap: the line closest to '
        'the floor, the high E, sits on top. Numbers are frets.',
  ),
  const Question(
    prompt: 'An arpeggio is a chord played...',
    kind: QuizKind.rhythm,
    options: [
      'one note after another',
      'with all six strings muted',
      'an octave lower than written',
      'as a strummed block',
    ],
    answerIndex: 0,
    explanation:
        'Same notes, no longer at the same time. Picking a chord apart is how '
        'fingerstyle songs sound like a melody and a bass at once.',
  ),
];

/// Open-string label the way the tuner writes it: the two E strings share a
/// letter, so they are told apart by size.
String _stringNote(Tuning tuning, int index) {
  final name = PitchNames.of(tuning.openMidis[index]);
  if (name != 'E') return name;
  return index <= 2 ? 'E (low)' : 'E (high)';
}

/// One question per tuning per string: the note the open string sounds.
Question _openStringQuestion(Tuning tuning, int string, math.Random random) {
  final midi = tuning.openMidis[string];
  final labels = [for (var i = 0; i < 6; i++) _stringNote(tuning, i)];
  final choice = nearOptions(labels[string], labels, random);

  return Question(
    prompt:
        'In ${tuning.name}, which note does the open '
        '${stringNumbers[string]} string play?',
    kind: QuizKind.tunings,
    options: choice.options,
    answerIndex: choice.answerIndex,
    explanation:
        'String ${stringNumbers[string]} is tuned to '
        '${PitchNames.withOctave(midi)}, '
        '${PitchNames.frequencyOf(midi).toStringAsFixed(1)} Hz. '
        '${tuning.hint}',
  );
}

List<Question> tuningQuestions(math.Random random) => [
  for (final tuning in tunings)
    for (var string = 0; string < 6; string++)
      _openStringQuestion(tuning, string, random),
  const Question(
    prompt: 'What changes when a guitar goes from E standard to Drop D?',
    kind: QuizKind.tunings,
    options: [
      'only the lowest string',
      'every string drops a whole step',
      'the top two strings',
      'the string order swaps',
    ],
    answerIndex: 0,
    explanation:
        'One string, two frets down: D2. The rest of the tuning is untouched, '
        'which is why every shape you know still works on five strings.',
  ),
  const Question(
    prompt: 'Why do players tune down a half step to Eb?',
    kind: QuizKind.tunings,
    options: [
      'singing the same lines gets easier',
      'the strings stay in tune better',
      'it makes the guitar louder',
      'chords become simpler to finger',
    ],
    answerIndex: 0,
    explanation:
        'Everything sits a semitone lower, so a key that is awkward to sing '
        'drops into reach. The tension on the neck drops with it.',
  ),
  const Question(
    prompt: 'What do open tunings like Open G or Open D give you for free?',
    kind: QuizKind.tunings,
    options: [
      'a full chord just by strumming all six strings',
      'more frets on the neck',
      'lighter string tension only',
      'the ability to skip tuning',
    ],
    answerIndex: 0,
    explanation:
        'The six open notes are the notes of one chord, which is why a slide '
        'or one flat finger across a fret turns the whole neck into a chord.',
  ),
];

List<Question> keyQuestions(math.Random random) => [
  for (final group in chordGroups) ...[
    () {
      final hit = group.chords[random.nextInt(group.chords.length)];
      final outsiders =
          allChords
              .where(
                (chord) =>
                    !groupsHolding(chord.name)
                        .any((other) => other.name == group.name),
              )
              .toList()
            ..shuffle(random);
      final options = [
        hit.chord.name,
        for (final chord in outsiders.take(3)) chord.name,
      ]..shuffle(random);

      return Question(
        prompt: 'Which of these chords belongs to ${group.name}?',
        kind: QuizKind.keys,
        options: options,
        answerIndex: options.indexOf(hit.chord.name),
        explanation:
            '${hit.chord.name} is the ${hit.degree} there, and it spells '
            '${hit.chord.spelledNotes()}. ${group.blurb}',
      );
    }(),
    for (final entry in group.chords)
      // Groups list a degree once per chord; sus4 and the like repeat, and a
      // question with three right answers is not a question.
      if (group.chords.where((other) => other.degree == entry.degree).length ==
          1)
        () {
          final choice = poolOptions(entry.chord.name, [
            for (final other in allChords) other.name,
          ], random);

          return Question(
            prompt: 'In ${group.name}, which chord is the ${entry.degree}?',
            kind: QuizKind.keys,
            options: choice.options,
            answerIndex: choice.answerIndex,
            explanation:
                '${entry.chord.name}: ${entry.chord.spelledNotes()}. '
                '${group.blurb}',
          );
        }(),
  ],
  const Question(
    prompt: 'Why do a major key and its relative minor use the same chords?',
    kind: QuizKind.keys,
    options: [
      'they are built from the same seven notes',
      'they share the same root',
      'minor chords always have one note fewer',
      'the tuning stays the same',
    ],
    answerIndex: 0,
    explanation:
        'C major and A minor both use only the white notes, just counted from '
        'a different starting point, so every chord fits in both.',
  ),
];

List<Question> theoryQuestions(math.Random random) => [
  const Question(
    prompt:
        'E major and E minor use almost the same shape. What makes them '
        'different?',
    kind: QuizKind.theory,
    options: ['the 3rd', 'the root', 'the 5th', 'the tuning'],
    answerIndex: 0,
    explanation:
        'Both are built on E and both have a B. One finger moves the 3rd from '
        'G# to G, and the mood changes completely.',
  ),
  const Question(
    prompt: 'A power chord is built from...',
    kind: QuizKind.theory,
    options: [
      'the root and its 5th',
      'the root and its 3rd',
      'the 3rd and the 5th',
      'three notes an octave apart',
    ],
    answerIndex: 0,
    explanation:
        'Root plus 5th, seven half steps apart. No 3rd means neither major '
        'nor minor, so nothing clashes when you add distortion.',
  ),
  const Question(
    prompt: 'Twelve frets up from any note is...',
    kind: QuizKind.theory,
    options: [
      'the same note, at twice the frequency',
      'the note a 5th above',
      'the next string over',
      'the same note, at half the frequency',
    ],
    answerIndex: 0,
    explanation:
        'An octave. The 12th fret harmonic rings the same note as the open '
        'string because its frequency is exactly double.',
  ),
  const Question(
    prompt:
        'The tuner reads 12 cents flat just under the note. Best way onto it?',
    kind: QuizKind.theory,
    options: [
      'keep going up, then settle back down onto the note',
      'slacken the string a full turn first',
      'leave it, flat is close enough',
      'tighten it another half turn and stop',
    ],
    answerIndex: 0,
    explanation:
        'Arrive at the note from below: the winding settles and holds. Tuning '
        'down onto a note leaves slack in the coil and it drifts flat again.',
  ),
  const Question(
    prompt: 'A# and Bb on a guitar are...',
    kind: QuizKind.theory,
    options: [
      'the same fret, spelled two ways',
      'a half step apart',
      'on different strings',
      'only both correct on a piano',
    ],
    answerIndex: 0,
    explanation:
        'Enharmonic notes: same fret, same frequency, different letter '
        'depending on the key. This app writes the sharp names.',
  ),
];
