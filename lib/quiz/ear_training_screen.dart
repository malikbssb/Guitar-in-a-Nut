import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../l10n/strings.dart';
import '../stats/quiz_log.dart';
import 'answer_options.dart';
import 'answer_reveal.dart';
import 'ear_mode_button.dart';
import 'ear_training_data.dart';
import 'level_picker.dart';
import 'quiz_level.dart';
import 'round_nudge.dart';
import 'score_summary.dart';
import 'size_picker.dart';
import 'typed_answer.dart';

/// The second quiz: nothing is written down until you have guessed. Pick a
/// round - open strings, chords, notes on the neck, or everything mixed.
class EarTrainingScreen extends StatefulWidget {
  /// Whose ears are being trained, for the statistics page.
  final AccountBook book;

  /// The STATISTICS page, where an account is made.
  final VoidCallback onOpenAccount;

  const EarTrainingScreen({
    super.key,
    required this.book,
    required this.onOpenAccount,
  });

  @override
  State<EarTrainingScreen> createState() => _EarTrainingScreenState();
}

class _EarTrainingScreenState extends State<EarTrainingScreen> {
  static const _counts = [5, 10, 15, 20];

  bool _started = false;
  EarMode _mode = EarMode.everything;
  QuizLevel _level = QuizLevel.medium;
  int _count = 10;
  List<EarQuestion> _questions = const [];
  int _index = 0;
  int _score = 0;
  int? _picked;

  /// The sounds missed on the first guess, kept for the statistics page.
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

  bool get _finished => _index >= _questions.length;
  bool get _isTyped => _level.isTyped;
  bool get _answered => _isTyped ? _typedReply != null : _picked != null;

  bool get _isRight =>
      _isTyped ? _typedRight : _picked == _questions[_index].answerIndex;

  /// The round as the header and the score page name it.
  String _roundLabel(BuildContext context) =>
      '${L.t(context, _mode.label)} - ${L.t(context, _level.label)}';

  void _start(EarMode mode) {
    setState(() {
      _mode = mode;
      _questions = earQuestionsFor(mode, count: _count, level: _level);
      _started = true;
      _index = 0;
      _score = 0;
      _picked = null;
      _typedReply = null;
      _typed.clear();
      _missed.clear();
    });
    _playCurrent();
  }

  /// Sound only ever starts after a tap, which is also what the browser
  /// requires before it lets a clip play.
  void _playCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_answered) _questions[_index].play();
    });
  }

  void _next() {
    setState(() {
      _index++;
      _picked = null;
      _typedReply = null;
      _typed.clear();
    });
    if (_finished) {
      _saveRound();
      return;
    }
    // Past the last sound the score page takes over and nothing plays.
    _playCurrent();
  }

  /// A round is logged under the mode's own name, in English, so switching
  /// the interface to French does not split one habit into two.
  Future<void> _saveRound() async {
    final log = await QuizLog.of(widget.book);
    if (log == null) return;
    final saved = await log.record(
      quiz: _mode.label,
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
      if (i == _questions[_index].answerIndex) {
        _score++;
      } else {
        _missed.add(_questions[_index].prompt);
      }
    }
    _picked = i;
  });

  /// An empty box is not an answer, so the round waits for a real attempt.
  void _checkTyped() {
    if (_answered || _typed.text.trim().isEmpty) return;
    final correct = typedAnswerMatches(_typed.text, _questions[_index].answer);
    setState(() {
      _typedReply = _typed.text;
      _typedRight = correct;
      if (correct) {
        _score++;
      } else {
        _missed.add(_questions[_index].prompt);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return _intro(context);
    if (_finished) return _scorePage(context);
    return _roundPage(context);
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.hearing, size: 54, color: theme.colorScheme.primary),
                const SizedBox(height: 14),
                Text(
                  L.t(context, 'Ear training'),
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  L.t(
                    context,
                    'No diagrams and no names on screen. Listen, guess, and '
                    'the explanation tells you what to listen for next '
                    'time.',
                  ),
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),
                LevelPicker(
                  level: _level,
                  onChanged: (one) => setState(() => _level = one),
                ),
                const SizedBox(height: 20),
                SizePicker(
                  label: L.t(context, 'How many sounds?'),
                  values: _counts,
                  selected: _count,
                  onChanged: (one) => setState(() => _count = one),
                ),
                const SizedBox(height: 22),
                for (final mode in EarMode.values) ...[
                  EarModeButton(
                    mode: mode,
                    level: _level,
                    count: _count,
                    onTap: () => _start(mode),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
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
          ? 'Your ears are ahead of your hands. Try the written quiz too.'
          : ratio >= 0.5
          ? 'Good. Replay the ones you missed and listen for the 3rd.'
          : 'Play the sounds again slowly - comparison is what trains an '
                'ear.',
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
                subtitle: _roundLabel(context),
                verdict: verdict,
              ),
              FilledButton.icon(
                onPressed: () => _start(_mode),
                icon: const Icon(Icons.replay),
                label: Text(
                  L.f(context, 'Run {mode} again', {
                    'mode': L.t(context, _mode.label).toLowerCase(),
                  }),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => setState(() => _started = false),
                icon: const Icon(Icons.list),
                label: Text(L.t(context, 'Pick another round')),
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
    final question = _questions[_index];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _roundHeader(context),
          const SizedBox(height: 20),
          FilledButton.tonalIcon(
            onPressed: question.play,
            icon: const Icon(Icons.volume_up),
            label: Text(
              L.t(context, _answered ? 'Hear it again' : 'Hear the sound'),
            ),
          ),
          const SizedBox(height: 18),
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
          if (_answered) ..._reveal(context, question),
        ],
      ),
    );
  }

  /// Where the round stands, above the sound itself.
  Widget _roundHeader(BuildContext context) {
    final theme = Theme.of(context);
    final question = _questions[_index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                L.f(context, 'Sound {i} of {n}', {
                  'i': '${_index + 1}',
                  'n': '${_questions.length}',
                }),
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(
              L.f(context, 'Score: {n}', {'n': '$_score'}),
              style: theme.textTheme.labelLarge,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${_roundLabel(context)} - ${L.t(context, question.kind)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: _index / _questions.length),
      ],
    );
  }

  List<Widget> _reveal(BuildContext context, EarQuestion question) {
    return [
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
            _index + 1 == _questions.length ? 'See my score' : 'Next sound',
          ),
        ),
      ),
    ];
  }
}
