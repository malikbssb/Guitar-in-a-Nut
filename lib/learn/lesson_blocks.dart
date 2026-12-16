import 'package:flutter/material.dart';

import 'lessons.dart';

/// The body of a lesson: the answer blocks drawn one under the other.
class LessonBlocks extends StatelessWidget {
  final List<LessonBlock> blocks;

  const LessonBlocks({super.key, required this.blocks});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [for (final block in blocks) _block(context, block)],
    );
  }

  Widget _block(BuildContext context, LessonBlock block) => switch (block) {
    Prose() => _prose(context, block.text),
    SubHeading() => _subHeading(context, block.text),
    Points() => _points(context, block.items),
    FactTable() => _factTable(context, block.columns, block.rows),
    TabStaff() => _tabStaff(context, block.lines),
    Hear() => _hear(context, block.actions),
    OpenSection() => _openSection(context, block.label, block.onTap),
  };

  Widget _prose(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  Widget _subHeading(BuildContext context, String text) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 12),
      child: Row(
        children: [
          Expanded(child: _rule(theme)),
          const SizedBox(width: 12),
          Text(
            text,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: _rule(theme)),
        ],
      ),
    );
  }

  Widget _rule(ThemeData theme) =>
      Divider(color: theme.colorScheme.onSurface.withValues(alpha: 0.14));

  Widget _points(BuildContext context, List<String> items) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 10),
                    child: _bullet(theme),
                  ),
                  Expanded(
                    child: Text(item, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bullet(ThemeData theme) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(
      color: theme.colorScheme.primary,
      shape: BoxShape.circle,
    ),
  );

  Widget _factTable(
    BuildContext context,
    List<String> columns,
    List<List<String>> rows,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: LessonTable(columns: columns, rows: rows),
      ),
    );
  }

  Widget _tabStaff(BuildContext context, List<String> lines) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            lines.join('\n'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _hear(BuildContext context, List<SoundAction> actions) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final action in actions)
            FilledButton.tonalIcon(
              onPressed: action.play,
              icon: const Icon(Icons.play_arrow),
              label: Text(action.label),
            ),
        ],
      ),
    );
  }

  Widget _openSection(BuildContext context, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.arrow_forward),
          label: Text(label),
        ),
      ),
    );
  }
}

/// A two-tone table of facts, wide enough to scroll sideways on a phone.
class LessonTable extends StatelessWidget {
  final List<String> columns;
  final List<List<String>> rows;

  const LessonTable({super.key, required this.columns, required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _row(
              theme,
              columns,
              background: scheme.primaryContainer.withValues(alpha: 0.35),
              bold: true,
            ),
          ),
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _row(
                theme,
                rows[i],
                background: i.isEven
                    ? scheme.surfaceContainer
                    : scheme.surfaceContainerHighest,
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
    ThemeData theme,
    List<String> cells, {
    Color? background,
    bool bold = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final cell in cells)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  cell,
                  style:
                      (bold
                              ? theme.textTheme.labelLarge
                              : theme.textTheme.bodySmall)
                          ?.copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
