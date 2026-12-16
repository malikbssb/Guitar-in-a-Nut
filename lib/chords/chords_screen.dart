import 'package:flutter/material.dart';

import '../audio/string_audio.dart';
import '../l10n/strings.dart';
import '../models/chords.dart';
import '../models/notes.dart';
import '../models/scales.dart';
import '../widgets/chord_diagram.dart';
import 'scale_card.dart';

/// The shapes and patterns worth memorising, sorted by the key they live in.
/// Picking a chord also feeds the tuner, which then shows the note of every
/// string for that chord.
class ChordsScreen extends StatefulWidget {
  final Tuning tuning;
  final ChordShape? selected;
  final ValueChanged<ChordShape> onSelect;
  final VoidCallback onOpenTuner;

  /// Shared with the neck page so a scale picked here can light up there.
  final GuitarScale? scale;
  final int scaleRoot;
  final ValueChanged<GuitarScale> onSelectScale;
  final ValueChanged<int> onSelectRoot;
  final VoidCallback onOpenNeckWithScale;

  const ChordsScreen({
    super.key,
    required this.tuning,
    required this.selected,
    required this.onSelect,
    required this.onOpenTuner,
    required this.scale,
    required this.scaleRoot,
    required this.onSelectScale,
    required this.onSelectRoot,
    required this.onOpenNeckWithScale,
  });

  @override
  State<ChordsScreen> createState() => _ChordsScreenState();
}

class _ChordsScreenState extends State<ChordsScreen> {
  int get _rootMidi => widget.scaleRoot;

  void _pickChord(ChordShape chord) {
    playChord(chord.soundingMidis(widget.tuning.openMidis));
    widget.onSelect(chord);
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    final selected = widget.selected;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _heading(
            context,
            L.t(context, 'Chords, sorted by key'),
            L.t(
              context,
              'A key is a family of notes, and only a handful of chords sit '
              'inside it. The word above each shape is its degree: I is the '
              'home chord, V is the one pulling back to it. Numbers are '
              'fingers, o means play the open string, x means keep it silent.',
            ),
          ),
          for (final group in chordGroups) _group(context, group),
          if (selected != null) ...[
            const SizedBox(height: 16),
            _ChordDetail(
              chord: selected,
              tuning: widget.tuning,
              onOpenTuner: widget.onOpenTuner,
            ),
          ],
          const SizedBox(height: 28),
          _heading(
            context,
            L.t(context, 'Scales and modes'),
            L.t(
              context,
              'A scale is a set of notes you can play over a chord or a whole '
              'song. What matters on the neck is the gap in frets between two '
              'degrees. Tap a pattern to hear it.',
            ),
          ),
          const SizedBox(height: 16),
          ScaleCard(
            scale: scale ?? commonScales.first,
            rootMidi: _rootMidi,
            around: _rootMidi,
            onSelect: widget.onSelectScale,
            onSelectRoot: widget.onSelectRoot,
            onOpenNeckWithScale: widget.onOpenNeckWithScale,
          ),
        ],
      ),
    );
  }

  /// A section title with the one paragraph that makes it usable.
  Widget _heading(BuildContext context, String title, String blurb) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        Text(blurb, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _group(BuildContext context, ChordGroup group) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(L.t(context, group.name), style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(group.blurb, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final entry in group.chords)
                _ChordTile(
                  entry: entry,
                  selected: widget.selected == entry.chord,
                  onTap: () => _pickChord(entry.chord),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChordTile extends StatelessWidget {
  final KeyChord entry;
  final bool selected;
  final VoidCallback onTap;

  const _ChordTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.14)
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              entry.degree,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
            ChordDiagram(chord: entry.chord, width: 78),
          ],
        ),
      ),
    );
  }
}

class _ChordDetail extends StatelessWidget {
  final ChordShape chord;
  final Tuning tuning;
  final VoidCallback onOpenTuner;

  const _ChordDetail({
    required this.chord,
    required this.tuning,
    required this.onOpenTuner,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final midis = chord.soundingMidis(tuning.openMidis);
    final keys = groupsHolding(chord.name);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${chord.name} - ${chord.spelledNotes()}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Text(chord.blurb),
          const SizedBox(height: 6),
          Text(
            L.f(context, 'Frets, string 6 to 1: {line}', {
              'line': chord.fretLine,
            }),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            L.f(context, 'On {tuning}, those strings play {notes}.', {
              'tuning': L.t(context, tuning.short),
              'notes': chord
                  .soundingMidis(tuning.openMidis)
                  .map(PitchNames.withOctave)
                  .join(', '),
            }),
            style: theme.textTheme.bodySmall,
          ),
          for (final group in keys)
            Text(
              L.f(context, 'In {group} it is the {degree}.', {
                'group': L.t(context, group.name),
                'degree': group.chords
                    .firstWhere((entry) => entry.chord.name == chord.name)
                    .degree,
              }),
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => playChord(midis),
                icon: const Icon(Icons.play_arrow),
                label: Text(L.t(context, 'Hear the chord')),
              ),
              OutlinedButton.icon(
                onPressed: () => playRun(midis),
                icon: const Icon(Icons.graphic_eq),
                label: Text(L.t(context, 'One note at a time')),
              ),
              FilledButton.tonalIcon(
                onPressed: onOpenTuner,
                icon: const Icon(Icons.mic),
                label: Text(L.t(context, 'Check it on the tuner')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
