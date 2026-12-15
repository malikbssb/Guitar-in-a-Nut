import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../l10n/strings.dart';
import '../stats/quiz_log.dart';
import '../widgets/chord_diagram.dart';
import 'answer_options.dart';
import 'answer_reveal.dart';
import 'level_picker.dart';
import 'quiz_data.dart';
import 'quiz_level.dart';
import 'round_nudge.dart';
import 'score_summary.dart';
import 'size_picker.dart';
import 'typed_answer.dart';

/// How the written quiz is named in a player's history, next to the ear
/// training rounds. Kept in English because the log survives a language
/// switch, and one round should not count as two.
const writtenQuizLabel = 'Written quiz';

class QuizScreen extends StatefulWidget {
  /// Who the rounds are saved for. An empty book means a visitor, who plays
  /// the same quiz and keeps nothing.
  final AccountBook book;

  /// The STATISTICS page, which is where an account is made.
  final VoidCallback onOpenAccount;

  const QuizScreen({
    super.key,
    required this.book,
    required this.onOpenAccount,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const _lengths = [5, 10, 15, 20];

  /// Empty until a round is drawn, which keeps the intro on screen.
  List<Question> _questions = const [];
  bool _done = false;
  int _length = quizLength;
  QuizLevel _level = QuizLevel.medium;
  int _index = 0;
  int _score = 0;
  int? _picked;

  /// The prompts missed on the first attempt, which is what the statistics
  /// page counts. A second guess after a wrong one is not a new question.
  final List<String> _missed = [];

  /// Expert rounds: what was typed, and whether it was right.
  final _typed = TextEditingController();
  String? _typedReply;
  bool _typedRight = false;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Question get _question => _questions[_index];

  bool get _isTyped => _level.isTyped;

  bool get _answered => _isTyped ? _typedReply != null : _picked != null;

  bool get _isRight =>
      _isTyped ? _typedRight : _picked == _question.answerIndex;

  void _start() => setState(() {
    _questions = quizRound(count: _length, level: _level);
    _done = false;
    _index = 0;
    _score = 0;
    _picked = null;
    _typedReply = null;
    _typed.clear();
    _missed.clear();
  });

  void _next() {
    setState(() {
      if (_index + 1 >= _questions.length) {
        _done = true;
      } else {
        _index++;
      }
      _picked = null;
      _typedReply = null;
      _typed.clear();
    });
    if (_done) _saveRound();
  }

  /// Only a finished round is worth a line: stopping halfway would score the
  /// easy questions at the front and leave the hard ones out. A visitor has no
  /// log to write to, and says nothing about it - the statistics page explains.
  Future<void> _saveRound() async {
    final log = await QuizLog.of(widget.book);
    if (log == null) return;
    final saved = await log.record(
      quiz: writtenQuizLabel,
      level: _level.index,
      score: _score,
      total: _questions.length,
      missed: _missed,
    );
    if (!saved) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L.t(context, 'This round could not be saved.')),
          ),
        );
      }
      return;
    }
    widget.book.roundsFiled();
  }

  void _pick(int i) => setState(() {
    if (_picked == null) {
      if (i == _question.answerIndex) {
        _score++;
      } else {
        _missed.add(_question.prompt);
      }
    }
    _picked = i;
  });

  /// An empty box is not an answer, so the round waits for a real attempt.
  void _checkTyped() {
    if (_answered || _typed.text.trim().isEmpty) return;
    final correct = typedAnswerMatches(_typed.text, _question.answer);
    setState(() {
      _typedReply = _typed.text;
      _typedRight = correct;
      if (correct) {
        _score++;
      } else {
        _missed.add(_question.prompt);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) return _intro(context);
    if (_done) return _scorePage(context);
    return _roundPage(context);
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L.t(context, 'A different quiz every time'),
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                L.f(
                  context,
                  'The app builds {n} questions at this level from the '
                  'diagrams, the tunings and the key groups on these pages, '
                  'then draws a fresh set. Nothing repeats in the same '
                  'order.',
                  {'n': '${quizPoolSizeFor(_level)}'},
                ),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              LevelPicker(
                level: _level,
                onChanged: (one) => setState(() => _level = one),
              ),
              const SizedBox(height: 20),
              SizePicker(
                label: L.t(context, 'How many questions?'),
                values: _lengths,
                selected: _length,
                onChanged: (one) => setState(() => _length = one),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.shuffle),
                label: Text(
                  L.f(context, 'Draw {n} questions', {'n': '$_length'}),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scorePage(BuildContext context) {
    final ratio = _score / _questions.length;
    final verdict = L.t(
      context,
      ratio >= 0.8
          ? 'Strong. You could tune someone else now.'
          : ratio >= 0.5
          ? 'Solid start. Another pass through LEARN and it clicks.'
          : 'Go back to Chords, then try again.',
    );
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScoreSummary(
                score: _score,
                total: _questions.length,
                subtitle: L.t(context, _level.label),
                verdict: verdict,
              ),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.shuffle),
                label: Text(L.t(context, 'New round')),
              ),
              if (!widget.book.isSignedIn)
                RoundNudge(onOpenAccount: widget.onOpenAccount),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundPage(BuildContext context) {
    final theme = Theme.of(context);
    final question = _question;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _roundHeader(context, question),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: _index / _questions.length),
          if (question.diagram != null) ...[
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  ChordDiagram(chord: question.diagram!, showName: false),
                  Text(
                    L.t(context, 'strings 6 → 1'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(question.prompt, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          if (_isTyped)
            TypedAnswerField(
              controller: _typed,
              canType: !_answered,
              onSubmit: _checkTyped,
            )
          else
            AnswerOptions(
              options: question.options,
              answerIndex: question.answerIndex,
              picked: _picked,
              revealed: _answered,
              onPick: _pick,
            ),
          if (_answered) ...[
            AnswerReveal(
              title: _isRight
                  ? L.t(context, 'Correct')
                  : L.f(context, 'Answer: {a}', {
                      'a': question.options[question.answerIndex],
                    }),
              wrongReply: _typedReply != null && !_isRight
                  ? _typedReply!.trim()
                  : null,
              explanation: question.explanation,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _next,
              child: Text(
                L.t(
                  context,
                  _index + 1 == _questions.length
                      ? 'See my score'
                      : 'Next question',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _roundHeader(BuildContext context, Question question) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            L.f(context, 'Question {i} of {n}', {
              'i': '${_index + 1}',
              'n': '${_questions.length}',
            }),
            style: theme.textTheme.labelLarge,
          ),
        ),
        Text(
          L.t(context, question.kind.label),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(width: 10),
        Text(
          L.t(context, _level.label),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.tertiary,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          L.f(context, 'Score: {n}', {'n': '$_score'}),
          style: theme.textTheme.labelLarge,
        ),
      ],
    );
  }
}
