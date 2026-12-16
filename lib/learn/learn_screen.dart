import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/notes.dart';
import 'lesson_blocks.dart';
import 'lessons.dart';

/// The LEARN tab: a list of short pages, each one answer to a question a
/// beginner actually asks. Interactive lessons reuse the pages already in the
/// app, so nothing is taught twice.
class LearnScreen extends StatefulWidget {
  final Tuning tuning;

  /// Set when another screen asks for one specific lesson.
  final int? openLesson;

  final VoidCallback onOpenTuner;
  final VoidCallback onOpenChords;
  final VoidCallback onOpenNeck;
  final VoidCallback onOpenQuiz;
  final VoidCallback onOpenEarTraining;
  final VoidCallback onOpenMetronome;

  const LearnScreen({
    super.key,
    required this.tuning,
    required this.openLesson,
    required this.onOpenTuner,
    required this.onOpenChords,
    required this.onOpenNeck,
    required this.onOpenQuiz,
    required this.onOpenEarTraining,
    required this.onOpenMetronome,
  });

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int? _open;

  @override
  void initState() {
    super.initState();
    _open = widget.openLesson;
  }

  @override
  void didUpdateWidget(LearnScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openLesson != oldWidget.openLesson) {
      setState(() => _open = widget.openLesson);
    }
  }

  List<Lesson> _lessons() => learnLessons(
    tuning: widget.tuning,
    onOpenTuner: widget.onOpenTuner,
    onOpenChords: widget.onOpenChords,
    onOpenNeck: widget.onOpenNeck,
    onOpenQuiz: widget.onOpenQuiz,
    onOpenEarTraining: widget.onOpenEarTraining,
    onOpenMetronome: widget.onOpenMetronome,
    // The from-scratch plan links to lessons by number, and inside this tab
    // that is just opening the page.
    onOpenLesson: (index) => setState(() => _open = index),
  );

  @override
  Widget build(BuildContext context) {
    final lessons = _lessons();
    final index = _open;

    if (index != null && index < lessons.length) {
      return _lessonPage(context, lessons[index]);
    }
    return _listPage(context, lessons);
  }

  /// The table of contents, with the from-scratch plan pulled out of the list.
  Widget _listPage(BuildContext context, List<Lesson> lessons) {
    final theme = Theme.of(context);
    final plan = lessons[roadmapLessonIndex];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            L.f(
              context,
              '{n} short pages, each one an answer to a question '
              'beginners actually ask. Every page has something to listen '
              'to.',
              {'n': '${lessons.length - 1}'},
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          // The plan is the one page worth opening first, so it is not
          // allowed to look like card nine of nine.
          _PlanCard(
            lesson: plan,
            onTap: () => setState(() => _open = roadmapLessonIndex),
          ),
          const SizedBox(height: 22),
          Text(
            L.t(context, 'The pages, in order'),
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < lessons.length; i++)
            if (i != roadmapLessonIndex)
              _LessonCard(
                lesson: lessons[i],
                number: i + 1,
                onTap: () => setState(() => _open = i),
              ),
        ],
      ),
    );
  }

  /// One lesson, opened full height behind a back button.
  Widget _lessonPage(BuildContext context, Lesson lesson) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: L.t(context, 'All lessons'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _open = null),
                ),
                Icon(lesson.icon, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(lesson.title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
          ),
          Expanded(
            child: lesson.body != null
                ? lesson.body!(context)
                : LessonBlocks(blocks: lesson.blocks),
          ),
        ],
      ),
    );
  }
}

/// The banner that opens the from-scratch plan: bigger, framed and lit in the
/// accent colour, so the one page a beginner should start with is the first
/// thing they see on the tab.
class _PlanCard extends StatelessWidget {
  final Lesson lesson;
  final VoidCallback onTap;

  const _PlanCard({required this.lesson, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: scheme.primaryContainer.withValues(alpha: 0.28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: scheme.primary.withValues(alpha: 0.7),
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(lesson.icon, color: scheme.primary, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    L.t(context, 'Start here').toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(lesson.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(lesson.blurb, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward),
                label: Text(L.t(context, 'Open the plan')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final Lesson lesson;
  final int number;
  final VoidCallback onTap;

  const _LessonCard({
    required this.lesson,
    required this.number,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: Text('$number'),
        ),
        title: Text(lesson.title, style: theme.textTheme.titleSmall),
        subtitle: Text(lesson.blurb, style: theme.textTheme.bodySmall),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
