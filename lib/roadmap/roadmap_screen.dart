import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../widgets/fancy_frame.dart';
import 'roadmap_steps.dart';
import 'step_card.dart';

/// The page a beginner can point at and ask "where do I even start?". Four
/// steps, each one with the exact page in this app that teaches it.
///
/// It opens as the last lesson of the LEARN tab, which already shows the
/// question as its heading, so the framed plate here only carries the intro.
class RoadmapScreen extends StatelessWidget {
  final VoidCallback onOpenChords;
  final VoidCallback onOpenNeck;
  final VoidCallback onOpenQuiz;
  final VoidCallback onOpenEarTraining;
  final VoidCallback onOpenMetronome;
  final ValueChanged<int> onOpenLesson;

  const RoadmapScreen({
    super.key,
    required this.onOpenChords,
    required this.onOpenNeck,
    required this.onOpenQuiz,
    required this.onOpenEarTraining,
    required this.onOpenMetronome,
    required this.onOpenLesson,
  });

  RoadmapTargets get _targets => RoadmapTargets(
    chords: onOpenChords,
    neck: onOpenNeck,
    quiz: onOpenQuiz,
    earTraining: onOpenEarTraining,
    metronome: onOpenMetronome,
    lesson: onOpenLesson,
  );

  Widget _intro(BuildContext context) {
    return FancyFrame(
      child: Text(
        L.t(
          context,
          'Four things, and they come in this order. You do not need all of '
          'them at once: each one has a page in this app, and the link under '
          'every step takes you there.',
        ),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  Widget _check(BuildContext context, RoadmapTargets targets) {
    final theme = Theme.of(context);

    return FancyFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            L.t(context, 'Then check what stuck'),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Text(
            L.t(
              context,
              'The written quiz asks about shapes, notes and tunings. The ear '
              'training asks about sounds. Start on Easy, and move up when '
              'the answers stop surprising you.',
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              for (final link in roadmapChecks(targets)) StepLink(link),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targets = _targets;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _intro(context),
          const SizedBox(height: 18),
          for (final step in roadmapSteps(targets)) StepCard(step: step),
          const SizedBox(height: 8),
          _check(context, targets),
        ],
      ),
    );
  }
}
