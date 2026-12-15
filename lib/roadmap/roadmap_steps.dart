import 'package:flutter/material.dart';

/// Where a step of the plan sends the reader.
class RoadmapLink {
  final String label;
  final VoidCallback onTap;
  final IconData icon;

  const RoadmapLink(this.label, this.onTap, this.icon);
}

/// One step of the from-scratch plan: its number, the plain English keys the
/// card translates at render time, and the pages that teach it.
class RoadmapStep {
  final int number;
  final String title;
  final String text;
  final List<RoadmapLink> links;

  const RoadmapStep({
    required this.number,
    required this.title,
    required this.text,
    required this.links,
  });
}

/// The pages every step can point at, so the data below stays one expression
/// per link instead of reaching into the screen.
class RoadmapTargets {
  final VoidCallback chords;
  final VoidCallback neck;
  final VoidCallback quiz;
  final VoidCallback earTraining;
  final VoidCallback metronome;
  final ValueChanged<int> lesson;

  const RoadmapTargets({
    required this.chords,
    required this.neck,
    required this.quiz,
    required this.earTraining,
    required this.metronome,
    required this.lesson,
  });
}

/// The four steps, in the order a beginner should take them.
List<RoadmapStep> roadmapSteps(RoadmapTargets to) {
  return [
    RoadmapStep(
      number: 1,
      title: 'Four or five chord shapes',
      text:
          'C, G, D, A, E, Am and Em cover thousands of songs. Learn the '
          'shapes, then learn to move between two of them without stopping. '
          'A chord is only useful once your hand finds it without looking.',
      links: [
        RoadmapLink('Open the chord shapes', to.chords, Icons.grid_view),
        RoadmapLink(
          'What is a chord?',
          () => to.lesson(1),
          Icons.school_outlined,
        ),
      ],
    ),
    RoadmapStep(
      number: 2,
      title: 'Finger independence and dexterity',
      text:
          'The fingers do not obey yet, and that is normal. Slow, clean '
          'repetition is the only training: one note per string, each note '
          'heard clearly, hands relaxed. Speed is a side effect of accuracy, '
          'never the other way round.',
      links: [
        RoadmapLink('Walk the notes on the neck', to.neck, Icons.linear_scale),
        RoadmapLink('How to read tabs', () => to.lesson(6), Icons.shortcut),
      ],
    ),
    RoadmapStep(
      number: 3,
      title: 'A few basic scales',
      text:
          'Minor pentatonic first, then the major scale. A scale is one shape '
          'you can slide anywhere on the neck, and it is what solos, riffs '
          'and single-note lines are cut from.',
      links: [
        RoadmapLink('Hear every scale', to.chords, Icons.linear_scale),
        RoadmapLink(
          'What is a scale?',
          () => to.lesson(2),
          Icons.school_outlined,
        ),
        RoadmapLink(
          'Light up a scale on the neck',
          to.neck,
          Icons.brightness_1_outlined,
        ),
      ],
    ),
    RoadmapStep(
      number: 4,
      title: 'Rhythm, with a metronome',
      text:
          'Strumming patterns, down-strokes on the beats and a count out '
          'loud. Then play against a click: it is the only honest way to '
          'hear whether you are actually together with the beat.',
      links: [
        RoadmapLink('Strumming and arpeggios', () => to.lesson(1), Icons.waves),
        RoadmapLink(
          'What are time signatures?',
          () => to.lesson(4),
          Icons.av_timer,
        ),
        RoadmapLink(
          'How to use a metronome',
          () => to.lesson(7),
          Icons.school_outlined,
        ),
        RoadmapLink('Open the metronome', to.metronome, Icons.speed),
      ],
    ),
  ];
}

/// The two links under the closing frame.
List<RoadmapLink> roadmapChecks(RoadmapTargets to) {
  return [
    RoadmapLink('Take the quiz', to.quiz, Icons.quiz_outlined),
    RoadmapLink('Train your ears', to.earTraining, Icons.hearing),
  ];
}
