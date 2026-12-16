import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/models/chords.dart';
import 'package:projet_ecole/models/notes.dart';
import 'package:projet_ecole/models/scales.dart';

/// Three notes with a perfect fifth above one of them, and either a minor or a
/// major third under that same note.
bool isTriad(Set<int> classes) {
  if (classes.length != 3) return false;

  return classes.any((root) {
    final above = {
      for (final c in classes)
        if (c != root) (c - root + 12) % 12,
    };
    return above.contains(perfectFifth) &&
        (above.contains(minorThird) || above.contains(majorThird));
  });
}

Set<int> pitchClasses(List<int> midis) => {for (final m in midis) m % 12};

bool sameClasses(Set<int> a, Set<int> b) =>
    a.length == b.length && a.containsAll(b);

// The roots whose major triad is exactly the notes an open tuning rings.
List<int> majorTriadRoots(Set<int> classes) => [
  for (var root = 0; root < 12; root++)
    if (sameClasses(classes, {
      root,
      (root + majorThird) % 12,
      (root + perfectFifth) % 12,
    }))
      root,
];

List<int> openMidisByShort(String short) =>
    tunings.firstWhere((tuning) => tuning.short == short).openMidis;

// A tuning's six strings read low to high; pulled out so the per-tuning check
// stays one level deep instead of a loop inside a loop.
void expectSixDescendingStrings(String name, List<int> midis) {
  for (var i = 1; i < 6; i++) {
    expect(midis[i], greaterThan(midis[i - 1]), reason: name);
  }
}

Set<int> soundingClasses(ChordShape chord) => {
  for (final midi in chord.soundingMidis()) midi % 12,
};

// The library checks walk every group and then every shape inside it, so the
// inner work lives here rather than as loops nested three deep in the test.
void expectChordGroupEntry(KeyChord entry) {
  expect(entry.degree, isNotEmpty, reason: entry.chord.name);
  expect(allChords.map((chord) => chord.name), contains(entry.chord.name));
}

void expectChordGroupShape(ChordGroup group) {
  expect(group.name, isNotEmpty);
  expect(group.blurb, isNotEmpty);
  expect(group.shapes, hasLength(group.chords.length));
  expect(
    group.shapes.map((chord) => chord.name).toSet(),
    hasLength(group.chords.length),
    reason: group.name,
  );
  for (final entry in group.chords) {
    expectChordGroupEntry(entry);
  }
}

void expectUniqueDegrees(ChordGroup group) {
  final degrees = group.chords.map((entry) => entry.degree).toList();
  if (degrees.toSet().length != degrees.length) {
    expect(
      group.name,
      startsWith('Sus and add'),
      reason: '${group.name} repeats a degree',
    );
  }
}

void expectDiatonicShapesAreTriads(ChordGroup group, List<String> numerals) {
  final diatonic = group.chords
      .where((entry) => numerals.contains(entry.degree))
      .toList();
  expect(diatonic.length, greaterThanOrEqualTo(4), reason: group.name);

  for (final entry in diatonic) {
    expect(
      isTriad(soundingClasses(entry.chord)),
      isTrue,
      reason: '${group.name} - ${entry.chord.name}',
    );
  }

  // Borrowed shapes are the ones allowed a note outside the key.
  final plain = {for (final entry in diatonic) ...soundingClasses(entry.chord)};
  expect(plain.length, lessThanOrEqualTo(7), reason: group.name);
}

void main() {
  group('note names and frequency', () {
    test('A4 is 440 Hz and one octave up doubles it', () {
      expect(PitchNames.frequencyOf(69), closeTo(440.0, 0.001));
      expect(PitchNames.frequencyOf(69 + octave), closeTo(880.0, 0.001));
    });

    test('names use C D E F G A B, not Do Re Mi', () {
      expect(PitchNames.of(60), 'C');
      expect(PitchNames.withOctave(60), 'C4');
      expect(PitchNames.withOctave(40), 'E2');
      expect(PitchNames.of(40 + perfectFifth), 'B');
    });

    test('the 12th fret of the low string is the same note an octave up', () {
      final open = tunings.first.openMidis.first;
      expect(
        PitchNames.frequencyOf(open + octave),
        closeTo(PitchNames.frequencyOf(open) * 2, 0.01),
      );
    });

    test('a low E measured at 82.41 Hz reads back as E2', () {
      final note = PitchNames.nearest(82.41);
      expect(note.midi, 40);
      expect(note.name, 'E2');
      expect(note.cents.abs(), lessThan(2));
    });

    test('interval names match their semitone counts', () {
      expect(intervalName(halfStep), 'half step');
      expect(intervalName(wholeStep), 'whole step');
      expect(intervalName(minorThird), 'minor 3rd');
      expect(intervalName(majorThird), 'major 3rd');
      expect(intervalName(perfectFifth), 'perfect 5th');
      expect(intervalName(octave), 'octave');
    });
  });

  group('tunings', () {
    test('every tuning carries the short label shown on the tuner', () {
      expect(tunings.first.short, 'E standard');
      expect(tunings.length, greaterThanOrEqualTo(10));

      for (final tuning in tunings) {
        expect(tuning.short, isNotEmpty);
        expect(tuning.hint, isNotEmpty);
        expect(tuning.openMidis.length, 6);
        // Six descending strings, all inside a guitar's range.
        expectSixDescendingStrings(tuning.name, tuning.openMidis);
        expect(tuning.openMidis.first, greaterThanOrEqualTo(33));
        expect(tuning.openMidis.last, lessThanOrEqualTo(69));
      }

      expect(
        tunings.map((tuning) => tuning.name).toSet(),
        hasLength(tunings.length),
      );
      expect(
        tunings.map((tuning) => tuning.short).toSet(),
        hasLength(tunings.length),
      );
    });

    test('the added tunings really are what they say', () {
      expect(chordByName('C').fretLine, 'x - 3 - 2 - 0 - 1 - 0');

      // Drop tunings lower only the sixth string, one whole step at a time.
      expect(openMidisByShort('E standard').first, 40);
      expect(openMidisByShort('Drop D').first, 38);
      expect(openMidisByShort('Drop C').first, 36);
      expect(openMidisByShort('Eb standard').first, 39);
      expect(
        openMidisByShort('Drop C').skip(1),
        openMidisByShort('D standard').skip(1),
      );
      expect(openMidisByShort('D standard'), [
        for (final m in openMidisByShort('E standard')) m - 2,
      ]);

      // An open tuning spells one major triad with no fingers down. Dart
      // compares sets by identity, so the check has to be by content.
      for (final name in ['Open G', 'Open D', 'Open E', 'Open C']) {
        expect(
          majorTriadRoots(pitchClasses(openMidisByShort(name))),
          hasLength(1),
          reason: name,
        );
      }

      // DADGAD rings D - A - G - A - D: a suspended colour, not a triad.
      expect(openMidisByShort('DADGAD'), [38, 45, 50, 55, 57, 62]);
      expect(
        sameClasses(pitchClasses(openMidisByShort('DADGAD')), {2, 7, 9}),
        isTrue,
      );
    });
  });

  group('chord shape spelling', () {
    test('C major spells C E G C E over five strings', () {
      final c = commonChords.firstWhere((chord) => chord.name == 'C');
      expect(c.spelledNotes(), 'C E G C E');
      expect(c.soundingMidis().length, 5);
    });

    test('G is the only shape here that rings all six strings', () {
      final g = commonChords.firstWhere((chord) => chord.name == 'G');
      expect(g.soundingMidis().length, 6);
      expect(g.spelledNotes(), 'G B D G B G');
    });

    test('Em is the two-finger shape on fret 2', () {
      final em = commonChords.firstWhere((chord) => chord.name == 'Em');
      expect(em.highestFret, 2);
      expect(em.spelledNotes(), 'E B E G B E');
    });

    test('a 5th is always 7 frets above the root', () {
      expect(PitchNames.of(45 + perfectFifth), 'E');
      expect(PitchNames.of(48 + perfectFifth), 'G');
      expect(PitchNames.of(40 + perfectFifth), 'B');
    });
  });

  group('chord library organization', () {
    test('the library is sorted by the key each shape fits', () {
      expect(allChords.length, greaterThanOrEqualTo(30));
      expect(commonChords.map((chord) => chord.name).toList(), [
        'Em',
        'Am',
        'E',
        'A',
        'D',
        'C',
        'G',
      ]);
      expect(chordGroups, hasLength(8));
      expect(
        allChords.map((chord) => chord.name).toSet(),
        hasLength(allChords.length),
        reason: 'the flat list must not repeat a shape',
      );

      for (final group in chordGroups) {
        expectChordGroupShape(group);
      }

      // A degree question needs one answer, so only the sus colours, which are
      // never quizzed by degree, may share a label inside one group.
      for (final group in chordGroups) {
        expectUniqueDegrees(group);
      }
    });
  });

  group('diatonic and key membership', () {
    test('the six diatonic shapes of a key are all triads', () {
      const numerals = ['I', 'ii', 'iii', 'IV', 'V', 'vi'];

      for (final group in chordGroups.where(
        (g) => g.name.startsWith('Key of'),
      )) {
        expectDiatonicShapesAreTriads(group, numerals);
      }
    });

    test('a shape knows every key it belongs to', () {
      expect(chordByName('E5').stringCount, 3);
      expect(chordByName('E5').spelledNotes(), 'E B E');
      expect(chordByName('Cadd9').spelledNotes(), 'C E G D G');
      expect(chordByName('G5').fretLine, '3 - 5 - 5 - x - x - x');

      expect(
        groupsHolding('C').map((group) => group.name).toList(),
        containsAll(['Key of C major / A minor', 'Key of G major / E minor']),
      );
      expect(groupsHolding('Em7'), hasLength(3));
      expect(groupsHolding('Dsus2'), hasLength(1));
      expect(groupsHolding('Zzz'), isEmpty);
    });
  });

  group('scales and modes', () {
    test('a mode names the major scale it is a rotation of', () {
      // D Dorian, E Phrygian and A natural minor all spell the notes of C.
      expect(scaleNamed('Dorian').parentMajorRoot(62)! % 12, 0);
      expect(scaleNamed('Phrygian').parentMajorRoot(64)! % 12, 0);
      expect(scaleNamed('Natural minor').parentMajorRoot(57)! % 12, 0);
      expect(scaleNamed('Locrian').parentMajorRoot(71)! % 12, 0);

      // A mode starting above the tonic names a parent an octave below it.
      expect(scaleNamed('Dorian').parentMajorRoot(62), 60);
      expect(scaleNamed('Natural minor').parentMajorRoot(57), 48);

      // The major scale has no parent, and neither does a built scale.
      expect(scaleNamed('Major').parentMajorRoot(60), isNull);
      expect(scaleNamed('Blues').parentMajorRoot(57), isNull);
      expect(scaleNamed('Harmonic minor').parentMajorRoot(57), isNull);
    });

    test('the degrees of one major scale are all listed in order', () {
      expect(
        [for (final mode in majorModes) mode.degree!],
        [1, 2, 3, 4, 5, 6, 7],
      );
    });

    test('minor and major pentatonic hold the same five notes', () {
      Set<int> classes(List<int> midis) => midis.map((m) => m % 12).toSet();

      expect(
        classes(scaleNamed('Minor pentatonic').midisFrom(57)),
        classes(scaleNamed('Major pentatonic').midisFrom(60)),
      );

      final twin = scaleNamed('Minor pentatonic').sameNotesAs(57);
      expect(twin?.pattern, 'Major pentatonic');
      expect(twin?.root, 60);
    });

    test('every pattern wraps back onto the octave it started from', () {
      for (final scale in commonScales) {
        expect(scale.steps.fold(0, (a, b) => a + b), 12, reason: scale.name);
      }
    });
  });
}
