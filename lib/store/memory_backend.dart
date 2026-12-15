import 'backend.dart';

/// The same door as [Backend], answered from memory.
///
/// The screenshot rig and the tests both need an account that exists without a
/// network call, and neither of them may write into the teacher's real
/// database. This keeps rows the way the tables do and refuses the same things
/// the row policies refuse, so a test that passes here has a chance of passing
/// against Supabase.
class MemoryBackend extends Backend {
  MemoryBackend() : this._shared({}, {});

  MemoryBackend._shared(this._accounts, this._tables);

  /// The base every saved round is stamped from, so the ordering a real
  /// `played_at desc` gives is reproducible.
  static final DateTime _epoch = DateTime(2026, 1, 1);

  /// Handed out one at a time, so no two stand-ins in one test run land on the
  /// same instant or the same id.
  static int _tick = 0;

  final Map<String, _MemoryAccount> _accounts;
  final Map<String, List<Map<String, dynamic>>> _tables;
  _MemoryAccount? _me;

  /// The same tables, behind a separate session: another browser, another
  /// person, one site.
  MemoryBackend elsewhere() => MemoryBackend._shared(_accounts, _tables);

  /// Who an account is, set the only way the schema sets it: by hand, on the
  /// row itself. A token cannot do this, which is the point of the role.
  void promote(String username, String role) {
    final account = _accounts[_fold(username)];
    if (account == null) return;
    account.role = role;
    for (final row in _rows('profiles')) {
      if (row['id'] == account.id) row['role'] = role;
    }
  }

  static String _fold(String name) => name.toLowerCase();

  @override
  bool get signedIn => _me != null;

  @override
  String get userId => _me?.id ?? '';

  /// Nothing survives a test, so there is no session to read back.
  @override
  void restore() {}

  @override
  Future<BackendFault?> signUp(String username, String password) async {
    final key = _fold(username);
    if (_accounts.containsKey(key)) return BackendFault.taken;
    final at = _tick++;
    final account = _MemoryAccount(
      id: 'u$at',
      name: username,
      password: password,
    );
    _accounts[key] = account;
    _me = account;
    _rows('profiles').add({
      'id': account.id,
      'username': account.name,
      'role': account.role,
      'created_at': _stamp(at),
    });
    return null;
  }

  @override
  Future<BackendFault?> signIn(String username, String password) async {
    final account = _accounts[_fold(username)];
    if (account == null || account.password != password) {
      return BackendFault.refused;
    }
    _me = account;
    return null;
  }

  @override
  Future<void> signOut() async => _me = null;

  @override
  Future<List<Map<String, dynamic>>> rows(
    String table, {
    String query = '',
  }) async {
    if (!signedIn) return const [];
    final filters = Uri.splitQueryString(query);
    final wanted = [
      for (final row in _rows(table))
        if (_fits(row, filters) && _seen(table, row))
          Map<String, dynamic>.from(row),
    ];
    if (filters['order']?.contains('desc') ?? false) {
      wanted.sort((a, b) => '${b['played_at']}'.compareTo('${a['played_at']}'));
    }
    final limit = int.tryParse(filters['limit'] ?? '');
    return limit == null ? wanted : wanted.take(limit).toList();
  }

  @override
  Future<bool> insert(String table, Map<String, Object?> row) async {
    if (!_mine(row)) return false;
    final at = _tick++;
    _rows(table).add({
      ...row,
      'id': '$at',
      'played_at': _stamp(at),
      'updated_at': _stamp(at),
    });
    return true;
  }

  @override
  Future<bool> upsert(
    String table,
    Map<String, Object?> row,
    String onConflict,
  ) async {
    if (!_mine(row)) return false;
    final keys = onConflict.split(',');
    final rows = _rows(table);
    final at = rows.indexWhere(
      (saved) => keys.every((key) => saved[key] == row[key]),
    );
    final stored = {...?at >= 0 ? rows[at] : null, ...row};
    if (at >= 0) {
      rows[at] = stored;
    } else {
      rows.add({...stored, 'id': '${_tick++}'});
    }
    return true;
  }

  @override
  Future<bool> replace(String table, String query, Map<String, Object?> row) {
    final rows = _rows(table);
    final filters = Uri.splitQueryString(query);
    for (var i = 0; i < rows.length; i++) {
      if (_fits(rows[i], filters) && _mine(rows[i])) {
        rows[i] = {...rows[i], ...row};
        return Future.value(true);
      }
    }
    return Future.value(false);
  }

  @override
  Future<bool> erase(String table, String query) async {
    final filters = Uri.splitQueryString(query);
    final before = _rows(table).length;
    _rows(table).removeWhere((row) => _fits(row, filters) && _mine(row));
    return _rows(table).length < before;
  }

  /// `column=eq.value`, which is the only filter the app ever asks for.
  bool _fits(Map<String, dynamic> row, Map<String, String> filters) {
    for (final entry in filters.entries) {
      if (!entry.value.startsWith('eq.')) continue;
      if ('${row[entry.key]}' != entry.value.substring(3)) return false;
    }
    return true;
  }

  /// Which lines a caller is handed back. A filter narrows a read; this is the
  /// part a filter cannot do, because it is the server's own rule: your rows
  /// everywhere, and every row of the score tables for a teacher. Saved beats
  /// stay private even from an admin, so they answer to nothing but their owner.
  bool _seen(String table, Map<String, dynamic> row) {
    if (row[table == 'profiles' ? 'id' : 'user_id'] == userId) return true;
    return table != 'drum_slots' && _isAdmin;
  }

  /// What the `is_admin()` helper answers in the database: the role on the
  /// caller's own profile row, read through the same rights the server uses.
  bool get _isAdmin =>
      _rows('profiles')
          .any((row) => row['id'] == userId && row['role'] == 'admin');

  /// What the `with check (user_id = auth.uid())` policies hold every write
  /// to: a token writes its own rows and nobody else's.
  bool _mine(Map<String, Object?> row) {
    final owner = row['user_id'] ?? userId;
    return signedIn && owner == userId;
  }

  String _stamp(int at) =>
      _epoch.add(Duration(milliseconds: at)).toIso8601String();

  List<Map<String, dynamic>> _rows(String table) =>
      _tables.putIfAbsent(table, () => []);
}

class _MemoryAccount {
  final String id;
  final String name;
  final String password;

  /// Starts as a player because that is what the database's trigger writes.
  String role = 'player';

  _MemoryAccount({
    required this.id,
    required this.name,
    required this.password,
  });
}
