import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../store/backend.dart';

/// Whether an account sees the other accounts on the site.
enum AccountRole {
  player('Player'),
  admin('Teacher', 'Sees how every account on the site is doing.');

  const AccountRole(this.label, [this.blurb]);

  final String label;

  /// Only the teacher's role gets spelled out: a player has no reason to be
  /// told their own page shows them their own numbers.
  final String? blurb;

  /// How the role column spells it.
  static AccountRole parse(String stored) => stored == 'admin' ? admin : player;
}

/// Why a name or a password was refused, so the page can say it in whichever
/// language the interface is speaking.
enum AccountProblem {
  none,
  nameBlank,
  nameLong,
  nameTaken,
  passwordShort,

  /// Signed in with a name and password that do not go together. The server
  /// will not say which half was wrong, so neither can this app.
  badCredentials,

  /// Nothing came back: no signal, or the database is down.
  offline,
}

/// One player, as the server knows them.
class Account {
  /// The id the database files this player's rounds under.
  final String id;
  final String name;
  final AccountRole role;

  const Account({required this.id, required this.name, required this.role});

  factory Account.fromRow(Map<String, dynamic> row) => Account(
    id: '${row['id']}',
    name: '${row['username']}',
    role: AccountRole.parse('${row['role']}'),
  );
}

/// The account signed into this browser, and the door to the rest of them.
///
/// The password is never kept here, or anywhere in the browser: it goes to the
/// server once, which hands back a token good for an hour. Who is an admin is
/// whatever the database says at the time of the request, so a role follows the
/// account to any machine and cannot be claimed by the person typing.
///
/// It announces itself as a [ChangeNotifier] because a sign-in changes what
/// three different pages show, and the drum machine is not the page the player
/// signs in from.
class AccountBook extends ChangeNotifier {
  final Backend backend;

  AccountBook(this.backend);

  /// Least the server accepts, and the same number the project is set to.
  static const minPassword = 6;

  Account? _current;

  Account? get current => _current;

  bool get isSignedIn => _current != null;

  bool get isAdmin => _current?.role == AccountRole.admin;

  /// The problem with a name, before anything is sent.
  static AccountProblem _checkName(String name) {
    if (name.trim().isEmpty) return AccountProblem.nameBlank;
    if (name.trim().length > 24) return AccountProblem.nameLong;
    return AccountProblem.none;
  }

  static AccountProblem _checkPassword(String password) =>
      password.length < minPassword
      ? AccountProblem.passwordShort
      : AccountProblem.none;

  /// What is wrong with the typed name and password, or null when the form is
  /// fit to send.
  static AccountProblem? _invalid(String name, String password) {
    final nameProblem = _checkName(name);
    if (nameProblem != AccountProblem.none) return nameProblem;
    final passwordProblem = _checkPassword(password);
    return passwordProblem == AccountProblem.none ? null : passwordProblem;
  }

  /// Whose session the browser was left in, if any.
  Future<void> restore() async {
    backend.restore();
    if (!backend.signedIn) {
      _current = null;
      return;
    }
    await _readSelf();
  }

  Future<void> _readSelf() async {
    final rows = await backend.rows(
      'profiles',
      query: 'select=id,username,role&id=eq.${backend.userId}&limit=1',
    );
    _adopt(rows.isEmpty ? null : Account.fromRow(rows.first));
  }

  /// Who the server says this token belongs to, which is the only answer that
  /// matters: a role changed on the site arrives here on the next read.
  void _adopt(Account? account) {
    final changed =
        _current?.id != account?.id || _current?.role != account?.role;
    _current = account;
    if (changed) notifyListeners();
  }

  /// Makes the account and signs the player into it, which is what signing up
  /// means when there is no email to confirm.
  Future<AccountProblem> create(String name, String password) async {
    final problem = _invalid(name, password);
    if (problem != null) return problem;
    final fault = await backend.signUp(name.trim(), password);
    if (fault != null) return _report(fault);
    await _readSelf();
    return AccountProblem.none;
  }

  Future<AccountProblem> signIn(String name, String password) async {
    final problem = _invalid(name, password);
    if (problem != null) return problem;
    final fault = await backend.signIn(name.trim(), password);
    if (fault != null) return _report(fault);
    await _readSelf();
    return AccountProblem.none;
  }

  static AccountProblem _report(BackendFault fault) => switch (fault) {
    BackendFault.taken => AccountProblem.nameTaken,
    BackendFault.refused => AccountProblem.badCredentials,
    BackendFault.denied => AccountProblem.badCredentials,
    BackendFault.unreachable => AccountProblem.offline,
    BackendFault.none => AccountProblem.none,
  };

  Future<void> signOut() async {
    await backend.signOut();
    _adopt(null);
  }

  /// A round the player just finished, filed under their name. The statistics
  /// page is already open behind the quiz, so it is the notification that makes
  /// the numbers move without a reload.
  void roundsFiled() => notifyListeners();

  /// Every player, most recent first. The row policy hands back nothing at all
  /// to an account that is not an admin, so asking is safe but pointless.
  Future<List<Account>> everyone() async {
    final rows = await backend.rows(
      'profiles',
      query: 'select=id,username,role&order=created_at.asc',
    );
    return [for (final row in rows) Account.fromRow(row)];
  }
}
