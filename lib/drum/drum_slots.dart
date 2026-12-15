import '../accounts/account.dart';
import '../store/backend.dart';
import 'drum_patterns.dart';

/// A set of bars a player wrote and named, so a beat survives the tab being
/// closed.
class DrumSlot {
  final String name;
  final List<DrumBar> bars;

  const DrumSlot(this.name, this.bars);

  int get litCells => bars.fold(0, (sum, bar) => sum + bar.litCells);
}

/// The saved sets of one account, kept in the database under that account.
///
/// Nobody else's slots are ever read here, admin included: what a student
/// practises is theirs, and the row policy on the table says so even if the app
/// were asked politely by someone else's token.
class DrumSlots {
  static const int max = 8;

  final Account account;
  final Backend backend;
  final List<DrumSlot> slots;

  DrumSlots._(this.account, this.backend, this.slots);

  /// The player's saved sets, read back from the server. Null for a visitor,
  /// who has nowhere to file them.
  static Future<DrumSlots?> of(AccountBook book) async {
    final account = book.current;
    if (account == null) return null;
    final rows = await book.backend.rows(
      'drum_slots',
      query: 'select=name,bars&user_id=eq.${account.id}',
    );
    return DrumSlots._(account, book.backend, [
      for (final row in rows)
        if (_bars(row['bars']) case var bars when bars.isNotEmpty)
          DrumSlot('${row['name']}', bars),
    ]);
  }

  bool get hasRoom => slots.length < max;

  /// Writes [name] over itself when it is already taken, which is what
  /// "Save" means next to a slot the player recognises.
  Future<bool> save(String name, List<DrumBar> bars) async {
    final clean = name.trim();
    if (clean.isEmpty || (!hasRoom && _indexOf(clean) < 0)) return false;
    final saved = await backend.upsert('drum_slots', {
      'user_id': account.id,
      'name': clean,
      'bars': _encode(bars),
    }, 'user_id,name');
    if (!saved) return false;
    final at = _indexOf(clean);
    final copy = [for (final bar in bars) bar.copied()];
    if (at >= 0) {
      slots[at] = DrumSlot(clean, copy);
    } else {
      slots.add(DrumSlot(clean, copy));
    }
    return true;
  }

  int _indexOf(String name) =>
      slots.indexWhere((slot) => slot.name.toLowerCase() == name.toLowerCase());

  Future<bool> remove(String name) async {
    final erased = await backend.erase(
      'drum_slots',
      'user_id=eq.${account.id}&name=eq.${Uri.encodeComponent(name)}',
    );
    if (erased) slots.removeWhere((slot) => slot.name == name);
    return erased;
  }
}

/// The rows as the table holds them: one object per bar, each naming only the
/// lanes it actually hits.
List<Object?> _encode(List<DrumBar> bars) => [
  for (final bar in bars)
    {
      for (final lane in drumLanes)
        if (bar.hits[lane]!.isNotEmpty)
          lane.name: bar.hits[lane]!.toList()..sort(),
    },
];

/// The lanes back from their short names. A lane the row does not know is
/// dropped rather than guessed at.
List<DrumBar> _bars(Object? raw) => raw is! List
    ? const []
    : [
        for (final entry in raw)
          DrumBar({
            for (final lane in drumLanes)
              lane: {
                for (final step
                    in (Map<String, dynamic>.from(entry as Map)[lane.name]
                            as List? ??
                        const []))
                  step as int,
              },
          }),
      ];
