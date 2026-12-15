import 'package:flutter/material.dart';

import '../roadmap/roadmap_screen.dart';
import '../theory/theory_screen.dart';
import 'lessons.dart';

/// The opening card: the four beginner questions, which is the intro page.
List<Lesson> introLessons({required VoidCallback onOpenTuner}) {
  return [
    Lesson.interactive(
      title: 'The four beginner questions',
      blurb: 'How to tune, which tuning, why it, and the twelve notes.',
      icon: Icons.piano,
      body: (context) => TheoryScreen(onContinue: onOpenTuner),
    ),
  ];
}

/// The from-scratch plan, last because it names all the other pages.
List<Lesson> planLessons({
  required VoidCallback onOpenChords,
  required VoidCallback onOpenNeck,
  required VoidCallback onOpenQuiz,
  required VoidCallback onOpenEarTraining,
  required VoidCallback onOpenMetronome,
  required ValueChanged<int> onOpenLesson,
}) {
  return [
    // Last, because it is the page you read once you know what the others are
    // for: the plan that names each of them in order.
    Lesson.interactive(
      title: 'I want to become a guitarist from scratch, what do I do?',
      blurb: 'The four things to work on, in order, with the page for each.',
      icon: Icons.flag_outlined,
      body: (context) => RoadmapScreen(
        onOpenChords: onOpenChords,
        onOpenNeck: onOpenNeck,
        onOpenQuiz: onOpenQuiz,
        onOpenEarTraining: onOpenEarTraining,
        onOpenMetronome: onOpenMetronome,
        onOpenLesson: onOpenLesson,
      ),
    ),
  ];
}
