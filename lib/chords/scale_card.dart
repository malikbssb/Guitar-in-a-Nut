import 'package:flutter/material.dart';

import '../audio/string_audio.dart';
import '../l10n/strings.dart';
import '../models/notes.dart';
import '../models/scales.dart';

/// The scale picker on the CHORDS page: which pattern, from which root, and
/// what kind of thing that pattern actually is.
class ScaleCard extends StatelessWidget {
  final GuitarScale scale;

  /// MIDI number of the root the notes are demoed from.
  final int rootMidi;

  /// A pitch class to start from when picking a new root.
  final int around;
  final ValueChanged<GuitarScale> onSelect;
  final ValueChanged<int> onSelectRoot;
  final VoidCallback onOpenNeckWithScale;

  const ScaleCard({
    super.key,
    required this.scale,
    required this.rootMidi,
    required this.around,
    required this.onSelect,
    required this.onSelectRoot,
    required this.onOpenNeckWithScale,
  });

  void _play({int octavesUp = 0}) =>
      playRun(scale.midisFrom(rootMidi + octave * octavesUp));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(34),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Picker(
            scale: scale,
            onSelect: (picked) {
              onSelect(picked);
              playRun(picked.midisFrom(rootMidi));
            },
          ),
          const ScaleIntro(),
          const SizedBox(height: 14),
          _Heading(scale: scale),
          Text(scale.blurb, style: smallText(context)),
          const SizedBox(height: 10),
          _RootPicker(
            scale: scale,
            rootMidi: rootMidi,
            around: around,
            onSelectRoot: onSelectRoot,
          ),
          const SizedBox(height: 10),
          _NotesLine(scale: scale, rootMidi: rootMidi),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.tonalIcon(
                onPressed: _play,
                icon: const Icon(Icons.play_arrow),
                label: Text(L.t(context, 'Hear the scale')),
              ),
              OutlinedButton.icon(
                onPressed: () => _play(octavesUp: 1),
                icon: const Icon(Icons.expand),
                label: Text(L.t(context, 'One octave higher')),
              ),
              OutlinedButton.icon(
                onPressed: onOpenNeckWithScale,
                icon: const Icon(Icons.grid_on),
                label: Text(L.t(context, 'Light it up on the neck')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The quiet body text every line of the scale card shares.
TextStyle? smallText(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall;

class _Picker extends StatelessWidget {
  final GuitarScale scale;
  final ValueChanged<GuitarScale> onSelect;

  const _Picker({required this.scale, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final shape in commonScales)
          ChoiceChip(
            label: Text(L.t(context, shape.name)),
            selected: scale == shape,
            onSelected: (_) => onSelect(shape),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final GuitarScale scale;

  const _Heading({required this.scale});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: [
        Text(
          L.t(context, scale.name),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            L.t(context, scale.short),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// The root note is the only thing a player controls here: the pattern of
/// frets never moves, the names on it do.
class _RootPicker extends StatelessWidget {
  final GuitarScale scale;
  final int rootMidi;
  final int around;
  final ValueChanged<int> onSelectRoot;

  const _RootPicker({
    required this.scale,
    required this.rootMidi,
    required this.around,
    required this.onSelectRoot,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(L.t(context, 'Root note'), style: smallText(context)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (index, note) in noteNames.indexed)
              ChoiceChip(
                label: Text(note),
                visualDensity: VisualDensity.compact,
                selected: rootMidi % 12 == index,
                onSelected: (_) =>
                    onSelectRoot(scaleRootMidi(index, around: around)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Everything the chosen pattern says about itself: the gaps, the notes, the
/// scale it shares its notes with, and the key it belongs in.
class _NotesLine extends StatelessWidget {
  final GuitarScale scale;
  final int rootMidi;

  const _NotesLine({required this.scale, required this.rootMidi});

  @override
  Widget build(BuildContext context) {
    final same = scale.sameNotesAs(rootMidi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(scale.kindLine, style: smallText(context)),
        const SizedBox(height: 6),
        Text(
          L.f(context, 'Frets between the degrees: {p}', {
            'p': scale.fretPattern,
          }),
          style: smallText(context),
        ),
        const SizedBox(height: 4),
        Text(
          L.f(context, '{name} on {root}: {notes}', {
            'name': L.t(context, scale.name),
            'root': PitchNames.of(rootMidi),
            'notes': scale.spelledFrom(rootMidi),
          }),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (same != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              L.f(context, 'Same notes as {pattern} on {root}.', {
                'pattern': L.t(context, same.pattern),
                'root': PitchNames.of(same.root),
              }),
              style: smallText(context),
            ),
          ),
        const SizedBox(height: 8),
        Text(L.t(context, 'Play it over'), style: smallText(context)),
        Text(scale.useOver, style: smallText(context)),
      ],
    );
  }
}

/// The collapsed answer to "are these scales or modes", with the whole modal
/// family listed so the rotation idea is visible rather than stated.
class ScaleIntro extends StatelessWidget {
  const ScaleIntro({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        shape: const Border(),
        title: Text(
          L.t(context, 'Is it a scale or a mode?'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        iconColor: scheme.primary,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _Prose(
            'A scale is any list of notes with a rule behind it. A mode is one '
            'specific trick: take a scale you already know, keep every note in '
            'it, and treat a different note as home. Nothing is added or '
            'removed, only the centre moves - and because the pattern of whole '
            'and half steps then falls in a new order, the mood changes.',
          ),
          _Prose(
            'So the difference on this page is real. Minor pentatonic, major '
            'pentatonic and blues are scales: notes picked by ear, five or six '
            'of them, with no parent. Major, Dorian, Phrygian, Lydian, '
            'Mixolydian, natural minor and Locrian are the seven modes of one '
            'scale - the same seven notes, started on degrees 1 to 7. Harmonic '
            'minor is neither: it is natural minor with the 7th pushed up a '
            'half step.',
          ),
          _Prose(
            'The root only relabels the pattern. Slide a shape two frets up '
            'and every note name moves two frets too, which is why guitarists '
            'think in shapes: one memorised shape serves all twelve keys.',
          ),
          _ModeTable(),
        ],
      ),
    );
  }
}

class _Prose extends StatelessWidget {
  final String text;

  const _Prose(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: smallText(context)),
  );
}

/// All seven rotations of C major in one column: identical notes, one home
/// note per row, which is the "which one fits this key" answer.
class _ModeTable extends StatelessWidget {
  const _ModeTable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          L.t(
            context,
            'One key, seven homes. All of these are the notes of C major: no '
            'sharps, no flats. Only the note that feels like home changes, and '
            'that is the whole difference between them.',
          ),
          style: theme.bodySmall,
        ),
        const SizedBox(height: 10),
        for (final mode in majorModes)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${mode.degree}.  ${homeNoteOf(mode)}  -  ${mode.name}',
              style: theme.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}
