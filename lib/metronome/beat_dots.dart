import 'package:flutter/material.dart';

/// One light per beat, the one that just sounded lit up. With the stress on,
/// beat one is the bigger dot, the same way it is the louder hit.
class BeatDots extends StatelessWidget {
  final int beats;
  final int current;
  final bool stress;
  final Color color;
  final Color dim;

  const BeatDots({
    super.key,
    required this.beats,
    required this.current,
    required this.stress,
    required this.color,
    required this.dim,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var beat = 0; beat < beats; beat++)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: beat == 0 && stress ? 26 : 20,
              height: beat == 0 && stress ? 26 : 20,
              decoration: BoxDecoration(
                color: beat == current ? color : dim,
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.35),
                  width: 1.4,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
