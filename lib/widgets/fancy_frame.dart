import 'package:flutter/material.dart';

/// Double border and a warm inner plate, so the framing pages read as the
/// cover and the last page of the app rather than another card.
class FancyFrame extends StatelessWidget {
  final Widget child;

  const FancyFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary, scheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: scheme.onSurface.withValues(alpha: 0.1)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: child,
        ),
      ),
    );
  }
}
