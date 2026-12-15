import 'package:flutter/material.dart';

import '../models/chords.dart';
import '../models/notes.dart';
import 'lesson_intro.dart';
import 'lesson_rhythm.dart';
import 'lesson_shapes.dart';

/// One "hear it" control inside a lesson.
class SoundAction {
  final String label;
  final VoidCallback play;

  const SoundAction(this.label, this.play);
}

/// The blocks a lesson page can be built from, so the writing stays in one
/// file and the layout stays in one widget.
sealed class LessonBlock {
  const LessonBlock();
}

class Prose extends LessonBlock {
  final String text;

  const Prose(this.text);
}

/// A title inside one lesson, used where a page covers more than one idea.
class SubHeading extends LessonBlock {
  final String text;

  const SubHeading(this.text);
}

class Points extends LessonBlock {
  final List<String> items;

  const Points(this.items);
}

class FactTable extends LessonBlock {
  final List<String> columns;
  final List<List<String>> rows;

  const FactTable({required this.columns, required this.rows});
}

/// A tab example, drawn exactly as it is written on paper.
class TabStaff extends LessonBlock {
  final List<String> lines;

  const TabStaff(this.lines);
}

class Hear extends LessonBlock {
  final List<SoundAction> actions;

  const Hear(this.actions);
}

class OpenSection extends LessonBlock {
  final String label;
  final VoidCallback onTap;

  const OpenSection(this.label, this.onTap);
}

class Lesson {
  final String title;
  final String blurb;
  final IconData icon;

  /// Lessons that need real interaction (the notes page) bring their own
  /// body instead of a list of blocks.
  final Widget Function(BuildContext context)? body;
  final List<LessonBlock> blocks;

  const Lesson._({
    required this.title,
    required this.blurb,
    required this.icon,
    required this.blocks,
    this.body,
  });

  static Lesson interactive({
    required String title,
    required String blurb,
    required IconData icon,
    required Widget Function(BuildContext context) body,
  }) => Lesson._(
    title: title,
    blurb: blurb,
    icon: icon,
    blocks: const [],
    body: body,
  );

  static Lesson reading({
    required String title,
    required String blurb,
    required IconData icon,
    required List<LessonBlock> blocks,
  }) => Lesson._(title: title, blurb: blurb, icon: icon, blocks: blocks);
}

/// A shape from the CHORDS page, by name.
ChordShape chordShape(String name) =>
    commonChords.firstWhere((shape) => shape.name == name);

/// The strumming lessons ride on a shape that rings all six strings.
List<int> sixStringChord(Tuning tuning) =>
    chordShape('G').soundingMidis(tuning.openMidis);

/// A full 4/4 bar chopped into notes of `length` beats.
List<double> barOf(double length) => [
  for (var t = 0.0; t < 4 - 1e-9; t += length) length,
];

/// Where the from-scratch plan sits inside [learnLessons], for anything that
/// has to open a lesson by number rather than by tapping the card.
const int roadmapLessonIndex = 8;

/// Everything the LEARN tab offers, in the order a beginner should meet it.
/// The pages themselves live in [introLessons], [shapeLessons],
/// [rhythmLessons] and [planLessons].
List<Lesson> learnLessons({
  required Tuning tuning,
  required VoidCallback onOpenTuner,
  required VoidCallback onOpenChords,
  required VoidCallback onOpenNeck,
  required VoidCallback onOpenQuiz,
  required VoidCallback onOpenEarTraining,
  required VoidCallback onOpenMetronome,
  required ValueChanged<int> onOpenLesson,
}) {
  final open = tuning.openMidis;

  return [
    ...introLessons(onOpenTuner: onOpenTuner),
    ...shapeLessons(
      open: open,
      lowRoot: open.first + octave,
      c: chordShape('C'),
      strumMidis: sixStringChord(tuning),
      beat: 60.0 / 76,
      onOpenChords: onOpenChords,
      onOpenNeck: onOpenNeck,
      onOpenQuiz: onOpenQuiz,
    ),
    ...rhythmLessons(
      open: open,
      beat: 60.0 / 76,
      onOpenTuner: onOpenTuner,
      onOpenNeck: onOpenNeck,
    ),
    ...planLessons(
      onOpenChords: onOpenChords,
      onOpenNeck: onOpenNeck,
      onOpenQuiz: onOpenQuiz,
      onOpenEarTraining: onOpenEarTraining,
      onOpenMetronome: onOpenMetronome,
      onOpenLesson: onOpenLesson,
    ),
  ];
}
