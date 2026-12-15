import 'notes.dart';

/// How a pattern gets its notes, which is the difference between a scale and
/// a mode.
enum ScaleKind {
  /// Notes chosen one at a time by ear, not derived from anything else.
  built,

  /// The major scale, which the seven modes are rotations of.
  reference,

  /// A rotation: the notes of one major scale with a different degree as home.
  rotation,

  /// A minor scale with one degree pushed up: neither a rotation nor free.
  altered,
}

/// A scale described the way guitarists actually learn it: the gap in frets
/// between one degree and the next. The gaps always add up to 12.
class GuitarScale {
  final String name;
  final String short;
  final String blurb;

  /// Frets between consecutive degrees, starting from the root.
  final List<int> steps;

  final ScaleKind kind;

  /// For a rotation, which degree of the major scale it starts on: 1 is the
  /// major scale itself, 6 is the relative minor. Null for the other kinds.
  final int? degree;

  /// The pattern that holds these exact notes under another name, and how far
  /// its root sits above this one. Minor pentatonic on A is major pentatonic
  /// on C, three frets up.
  final ({String pattern, int up})? twin;

  /// The chord or key this pattern is played over, which is what "which one do
  /// I pick" is actually asking.
  final String useOver;

  const GuitarScale({
    required this.name,
    required this.short,
    required this.blurb,
    required this.steps,
    required this.kind,
    required this.useOver,
    this.degree,
    this.twin,
  });

  /// Semitone distance of each degree of the major scale from its own root.
  static const majorIntervals = [0, 2, 4, 5, 7, 9, 11];

  /// Semitones above the root for every degree, root included.
  List<int> get intervals {
    final result = <int>[0];
    var running = 0;
    for (final step in steps) {
      running += step;
      result.add(running);
    }
    return result;
  }

  /// The notes of the scale, ending on the octave so it sounds finished.
  List<int> midisFrom(int rootMidi) => [
    for (final interval in intervals) rootMidi + interval,
  ];

  String get fretPattern => steps.map((step) => '$step').join(' - ');

  String spelledFrom(int rootMidi) =>
      midisFrom(rootMidi).map(PitchNames.withOctave).join(' ');

  /// The root note of the major scale this mode is cut from. Dorian on E is
  /// the D major scale starting on its second degree.
  int? parentMajorRoot(int rootMidi) => (degree == null || degree == 1)
      ? null
      : rootMidi - majorIntervals[degree! - 1];

  /// Another name for exactly these notes, as a pattern and a root.
  ({String pattern, int root})? sameNotesAs(int rootMidi) {
    final parent = parentMajorRoot(rootMidi);
    if (parent != null) return (pattern: 'Major', root: parent);
    final other = twin;
    return other == null
        ? null
        : (pattern: other.pattern, root: rootMidi + other.up);
  }

  /// One or two words for the overview tables on the lessons.
  String get kindWord => switch (kind) {
    ScaleKind.built => 'its own scale',
    ScaleKind.reference => 'the reference',
    ScaleKind.rotation => 'mode $degree',
    ScaleKind.altered => 'altered minor',
  };

  /// One line saying what the pattern is made of, for the badge on the cards.
  String get kindLine => switch (kind) {
    ScaleKind.built =>
      'A scale in the plain sense: ${steps.length} notes chosen by ear, not '
          'cut out of a bigger scale.',
    ScaleKind.reference =>
      'The reference. Every mode below is this exact pattern started on a '
          'different degree.',
    ScaleKind.rotation =>
      'A mode, not a new set of notes: degree $degree of the major scale '
          'treated as home.',
    ScaleKind.altered =>
      'Neither a free scale nor a mode: a minor scale with one degree '
          'changed.',
  };
}

/// The patterns a beginner meets in a lesson book, in the order that makes the
/// scale/mode split visible: three built by ear, then the major scale and all
/// seven of its rotations, then the altered minor.
const commonScales = <GuitarScale>[
  GuitarScale(
    name: 'Minor pentatonic',
    short: '5 notes',
    kind: ScaleKind.built,
    twin: (pattern: 'Major pentatonic', up: minorThird),
    useOver:
        'A song sitting on one minor chord, or a riff that never resolves. '
        'When you do not know the key, this is the safe guess.',
    blurb:
        'The first scale most players learn. Five notes, no clashing ones, '
        'so solos made of it always sound intentional.',
    steps: [3, 2, 2, 3, 2],
  ),
  GuitarScale(
    name: 'Major pentatonic',
    short: '5 notes',
    kind: ScaleKind.built,
    twin: (pattern: 'Minor pentatonic', up: 9),
    useOver:
        'The bright sibling: country lead, folk melodies, anything major and '
        'open where the minor version would sound gloomy.',
    blurb:
        'The major scale with the two notes that can clash taken out. Same '
        'five notes as minor pentatonic, three frets lower.',
    steps: [2, 2, 3, 2, 3],
  ),
  GuitarScale(
    name: 'Blues',
    short: '6 notes',
    kind: ScaleKind.built,
    useOver:
        'A 12-bar blues, or any dominant chord that wants to be pushed. The '
        'extra note is a passing tone, so land on it and leave quickly.',
    blurb:
        'Minor pentatonic plus one extra note, the flat 5th. That single '
        'chromatic passing note is the whole blues sound.',
    steps: [3, 2, 1, 1, 3, 2],
  ),
  GuitarScale(
    name: 'Major',
    short: 'ionian',
    kind: ScaleKind.reference,
    degree: 1,
    useOver:
        'The key itself. If a song is in G major, the G major scale is the '
        'list of notes every melody and chord in it is drawn from.',
    blurb:
        'The reference scale. Every other mode is this pattern started on a '
        'different note.',
    steps: [2, 2, 1, 2, 2, 2, 1],
  ),
  GuitarScale(
    name: 'Dorian',
    short: 'mode 2',
    kind: ScaleKind.rotation,
    degree: 2,
    useOver:
        'A minor chord that wants to lift: the ii of a major key, or a funk '
        'vamp on Am7. The natural minor with the note that makes it groove.',
    blurb:
        'Natural minor with a raised 6th: still dark, but it swings. The '
        'scale behind a lot of funk and folk.',
    steps: [2, 1, 2, 2, 2, 1, 2],
  ),
  GuitarScale(
    name: 'Phrygian',
    short: 'mode 3',
    kind: ScaleKind.rotation,
    degree: 3,
    useOver:
        'A minor chord with a flat 2nd right on top of it: flamenco, and the '
        'heavier kind of metal riff built on the low string.',
    blurb:
        'Minor with a half step above the root. That single fret of distance '
        'is what makes it sound Spanish or menacing.',
    steps: [1, 2, 2, 2, 1, 2, 2],
  ),
  GuitarScale(
    name: 'Lydian',
    short: 'mode 4',
    kind: ScaleKind.rotation,
    degree: 4,
    useOver:
        'A major chord that should feel floaty instead of settled: film '
        'themes, dreamy rock, the IV of a major key.',
    blurb:
        'Major with a raised 4th. One note sharper than the familiar scale, '
        'and it never quite lands home.',
    steps: [2, 2, 2, 1, 2, 2, 1],
  ),
  GuitarScale(
    name: 'Mixolydian',
    short: 'mode 5 / dominant',
    kind: ScaleKind.rotation,
    degree: 5,
    useOver:
        'The V chord of a major key, and any rock or country riff built on a '
        'dominant 7th. Major, but with the leading note flattened.',
    blurb:
        'Major with a flat 7th. Built for the V chord, which is why rock and '
        'country riffs live here.',
    steps: [2, 2, 1, 2, 2, 1, 2],
  ),
  GuitarScale(
    name: 'Natural minor',
    short: 'mode 6 / relative minor',
    kind: ScaleKind.rotation,
    degree: 6,
    useOver:
        'The minor of a major key: a song in C major is the same seven notes '
        'as A natural minor. Pick it when the song is sad and settles.',
    blurb:
        'The major scale with the 6th and 7th pulled down a half step. Sad, '
        'but in a calm way.',
    steps: [2, 1, 2, 2, 1, 2, 2],
  ),
  GuitarScale(
    name: 'Locrian',
    short: 'mode 7',
    kind: ScaleKind.rotation,
    degree: 7,
    useOver:
        'Rarely a whole song: it is the scale inside a minor 7 flat 5 chord, '
        'so it shows up for one bar of a jazz ii-V, then leaves.',
    blurb:
        'Minor with a flat 2nd and a flat 5th. The flattened 5th removes the '
        'perfect 5th, which is why nothing feels grounded.',
    steps: [1, 2, 2, 1, 2, 2, 2],
  ),
  GuitarScale(
    name: 'Harmonic minor',
    short: 'classical tension',
    kind: ScaleKind.altered,
    useOver:
        'A minor key that wants a strong pull back to home, or neo-classical '
        'shred. Over the tonic minor chord, not the iv or the v.',
    blurb:
        'Natural minor with a raised 7th. That big gap before the octave is '
        'what makes it sound so dramatic.',
    steps: [2, 1, 2, 2, 1, 3, 1],
  ),
];

/// Looks a pattern up by name so a lesson or a quiz never has to remember
/// where it sits in [commonScales].
GuitarScale scaleNamed(String name) =>
    commonScales.firstWhere((scale) => scale.name == name);

/// Keeps a chosen pitch class inside the octave the app demos scales in, so
/// picking a root never walks the highlight off the neck.
int scaleRootMidi(int pitchClass, {required int around}) =>
    around + ((pitchClass - around % 12 + 12) % 12);

/// The note a mode sits on when the major scale it is cut from starts on
/// [parentRoot]: the 6th degree of C major is A.
String homeNoteOf(GuitarScale mode, {int parentRoot = 60}) =>
    PitchNames.of(parentRoot + GuitarScale.majorIntervals[mode.degree! - 1]);

/// The major scale and its six rotations on this page, degree first, so the
/// modal family can be shown as one list.
List<GuitarScale> get majorModes => [
  for (final scale in commonScales)
    if (scale.degree != null) scale,
]..sort((a, b) => a.degree!.compareTo(b.degree!));
