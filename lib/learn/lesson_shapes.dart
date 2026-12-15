import 'package:flutter/material.dart';

import '../audio/string_audio.dart';
import '../models/chords.dart';
import '../models/scales.dart';
import 'lessons.dart';

/// The two shape pages: what a chord is, and what a scale is.
List<Lesson> shapeLessons({
  required List<int> open,
  required int lowRoot,
  required ChordShape c,
  required List<int> strumMidis,
  required double beat,
  required VoidCallback onOpenChords,
  required VoidCallback onOpenNeck,
  required VoidCallback onOpenQuiz,
}) {
  return [
    Lesson.reading(
      title: 'What is a chord?',
      blurb:
          'The shape, the notes, and the two ways to play it: strummed or '
          'one note at a time.',
      icon: Icons.grid_view,
      blocks: [
        Prose(
          'A chord is three or more notes ringing together. On guitar you '
          'press a shape with the left hand and strum: the shape has a name, '
          'and the same name follows it wherever it sits on the neck.',
        ),
        const Points([
          'The note the shape is named after is the root.',
          'The 3rd decides the mood: a minor 3rd (3 frets) sounds sad, a '
              'major 3rd (4 frets) sounds bright.',
          'The 5th (7 frets above the root) just makes it stable.',
          'Drop the 3rd and you have a power chord: huge, and neither major '
              'nor minor.',
        ]),
        FactTable(
          columns: const ['Shape', 'Notes that ring', 'Strings'],
          rows: [
            for (final name in ['E', 'Em', 'A', 'Am', 'C', 'G', 'D'])
              [
                name,
                chordShape(name).spelledNotes(),
                '${chordShape(name).soundingMidis(open).length}',
              ],
          ],
        ),
        Hear([
          SoundAction(
            'Hear E major',
            () => playChord(chordShape('E').soundingMidis(open)),
          ),
          SoundAction(
            'Hear E minor',
            () => playChord(chordShape('Em').soundingMidis(open)),
          ),
          SoundAction(
            'Hear C one note at a time',
            () => playRun(c.soundingMidis(open)),
          ),
        ]),
        const SubHeading('Arpeggios: the same chord, opened up'),
        Prose(
          'Strummed, the notes of a chord hit at almost the same instant. '
          'Played one at a time they form an arpeggio, and suddenly the same '
          'chord sounds like a melody.',
        ),
        const Points([
          'Fingerstyle: thumb takes the bass, other fingers take the words.',
          'Travis picking alternates a bass note on 1 and 3 with the middle '
              'strings on 2 and 4.',
          'Any chord can be picked slowly to find out what it is made of.',
        ]),
        Hear([
          SoundAction(
            'Hear C strummed',
            () => playChord(c.soundingMidis(open)),
          ),
          SoundAction(
            'Hear C as an arpeggio',
            () => playRun(c.soundingMidis(open)),
          ),
          SoundAction(
            'Hear a bass-and-strings pattern',
            () => playRun(const [40, 59, 55, 52, 45, 59, 52, 55]),
          ),
        ]),
        const SubHeading('Strumming patterns'),
        Prose(
          'A pattern says which strokes land on which count. Down-strokes '
          'usually take the beats, up-strokes the "and" between them. Leave '
          'a stroke out and keep the hand moving: the missing strums are what '
          'make a groove breathe.',
        ),
        const FactTable(
          columns: ['Count', '1', 'and', '2', 'and', '3', 'and', '4', 'and'],
          rows: [
            ['All down', 'D', '-', 'D', '-', 'D', '-', 'D', '-'],
            ['Steady eighths', 'D', 'U', 'D', 'U', 'D', 'U', 'D', 'U'],
            ['The classic', 'D', '-', 'D', 'U', '-', 'U', 'D', 'U'],
            ['Folk swing', 'D', '-', 'U', 'U', 'D', '-', 'U', ''],
          ],
        ),
        Prose(
          'The same pattern over a different chord is a different song. Keep '
          'the count out loud while you play - the hand learns the words.',
        ),
        Hear([
          SoundAction(
            'Hear all down-strokes',
            () => playStrumPattern(strumMidis, [0, beat, 2 * beat, 3 * beat]),
          ),
          SoundAction(
            'Hear steady eighth notes',
            () => playStrumPattern(strumMidis, [
              0,
              -0.5 * beat,
              beat,
              -1.5 * beat,
              2 * beat,
              -2.5 * beat,
              3 * beat,
              -3.5 * beat,
            ]),
          ),
          SoundAction(
            'Hear the classic pattern',
            () => playStrumPattern(strumMidis, [
              0,
              beat,
              -1.5 * beat,
              -2.5 * beat,
              3 * beat,
              -3.5 * beat,
            ]),
          ),
        ]),
        OpenSection('Practise the shapes in CHORDS / SCALES', onOpenChords),
        OpenSection('See the notes on the neck', onOpenNeck),
        OpenSection('Check yourself in the quiz', onOpenQuiz),
      ],
    ),
    Lesson.reading(
      title: 'What is a scale?',
      blurb:
          'The notes a song is allowed to use, in order - and why half of '
          'them are really modes.',
      icon: Icons.linear_scale,
      blocks: [
        Prose(
          'A scale is a run of notes that belong together. A song is usually '
          'written in one of them, its key, and a solo is made by walking up '
          'and down that same list.',
        ),
        Prose(
          'Only the gaps matter. The same pattern, started one fret higher, '
          'gives the same scale with a different name - which is why guitar '
          'players think in shapes instead of note names.',
        ),
        FactTable(
          columns: const [
            'Pattern',
            'Frets between degrees',
            'Notes',
            'What '
                'it is',
          ],
          rows: [
            for (final scale in commonScales)
              [
                scale.name,
                scale.fretPattern,
                '${scale.steps.length}',
                scale.kindWord,
              ],
          ],
        ),
        const SubHeading('Scales and modes are two different ideas'),
        Prose(
          'A scale is any list of notes with a rule behind it. The first three '
          'rows above are scales in that plain sense: five or six notes picked '
          'by ear because none of them fight the chord underneath. Nobody '
          'derived them from anything.',
        ),
        Prose(
          'A mode is a rotation. You take a scale that already exists, keep '
          'every single note, and agree to treat a different note as home. The '
          'seven modes below all ARE the major scale, just started on degrees '
          '1 to 7. Nothing is added, nothing is removed, and yet the pattern '
          'of whole and half steps lands in a new order, so the mood changes.',
        ),
        Prose(
          'Harmonic minor is neither of those things: it is natural minor with '
          'one degree pushed up a half step. Lesson books call all eleven of '
          'these "scales" and nobody is arrested, but the mode ones behave '
          'differently - they come in families of seven that share one set of '
          'notes.',
        ),
        const SubHeading('The seven modes of one key'),
        Prose(
          'Read the home note column as C major, which has no sharps and no '
          'flats. All seven rows are those same seven notes. The only thing '
          'that changes is which one feels like home, and that decides the '
          'name you say out loud.',
        ),
        FactTable(
          columns: const ['Degree', 'In C major', 'Mode', 'Where it fits'],
          rows: [
            for (final mode in majorModes)
              ['${mode.degree}', homeNoteOf(mode), mode.name, mode.useOver],
          ],
        ),
        Hear([
          SoundAction(
            'Hear C major, the reference',
            () => playRun(scaleNamed('Major').midisFrom(_cNear(lowRoot))),
          ),
          SoundAction(
            'Hear A natural minor: same seven notes, new home',
            () =>
                playRun(scaleNamed('Natural minor').midisFrom(_aNear(lowRoot))),
          ),
          SoundAction(
            'Hear D Dorian: the same seven notes again',
            () => playRun(scaleNamed('Dorian').midisFrom(_dNear(lowRoot))),
          ),
        ]),
        const SubHeading('Which one to pick for the key being played'),
        const Points([
          'The song is major and settles home: the major scale on its tonic.',
          'The song is sad but calm: natural minor on the 6th degree. A song '
              'in C major and a song in A minor use the very same notes.',
          'A minor riff that swings instead of moping: Dorian, the 2nd degree.',
          'A dominant 7th chord, or a rock riff that refuses to resolve: '
              'Mixolydian, the 5th degree.',
          'Major, but floaty and unresolved: Lydian, the 4th degree.',
          'Minor with a Spanish or menacing edge, a half step above the root: '
              'Phrygian, the 3rd degree.',
          'One bar of a jazz ii-V over a minor 7 flat 5: Locrian, the 7th.',
          'You do not know the key and need to solo now: minor pentatonic on '
              'the note the riff is sitting on.',
        ]),
        const SubHeading('And the root note only relabels things'),
        Prose(
          'Pick any pattern, memorise its frets, then slide it. Two frets up '
          'turns A minor pentatonic into C minor pentatonic - the shape, the '
          'gaps, the feel are untouched. That is why the two buttons below '
          'sound identical even though the names do not: the same five notes, '
          'seen from two different roots.',
        ),
        Hear([
          SoundAction(
            'Hear A minor pentatonic',
            () => playRun(
              scaleNamed('Minor pentatonic').midisFrom(_aNear(lowRoot)),
            ),
          ),
          SoundAction(
            'Hear the same notes as C major pentatonic',
            () => playRun(
              scaleNamed('Major pentatonic').midisFrom(_cNear(lowRoot)),
            ),
          ),
          SoundAction(
            'Hear the blues scale',
            () => playRun(scaleNamed('Blues').midisFrom(_aNear(lowRoot))),
          ),
        ]),
        OpenSection('Hear every scale in CHORDS / SCALES', onOpenChords),
        OpenSection('Light a scale up on the neck', onOpenNeck),
      ],
    ),
  ];
}

/// The three roots the mode demos are built around, all inside the octave the
/// lessons play in.
int _cNear(int around) => scaleRootMidi(0, around: around);

int _aNear(int around) => scaleRootMidi(9, around: around);

int _dNear(int around) => scaleRootMidi(2, around: around);
