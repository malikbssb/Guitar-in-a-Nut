// The one door the app has to the shared database.
//
// What lives behind it is decided by the server: an account, whether it holds
// the admin role, and which rounds and saved bars belong to it. The browser
// only ever asks with a token the server gave it, and the row policies in
// supabase/schema.sql decide what that token can see.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'local_store.dart';

/// The project the data lives in. Both of these are meant to be readable in a
/// shipped bundle: the key grants nothing on its own, every table behind it is
/// closed until a signed-in token asks nicely.
const projectUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://iwmaxpzmstztqppxtzik.supabase.co',
);
const projectKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_wbg4ZnTM62GEs6XCAOrOng_H7u1UUuM',
);

/// Supabase files an account under an email, and this app has no emails, so
/// every username is dressed in one that nothing can be sent to.
const accountDomain = 'accounts.guitarinanut.app';

/// Why a request did not come back with data.
enum BackendFault {
  none,

  /// The name is already someone's.
  taken,

  /// Nothing matches that name and password.
  refused,

  /// The server said no to something this token is not allowed to do.
  denied,

  /// No answer at all: offline, or the site is down.
  unreachable,
}

/// Who the browser is allowed to act as right now.
class Session {
  final String token;
  final String refresh;

  /// Milliseconds since the epoch, when the token stops being accepted.
  final int expiresAt;

  const Session({
    required this.token,
    required this.refresh,
    required this.expiresAt,
  });

  /// Whose account this token belongs to, taken out of the token itself.
  String get userId => _claim(token, 'sub');

  bool get _stillGood =>
      DateTime.now().millisecondsSinceEpoch < expiresAt - 60 * 1000;
}

/// The parts of a JWT that are worth reading. Nobody checks the signature here:
/// the server does that, and the claims only say what to ask for.
String _claim(String token, String name) {
  final parts = token.split('.');
  if (parts.length != 3) return '';
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return '${(payload as Map)[name] ?? ''}';
  } on FormatException {
    return '';
  }
}

int _expiry(String token) {
  final at = int.tryParse(_claim(token, 'exp')) ?? 0;
  return at * 1000;
}

class Backend {
  Backend({http.Client? client}) : _injected = client;

  /// Kept between reads so a player who reloads the page is still themselves.
  static const _sessionKey = 'session.v1';

  final http.Client? _injected;

  /// Made on the first request, so a stand-in that never talks to a server
  /// never opens a socket.
  late final http.Client _owned = http.Client();

  http.Client get _client => _injected ?? _owned;

  Session? _session;

  Session? get session => _session;

  bool get signedIn => _session != null;

  String get userId => _session?.userId ?? '';

  /// The stored session, if the last one was never thrown away.
  void restore() {
    final raw = readValue(_sessionKey);
    if (raw == null) return;
    try {
      final saved = jsonDecode(raw);
      if (saved is! Map) return;
      final token = '${saved['token']}';
      if (token.isEmpty || _claim(token, 'sub').isEmpty) return;
      _session = Session(
        token: token,
        refresh: '${saved['refresh']}',
        expiresAt: saved['expiresAt'] as int? ?? 0,
      );
    } on FormatException {
      removeValue(_sessionKey);
    }
  }

  Future<BackendFault?> _auth(String path, Map<String, Object> body) async {
    Map<String, dynamic>? decoded;
    try {
      final reply = await _client.post(
        Uri.parse('$projectUrl/auth/v1/$path'),
        headers: {'apikey': projectKey, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      decoded = jsonDecode(reply.body) as Map<String, dynamic>?;
      if (reply.statusCode >= 400) return _refusal(decoded, reply.statusCode);
    } on Exception {
      if (decoded == null) return BackendFault.unreachable;
    }
    final token = decoded?['access_token'] as String?;
    if (token == null || token.isEmpty) return BackendFault.refused;
    _session = Session(
      token: token,
      refresh: '${decoded?['refresh_token'] ?? ''}',
      expiresAt: _expiry(token),
    );
    writeValue(
      _sessionKey,
      jsonEncode({
        'token': token,
        'refresh': _session!.refresh,
        'expiresAt': _session!.expiresAt,
      }),
    );
    return null;
  }

  /// The account is made with the username in its hand, so the name keeps the
  /// capital letter the player typed rather than the folded one the email has.
  Future<BackendFault?> signUp(String username, String password) =>
      _auth('signup', {
        'email': '$username@$accountDomain',
        'password': password,
        'data': {'username': username},
      });

  Future<BackendFault?> signIn(String username, String password) => _auth(
    'token?grant_type=password',
    {'email': '$username@$accountDomain', 'password': password},
  );

  BackendFault _refusal(Map<String, dynamic>? body, int status) {
    final code = '${body?['error_code'] ?? body?['code'] ?? ''}';
    final message = '${body?['msg'] ?? body?['message'] ?? ''}'.toLowerCase();
    if (code == 'user_already_exists' ||
        message.contains('already registered')) {
      return BackendFault.taken;
    }
    if (code == 'invalid_credentials' || message.contains('invalid login')) {
      return BackendFault.refused;
    }
    if (status == 401 || status == 403) return BackendFault.denied;
    return BackendFault.refused;
  }

  Future<void> signOut() async {
    final refresh = _session?.refresh;
    _session = null;
    removeValue(_sessionKey);
    if (refresh == null || refresh.isEmpty) return;
    try {
      await _client.post(
        Uri.parse('$projectUrl/auth/v1/logout'),
        headers: await _headers(),
      );
    } on Exception {
      // A logout the server never heard of still logs the browser out.
    }
  }

  Future<Map<String, String>> _headers() async => {
    'apikey': projectKey,
    'Authorization': 'Bearer ${_session?.token ?? projectKey}',
    'Content-Type': 'application/json',
  };

  /// A token good for another hour, renewed quietly when it is nearly gone.
  Future<bool> _fresh() async {
    final session = _session;
    if (session == null) return false;
    if (session._stillGood) return true;
    final renewed = await _auth('token?grant_type=refresh_token', {
      'refresh_token': session.refresh,
    });
    return renewed == null;
  }

  Future<List<Map<String, dynamic>>> rows(
    String table, {
    String query = '',
  }) async {
    if (!await _fresh()) return const [];
    try {
      final reply = await _client.get(
        Uri.parse('$projectUrl/rest/v1/$table?$query'),
        headers: await _headers(),
      );
      if (reply.statusCode >= 400) return const [];
      final decoded = jsonDecode(reply.body);
      return decoded is List
          ? [
              for (final entry in decoded)
                Map<String, dynamic>.from(entry as Map),
            ]
          : const [];
    } on Exception {
      return const [];
    }
  }

  Future<bool> insert(String table, Map<String, Object?> row) =>
      _write('POST', table, row);

  /// Writes over the row that already holds [onConflict], which is how a saved
  /// beat keeps its name and still takes the new steps.
  Future<bool> upsert(
    String table,
    Map<String, Object?> row,
    String onConflict,
  ) => _write(
    'POST',
    table,
    row,
    query: 'on_conflict=$onConflict',
    prefer: 'resolution=merge-duplicates',
  );

  Future<bool> replace(String table, String query, Map<String, Object?> row) =>
      _write('PATCH', table, row, query: query);

  Future<bool> _write(
    String verb,
    String table,
    Map<String, Object?> row, {
    String query = '',
    String? prefer,
  }) async {
    if (!await _fresh()) return false;
    final uri = Uri.parse('$projectUrl/rest/v1/$table?$query');
    final body = jsonEncode(row);
    final headers = await _headers();
    if (prefer != null) headers['Prefer'] = prefer;
    try {
      final reply = verb == 'POST'
          ? await _client.post(uri, headers: headers, body: body)
          : await _client.patch(uri, headers: headers, body: body);
      return reply.statusCode < 400;
    } on Exception {
      return false;
    }
  }

  Future<bool> erase(String table, String query) async {
    if (!await _fresh()) return false;
    try {
      final reply = await _client.delete(
        Uri.parse('$projectUrl/rest/v1/$table?$query'),
        headers: await _headers(),
      );
      return reply.statusCode < 400;
    } on Exception {
      return false;
    }
  }
}
