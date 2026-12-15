import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../l10n/strings.dart';

/// The sign-in half of the statistics page: a name, a password, and nothing
/// else, because there is no email to confirm.
///
/// A visitor sees the same card. The site never asks for an account before it
/// lets you through, it only says what an account buys - and what it buys is no
/// longer tied to the machine it was bought on.
class AccountCard extends StatefulWidget {
  final AccountBook book;
  final VoidCallback onChanged;

  const AccountCard({super.key, required this.book, required this.onChanged});

  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  final _name = TextEditingController();
  final _password = TextEditingController();

  /// False reads "Sign in", true reads "Create account".
  bool _joining = false;
  AccountProblem _problem = AccountProblem.none;

  /// A sign-in is a round trip to the server, so the button stays out of reach
  /// until it comes back. Without this a double tap makes two requests.
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final problem = await (_joining
        ? widget.book.create(_name.text, _password.text)
        : widget.book.signIn(_name.text, _password.text));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
      _joining = problem == AccountProblem.none ? false : _joining;
      if (problem == AccountProblem.none) {
        _name.clear();
        _password.clear();
      }
    });
    widget.onChanged();
  }

  Future<void> _signOut() async {
    await widget.book.signOut();
    if (!mounted) return;
    setState(() => _problem = AccountProblem.none);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.book.current;
    return _Frame(
      title: L.t(context, 'Account'),
      children: [
        if (account != null)
          _SignedIn(account: account, onSignOut: _signOut)
        else ...[
          Text(
            L.t(
              context,
              'You do not need an account to use any of this. Making one is '
              'what lets the app remember your scores and save the bars you '
              'write, so it can tell you what to practise next.',
            ),
            style: _small(context),
          ),
          const SizedBox(height: 14),
          _Fields(
            name: _name,
            password: _password,
            onSubmit: _submit,
            error: _error(context),
          ),
          _Choices(
            joining: _joining,
            busy: _busy,
            onToggle: () => setState(() {
              _joining = !_joining;
              _problem = AccountProblem.none;
            }),
            onSubmit: _submit,
          ),
        ],
      ],
    );
  }

  /// What went wrong, in the words the player needs to fix it.
  String? _error(BuildContext context) {
    if (_problem == AccountProblem.none) return null;
    return switch (_problem) {
      AccountProblem.nameBlank => L.t(context, 'Pick a name first.'),
      AccountProblem.nameLong => L.t(
        context,
        'Names stay under 24 characters.',
      ),
      AccountProblem.nameTaken => L.t(context, 'That name is already taken.'),
      AccountProblem.passwordShort => L.t(
        context,
        'Six characters is the least it can be.',
      ),
      AccountProblem.badCredentials => L.t(
        context,
        'That name and password do not go together.',
      ),
      AccountProblem.offline => L.t(
        context,
        'The site could not be reached. Check your connection and try '
        'again.',
      ),
      AccountProblem.none => null,
    };
  }
}

class _SignedIn extends StatelessWidget {
  final Account account;
  final VoidCallback onSignOut;

  const _SignedIn({required this.account, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blurb = account.role.blurb;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(account.name, style: theme.textTheme.titleMedium),
              Text(
                L.t(context, account.role.label),
                style: theme.textTheme.bodySmall,
              ),
              if (blurb != null)
                Text(
                  L.t(context, blurb),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.tertiary,
                  ),
                ),
            ],
          ),
        ),
        OutlinedButton(
          key: const Key('sign-out'),
          onPressed: onSignOut,
          child: Text(L.t(context, 'Sign out')),
        ),
      ],
    );
  }
}

class _Fields extends StatelessWidget {
  final TextEditingController name;
  final TextEditingController password;
  final String? error;
  final VoidCallback onSubmit;

  const _Fields({
    required this.name,
    required this.password,
    required this.error,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('account-name'),
          controller: name,
          maxLength: 24,
          decoration: InputDecoration(
            labelText: L.t(context, 'Username'),
            counterText: '',
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('account-password'),
          controller: password,
          obscureText: true,
          decoration: InputDecoration(
            labelText: L.t(context, 'Password'),
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => onSubmit(),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _Choices extends StatelessWidget {
  final bool joining;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onSubmit;

  const _Choices({
    required this.joining,
    required this.busy,
    required this.onToggle,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final icon = busy
        ? Icons.hourglass_empty
        : (joining ? Icons.person_add_alt : Icons.login);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        SizedBox(
          width: 240,
          child: FilledButton.icon(
            key: Key(joining ? 'create-account' : 'sign-in'),
            onPressed: busy ? null : onSubmit,
            icon: Icon(icon),
            label: Text(
              L.t(
                context,
                busy
                    ? 'One moment...'
                    : joining
                    ? 'Create account'
                    : 'Sign in',
              ),
            ),
          ),
        ),
        TextButton(
          key: const Key('toggle-join'),
          onPressed: onToggle,
          child: Text(
            L.t(
              context,
              joining
                  ? 'I already have one'
                  : 'No account yet? Make one in ten seconds.',
            ),
          ),
        ),
        Text(
          L.t(
            context,
            'The name is yours across the whole site, and it cannot be taken '
            'back once it is made. Signing in from another computer finds the '
            'same account, the same role and the same numbers.',
          ),
          style: _small(context),
        ),
      ],
    );
  }
}

/// The rounded panel every card on this page sits in.
class _Frame extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Frame({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

TextStyle? _small(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall;

/// Reused by the readouts on the page next door.
Widget statsCard(BuildContext context, String title, List<Widget> children) =>
    _Frame(title: title, children: children);
