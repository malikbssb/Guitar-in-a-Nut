import '../models/chords.dart';
import 'quiz_level.dart';

/// What a question tests, so one round never turns into ten interval questions.
enum QuizKind {
  shapes('Chord shapes'),
  spelling('Note spelling'),
  intervals('Intervals'),
  neck('The neck'),
  scales('Scales'),
  rhythm('Rhythm'),
  tunings('Tunings'),
  keys('Keys'),
  theory('Theory');

  const QuizKind(this.label);

  final String label;
}

class Question {
  final String prompt;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final QuizKind kind;

  /// When set, the quiz draws this shape above the question.
  final ChordShape? diagram;

  const Question({
    required this.prompt,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.kind,
    this.diagram,
  });

  /// Which tier of the site this question belongs to: 0 is the first week,
  /// 1 is the middle, 2 is the sharp end. Derived from what the question
  /// actually asks, so a new chord or tuning sorts itself in.
  int get tier => questionTier(this);

  String get answer => options[answerIndex];
}

/// The rule behind [Question.tier].
int questionTier(Question question) {
  final chord = question.diagram;
  if (chord != null) return chordTier(chord);

  final answer = question.options[question.answerIndex];

  // Reading a note off a string and a fret. The first five frets are the
  // beginner's ground; past them the neck starts to cost something.
  if (question.kind == QuizKind.neck) {
    final fret = int.tryParse(
      RegExp(r'at fret (\d+)').firstMatch(question.prompt)?.group(1) ?? '',
    );
    return fret == null
        ? 1
        : fret <= 5
        ? 0
        : 1;
  }

  // Naming the note above another one is arithmetic, even when the answer is
  // a bare note name.
  if (question.kind == QuizKind.intervals) {
    if (answer == 'half step' || answer == 'whole step') return 0;
    if (answer.contains('7') || answer.contains('9') || answer.contains('6')) {
      return 2;
    }
    return 1;
  }

  if (isBasicAnswer(answer)) return 0;

  return switch (question.kind) {
    QuizKind.shapes || QuizKind.spelling => 1,
    QuizKind.scales =>
      answer == 'minor pentatonic' || answer == 'major' ? 1 : 2,
    QuizKind.tunings =>
      answer.startsWith('Standard')
          ? 0
          : answer.startsWith('Open') || answer.contains('DADGAD')
          ? 2
          : 1,
    QuizKind.keys || QuizKind.rhythm || QuizKind.theory => 2,
    QuizKind.neck || QuizKind.intervals => 1,
  };
}

/// How many questions one round asks, out of a pool of several hundred.
const int quizLength = 10;
