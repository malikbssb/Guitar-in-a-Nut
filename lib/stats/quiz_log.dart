import '../accounts/account.dart';
import '../store/backend.dart';

/// One finished round: what it was, how it went, and which questions were
/// missed on the way.
class RoundRecord {
  final String quiz;
  final int level;

  /// How many were right, out of [total].
  final int score;
  final int total;

  /// The prompts that were answered wrongly, kept so the same trap asked twice
  /// shows up as one line counted twice rather than as two lines.
  final List<String> missed;

  final int at;

  const RoundRecord({
    required this.quiz,
    required this.level,
    required this.score,
    required this.total,
    required this.missed,
    required this.at,
  });

  factory RoundRecord.fromRow(Map<String, dynamic> row) => RoundRecord(
    quiz: '${row['quiz']}',
    level: row['level'] as int,
    score: row['score'] as int,
    total: row['total'] as int,
    missed: [
      for (final prompt in (row['missed'] as List? ?? const []))
        prompt as String,
    ],
    at: DateTime.parse('${row['played_at']}').millisecondsSinceEpoch,
  );

  Map<String, Object?> toRow(String userId) => {
    'user_id': userId,
    'quiz': quiz,
    'level': level,
    'score': score,
    'total': total,
    'missed': missed,
  };
}

/// How one difficulty level went, which is the only way to tell whether the
/// tiers are placed where they claim to be.
class LevelScore {
  final int level;
  final int asked;
  final int right;

  const LevelScore(this.level, this.asked, this.right);

  double get accuracy => asked == 0 ? 0 : right / asked;
}

/// The rounds one account has played, read from the database.
///
/// Nothing here is remembered between visits by the browser itself: the numbers
/// come back because the account does, on whatever machine it is opened on.
class QuizLog {
  /// How many of a player's own rounds the page counts. Older ones stop
  /// telling anything new about what to practise next.
  static const _ownRounds = 60;

  /// How many rounds the teacher's page pulls at once. A class of thirty
  /// playing twice a week for a year stays well under this.
  static const _classRounds = 4000;

  final Account account;
  final Backend backend;
  final List<RoundRecord> rounds;

  QuizLog._(this.account, this.backend, this.rounds);

  /// Whose rounds these are, as the list of the class spells it.
  String get owner => account.name;

  static QuizLog _from(
    Account account,
    Backend backend,
    Iterable<RoundRecord> rounds,
  ) => QuizLog._(
    account,
    backend,
    [for (final round in rounds) round]..sort((a, b) => a.at.compareTo(b.at)),
  );

  /// The signed-in player's history, newest sixty read back in order. Null for
  /// a visitor, which is the whole reason the app recommends an account.
  static Future<QuizLog?> of(AccountBook book) async {
    final account = book.current;
    if (account == null) return null;
    final rows = await book.backend.rows(
      'rounds',
      query:
          'select=*&user_id=eq.${account.id}'
          '&order=played_at.desc&limit=$_ownRounds',
    );
    return _from(account, book.backend, [
      for (final row in rows) RoundRecord.fromRow(row),
    ]);
  }

  /// Every account on the site with its rounds, which only an admin's token
  /// can actually see: the row policy hands a player an empty list.
  static Future<List<QuizLog>> everyone(AccountBook book) async {
    final people = await book.everyone();
    final rows = await book.backend.rows(
      'rounds',
      query: 'select=*&order=played_at.desc&limit=$_classRounds',
    );
    final byOwner = <String, List<RoundRecord>>{};
    for (final row in rows) {
      byOwner
          .putIfAbsent('${row['user_id']}', () => [])
          .add(RoundRecord.fromRow(row));
    }
    return [
      for (final person in people)
        _from(person, book.backend, byOwner[person.id] ?? const []),
    ];
  }

  /// Saves the finished round and keeps it in the list this page is showing,
  /// so the numbers move without waiting for the next read.
  Future<bool> record({
    required String quiz,
    required int level,
    required int score,
    required int total,
    required List<String> missed,
  }) async {
    final round = RoundRecord(
      quiz: quiz,
      level: level,
      score: score,
      total: total,
      missed: missed,
      at: DateTime.now().millisecondsSinceEpoch,
    );
    final saved = await backend.insert('rounds', round.toRow(account.id));
    if (saved) rounds.add(round);
    return saved;
  }

  int get asked => rounds.fold(0, (sum, round) => sum + round.total);

  int get right => rounds.fold(0, (sum, round) => sum + round.score);

  double get accuracy => asked == 0 ? 0 : right / asked;

  /// The questions missed, most-missed first. Two questions asked with
  /// different words count as two lines: the point is what the ear keeps
  /// tripping on, not what a single prompt string looks like.
  List<MapEntry<String, int>> get mostMissed {
    final counts = <String, int>{};
    for (final round in rounds) {
      for (final prompt in round.missed) {
        counts[prompt] = (counts[prompt] ?? 0) + 1;
      }
    }
    final list = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return list.take(6).toList();
  }

  /// The round played most often, which is the closest thing this app has to
  /// a favourite. A tie goes to the better score, since nobody repeats what
  /// they are bad at and enjoy it.
  ({String quiz, int rounds, double accuracy})? get favourite {
    final counts = <String, int>{};
    final scores = <String, int>{};
    final totals = <String, int>{};
    for (final round in rounds) {
      counts[round.quiz] = (counts[round.quiz] ?? 0) + 1;
      scores[round.quiz] = (scores[round.quiz] ?? 0) + round.score;
      totals[round.quiz] = (totals[round.quiz] ?? 0) + round.total;
    }
    if (counts.isEmpty) return null;
    final list = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        if (byCount != 0) return byCount;
        return (scores[b.key]! / totals[b.key]!).compareTo(
          scores[a.key]! / totals[a.key]!,
        );
      });
    final top = list.first;
    final asked = totals[top.key]!;
    return (
      quiz: top.key,
      rounds: top.value,
      accuracy: asked == 0 ? 0 : scores[top.key]! / asked,
    );
  }

  /// Accuracy per level, easiest first. Only ever missing here would be an
  /// answer in the wrong tier, so the check runs the same way for one player
  /// and for the whole class.
  List<LevelScore> get byLevel {
    final asked = <int, int>{};
    final right = <int, int>{};
    for (final round in rounds) {
      asked[round.level] = (asked[round.level] ?? 0) + round.total;
      right[round.level] = (right[round.level] ?? 0) + round.score;
    }
    final levels = asked.keys.toList()..sort();
    return [
      for (final level in levels)
        LevelScore(level, asked[level]!, right[level]!),
    ];
  }
}
