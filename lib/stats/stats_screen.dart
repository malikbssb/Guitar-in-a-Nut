import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../l10n/strings.dart';
import '../quiz/quiz_level.dart';
import 'account_card.dart';
import 'quiz_log.dart';

/// The player's own numbers, and - for an admin - the same numbers for
/// everyone else who plays on the site.
///
/// The rounds live in the database now, so this page asks for them instead of
/// counting what the browser remembered. That is what makes the teacher's view
/// mean anything: a student's scores follow the student to whatever computer
/// they sit down at.
class StatsScreen extends StatefulWidget {
  final AccountBook book;

  const StatsScreen({super.key, required this.book});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  AccountBook get book => widget.book;

  /// Whose numbers are loaded, so a sign-in, a sign-out or a role the server
  /// changed is noticed as a change rather than left on screen. The empty
  /// string means nobody.
  String _whose = '';
  QuizLog? _own;
  List<QuizLog> _class = const [];

  @override
  void initState() {
    super.initState();
    // The account is the whole input to this page, so it is what the page
    // listens to.
    book.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    book.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final account = book.current;
    final isAdmin = book.isAdmin;
    final own = await QuizLog.of(book);
    final everyone = isAdmin ? await QuizLog.everyone(book) : const <QuizLog>[];
    if (!mounted || book.current?.id != (account?.id ?? '')) return;
    setState(() {
      _whose = account?.id ?? '';
      _own = own;
      _class = everyone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = book.current;
    final stale = _whose != (account?.id ?? '');

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            L.t(context, 'Statistics'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            L.t(
              context,
              'What the rounds you finish say about where to practise.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          AccountCard(book: book, onChanged: _load),
          const SizedBox(height: 18),
          if (account == null)
            const _NoAccount()
          else if (stale || _own == null)
            const _Reading()
          else ...[
            _OwnStats(_own!),
            // The two cards under here belong to an admin alone: one judges
            // the levels across the class, the other names people.
            if (book.isAdmin) ...[
              const SizedBox(height: 18),
              _Difficulty(_class),
              const SizedBox(height: 18),
              _Everyone(_class),
            ],
          ],
        ],
      ),
    );
  }
}

/// The gap between signing in and the rounds arriving from the database.
class _Reading extends StatelessWidget {
  const _Reading();

  @override
  Widget build(BuildContext context) {
    return statsCard(context, L.t(context, 'Your rounds'), [
      Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            L.t(context, 'Reading your rounds from the site.'),
            style: _small(context),
          ),
        ],
      ),
    ]);
  }
}

/// What is being kept, said to someone who has not started keeping it.
class _NoAccount extends StatelessWidget {
  const _NoAccount();

  @override
  Widget build(BuildContext context) {
    return statsCard(context, L.t(context, 'What an account keeps'), [
      for (final line in const [
        'Every round you finish, with its level and its score.',
        'The questions you get wrong most often, across all of them.',
        'The round you go back to the most.',
        'Up to eight sets of drum bars, under names you choose.',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(L.t(context, line), style: _small(context))),
            ],
          ),
        ),
      const SizedBox(height: 6),
      Text(
        L.t(
          context,
          'It is kept under your name on the site, not in this browser: sign '
          'in from another computer and the same numbers are waiting.',
        ),
        style: _small(context),
      ),
    ]);
  }
}

class _OwnStats extends StatelessWidget {
  final QuizLog log;

  const _OwnStats(this.log);

  @override
  Widget build(BuildContext context) {
    if (log.rounds.isEmpty) {
      return statsCard(context, L.t(context, 'Your rounds'), [
        Text(
          L.t(
            context,
            'No round finished yet. Play one in QUIZ or EAR TRAINING and the '
            'numbers appear here.',
          ),
          style: _small(context),
        ),
      ]);
    }

    final favourite = log.favourite;

    return statsCard(context, L.t(context, 'Your rounds'), [
      _Figures(
        big: '${(log.accuracy * 100).round()}%',
        bigLabel: L.t(context, 'of answers right'),
        small: [
          _counted(context, log.rounds.length, '{n} round', '{n} rounds'),
          _counted(context, log.asked, '{n} answer', '{n} answers'),
        ],
      ),
      const SizedBox(height: 16),
      if (favourite != null) ...[
        Text(L.t(context, 'Round you play most'), style: _small(context)),
        Text(
          _counted(
            context,
            favourite.rounds,
            '{quiz} - {n} time at {pct}',
            '{quiz} - {n} times at {pct}',
            {
              'quiz': L.t(context, favourite.quiz),
              'pct': '${(favourite.accuracy * 100).round()}%',
            },
          ),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 16),
      ],
      Text(L.t(context, 'Missed most often'), style: _small(context)),
      const SizedBox(height: 4),
      if (log.mostMissed.isEmpty)
        Text(
          L.t(context, 'Nothing missed. Time for a harder level.'),
          style: _small(context),
        )
      else
        for (final entry in log.mostMissed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    L.f(context, '{n}x', {'n': '${entry.value}'}),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Expanded(child: Text(entry.key, style: _small(context))),
              ],
            ),
          ),
    ]);
  }
}

/// The one number worth reading first, with the smaller ones beside it.
class _Figures extends StatelessWidget {
  final String big;
  final String bigLabel;
  final List<String> small;

  const _Figures({
    required this.big,
    required this.bigLabel,
    required this.small,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          big,
          style: theme.textTheme.displaySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bigLabel, style: _small(context)),
              for (final line in small) Text(line, style: _small(context)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Accuracy per difficulty level, over every account on the site.
///
/// This is the only readout the admin keeps to themselves, and the only one
/// that is not about a person: it answers whether the tiers sit where they
/// claim to. A level the players beat at the same rate as the next one is not
/// a harder level, whatever the page calls it.
class _Difficulty extends StatelessWidget {
  final List<QuizLog> logs;

  const _Difficulty(this.logs);

  @override
  Widget build(BuildContext context) {
    final asked = <int, int>{};
    final right = <int, int>{};
    for (final log in logs) {
      for (final score in log.byLevel) {
        asked[score.level] = (asked[score.level] ?? 0) + score.asked;
        right[score.level] = (right[score.level] ?? 0) + score.right;
      }
    }
    final levels = asked.keys.toList()..sort();

    return statsCard(context, L.t(context, 'Do the levels get harder?'), [
      Text(
        L.t(
          context,
          'Everyone who plays here, counted together. Accuracy should fall as '
          'the level rises; a flat line means the questions are not actually '
          'sorted by difficulty.',
        ),
        style: _small(context),
      ),
      const SizedBox(height: 12),
      if (levels.isEmpty)
        Text(L.t(context, 'No rounds played yet.'), style: _small(context))
      else
        for (final level in levels)
          _LevelRow(
            label: L.t(context, QuizLevel.values[level].label),
            asked: asked[level]!,
            right: right[level]!,
          ),
    ]);
  }
}

class _LevelRow extends StatelessWidget {
  final String label;
  final int asked;
  final int right;

  const _LevelRow({
    required this.label,
    required this.asked,
    required this.right,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = asked == 0 ? 0.0 : right / asked;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: _small(context))),
              Text('$right / $asked', style: _small(context)),
              const SizedBox(width: 8),
              Text(
                '${(ratio * 100).round()}%',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: ratio, minHeight: 6),
          ),
        ],
      ),
    );
  }
}

/// One line per account: what they played and how it went.
class _Everyone extends StatelessWidget {
  final List<QuizLog> logs;

  const _Everyone(this.logs);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return statsCard(context, L.t(context, 'Everyone who plays here'), [
      Text(
        L.t(
          context,
          'Only an admin sees this list. A saved beat is not part of it: what '
          'a player writes stays theirs.',
        ),
        style: _small(context),
      ),
      const SizedBox(height: 10),
      for (final log in logs)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(log.owner, style: theme.textTheme.titleSmall),
                  ),
                  Text(
                    log.rounds.isEmpty
                        ? L.t(context, 'no rounds yet')
                        : _counted(
                            context,
                            log.rounds.length,
                            '{n} round at {pct}',
                            '{n} rounds at {pct}',
                            {'pct': '${(log.accuracy * 100).round()}%'},
                          ),
                    style: _small(context),
                  ),
                ],
              ),
              if (log.mostMissed.isNotEmpty)
                Text(
                  L.f(context, 'Trips on: {q}', {
                    'q': log.mostMissed.first.key,
                  }),
                  style: _small(context),
                ),
            ],
          ),
        ),
    ]);
  }
}

TextStyle? _small(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall;

/// A counted line, in the singular or the plural the number asks for.
String _counted(
  BuildContext context,
  int n,
  String one,
  String many, [
  Map<String, String> args = const {},
]) => L.f(context, n == 1 ? one : many, {...args, 'n': '$n'});
