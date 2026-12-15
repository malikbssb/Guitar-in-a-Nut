import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// Where the app asks for an account: the score page, because that is the
/// moment the numbers on screen look worth keeping.
///
/// It blocks nothing. A player who ignores it plays the next round the same
/// way they played this one, and the site keeps working with no account at
/// all on the device.
class RoundNudge extends StatelessWidget {
  final VoidCallback onOpenAccount;

  const RoundNudge({super.key, required this.onOpenAccount});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Text(
            L.t(
              context,
              'This round is not kept anywhere. An account remembers the '
              'score, the questions you trip on and the bars you write.',
            ),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('open-account'),
            onPressed: onOpenAccount,
            icon: const Icon(Icons.person_add_alt),
            label: Text(L.t(context, 'Make an account')),
          ),
        ],
      ),
    );
  }
}
