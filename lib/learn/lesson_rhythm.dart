import 'package:flutter/material.dart';

import '../audio/string_audio.dart';
import '../models/notes.dart';
import 'lessons.dart';

/// The five reading pages between the shapes and the plan: tuning, counting,
/// note values, tab and the metronome.
List<Lesson> rhythmLessons({
  required List<int> open,
  required double beat,
  required VoidCallback onOpenTuner,
  required VoidCallback onOpenNeck,
}) {
  return [
    Lesson.reading(
      title: 'How to tune',
      blurb: 'One string at a time, always arriving from below.',
      icon: Icons.tune,
      blocks: [
        const Points([
          'Start with the thick low E and work up to the thin high E.',
          'Pluck, read the letter, then turn the peg slowly.',
          'Tightening the string raises the pitch, loosening lowers it.',
          'Approach the note from below: coming down from a sharp pitch makes '
              'the string slip and go flat again.',
          'New strings stretch for a day, so retune often at first.',
        ]),
        Prose(
          'The tuner shows the closest note and how far off it is. Red means '
          'keep going, green means you have it. If the letter is right but '
          'the number is wildly different, you are an octave away.',
        ),
        FactTable(
          columns: const ['String', 'Note', 'Frequency'],
          rows: [
            for (var i = 0; i < 6; i++)
              [
                '${stringNumbers[i]}',
                PitchNames.withOctave(open[i]),
                '${PitchNames.frequencyOf(open[i]).toStringAsFixed(1)} Hz',
              ],
          ],
        ),
        Hear([SoundAction('Hear the six open strings', () => playRun(open))]),
        OpenSection('Open the tuner', onOpenTuner),
      ],
    ),
    Lesson.reading(
      title: 'What are time signatures?',
      blurb: 'How many beats in a bar, and what a beat is worth.',
      icon: Icons.av_timer,
      blocks: [
        Prose(
          'Music is cut into bars. The two stacked numbers of a time '
          'signature tell you how many beats fit in one bar, and which kind '
          'of note gets one beat.',
        ),
        const FactTable(
          columns: ['Signature', 'Count', 'You meet it in'],
          rows: [
            ['4/4', '1 2 3 4', 'rock, pop, blues'],
            ['3/4', '1 2 3', 'waltzes, ballads'],
            ['6/8', '1 2 3 4 5 6', 'folk, slow blues'],
            ['2/4', '1 2', 'marches, punk'],
          ],
        ),
        Prose(
          'The top number is the one you feel: it is how many times you tap '
          'your foot before the pattern restarts, and the accent falls on the '
          '1. In 6/8 those six eighths are felt as two groups of three.',
        ),
        Hear([
          SoundAction('Hear a bar of 4/4', () => playMetronome(84, beats: 4)),
          SoundAction('Hear a waltz in 3/4', () => playMetronome(84, beats: 3)),
          SoundAction('Hear 6/8', () => playMetronome(84, beats: 6)),
        ]),
      ],
    ),
    Lesson.reading(
      title: 'How long is a note?',
      blurb: 'Whole, half, quarter, eighth, sixteenth.',
      icon: Icons.schedule,
      blocks: [
        Prose(
          'Note names describe length, not pitch. They come from how much of '
          'a whole note they are worth, and in 4/4 a whole note fills an '
          'entire bar.',
        ),
        const FactTable(
          columns: ['Name', 'Beats in 4/4', 'You count it as'],
          rows: [
            ['Whole', '4', 'one note held for the whole bar'],
            ['Half', '2', 'one - two'],
            ['Quarter', '1', 'one - two - three - four'],
            ['Eighth', '1/2', 'one - and - two - and'],
            ['Sixteenth', '1/4', 'one - e - and - a'],
          ],
        ),
        const Points([
          'A dot after a note adds half of it again: a dotted quarter is '
              '1 and a half beats.',
          'Two notes joined by a tie are played as one long note.',
          'Strumming uses the same maths: eighth notes mean the pick changes '
              'direction on every "and".',
        ]),
        Hear([
          SoundAction(
            'Hear a bar of quarter notes',
            () => playTimeline(barOf(1)),
          ),
          SoundAction(
            'Hear a bar of eighth notes',
            () => playTimeline(barOf(0.5)),
          ),
          SoundAction(
            'Hear a bar of sixteenth notes',
            () => playTimeline(barOf(0.25)),
          ),
          SoundAction(
            'Hear a dotted rhythm',
            () => playTimeline(const [1.5, 0.5, 1, 1]),
          ),
        ]),
      ],
    ),
    Lesson.reading(
      title: 'How to read tabs',
      blurb: 'Six lines, numbers for frets, read left to right.',
      icon: Icons.shortcut,
      blocks: [
        Prose(
          'Tablature draws the strings instead of the pitch. The line at the '
          'top is the thin high E, the line at the bottom is the thick low '
          'E. A number is the fret to press on that string, and 0 means play '
          'it open. Read from left to right.',
        ),
        const TabStaff([
          'e|-----------------------0-1-0----|',
          'B|--------------1-3---------------|',
          'G|------0-2-----------------------|',
          'D|--------------------------------|',
          'A|--------------------------------|',
          'E|--------------------------------|',
        ]),
        const Points([
          'h - hammer-on: pluck once, then land a finger on the next fret.',
          'p - pull-off: sound the higher note by pulling the finger off.',
          '/ and \\ - slide along the string to the next fret.',
          'b - bend: push the string until the pitch rises.',
          'x - mute: touch the string without fretting a note.',
        ]),
        Prose(
          'Tab tells you where to put your fingers, not how long to hold '
          'anything. Rhythm still comes from listening to the song.',
        ),
        Hear([
          SoundAction(
            'Hear this riff',
            () => playRun(const [55, 57, 60, 62, 64, 65, 64]),
          ),
        ]),
        OpenSection('Find those notes on the neck', onOpenNeck),
      ],
    ),
    Lesson.reading(
      title: 'How to use a metronome',
      blurb: 'Slow enough to be clean, then a little faster.',
      icon: Icons.timer,
      blocks: [
        Prose(
          'A metronome is not a test, it is a ruler. Practise against it and '
          'you hear the exact speed where a passage stops being clean, and '
          'that speed is the one to work on.',
        ),
        const Points([
          'Find the speed where you play it perfectly, then drop 10 bpm.',
          'Four clean takes in a row, and only then go up 5 bpm.',
          'Clap or tap the count first - the hands follow the foot.',
          'Set the clicks to eighth notes occasionally to catch uneven '
              'picking.',
          'Stop when your hands tense up. Speed is learned relaxed.',
        ]),
        Hear([
          SoundAction('Click at 60 bpm', () => playMetronome(60)),
          SoundAction('Click at 90 bpm', () => playMetronome(90)),
          SoundAction('Click at 120 bpm', () => playMetronome(120)),
          SoundAction('Two bars at 100 bpm', () => playMetronome(100, bars: 2)),
        ]),
      ],
    ),
  ];
}
