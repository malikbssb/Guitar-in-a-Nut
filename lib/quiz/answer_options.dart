import 'package:flutter/material.dart';

import '../widgets/option_button.dart';

/// The tappable answer list, shared by both quizzes. Scoring stays with the
/// caller: this only reports which option was picked.
class AnswerOptions extends StatelessWidget {
  const AnswerOptions({
    super.key,
    required this.options,
    required this.answerIndex,
    required this.picked,
    required this.revealed,
    required this.onPick,
  });

  final List<String> options;
  final int answerIndex;
  final int? picked;
  final bool revealed;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OptionButton(
              text: options[i],
              isAnswer: i == answerIndex,
              isPicked: i == picked,
              revealed: revealed,
              onTap: () => onPick(i),
            ),
          ),
      ],
    );
  }
}
