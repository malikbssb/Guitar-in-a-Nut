import 'package:flutter/material.dart';

import '../audio/string_audio.dart';
import '../l10n/strings.dart';
import '../models/notes.dart';
import '../models/scales.dart';
import 'fretboard.dart';
import 'neck_geometry.dart';

/// Tappable map of the neck. The lowest string sits at the bottom, the way
/// the guitar looks when you hold it, and the scale switch paints one shape
/// over the neck.
class NeckScreen extends StatefulWidget {
  final Tuning tuning;

  /// Shared with the CHORDS page: the same scale is selected in both places.
  final GuitarScale scale;
  final int scaleRoot;
  final bool highlightScale;
  final ValueChanged<GuitarScale> onSelectScale;
  final ValueChanged<int> onSelectRoot;
  final ValueChanged<bool> onToggleHighlight;

  /// Whether the board starts out reaching all 24 frets.
  final bool extended;

  /// Whether the board starts out drawn twice as large.
  final bool zoomed;

  const NeckScreen({
    super.key,
    required this.tuning,
    required this.scale,
    required this.scaleRoot,
    required this.highlightScale,
    required this.onSelectScale,
    required this.onSelectRoot,
    required this.onToggleHighlight,
    this.extended = false,
    this.zoomed = false,
  });

  @override
  State<NeckScreen> createState() => _NeckScreenState();
}

class _NeckScreenState extends State<NeckScreen> {
  NeckCell? _cell;
  bool _showNotes = true;
  bool _showDots = true;

  /// Off shows the twelve frets a beginner needs, on reaches the whole neck.
  late bool _extended;

  /// Off draws the board to fit the window, on draws it twice as large and
  /// lets the reader scroll, which is what makes the names legible on a phone.
  late bool _zoomed;

  @override
  void initState() {
    super.initState();
    _extended = widget.extended;
    _zoomed = widget.zoomed;
  }

  int get _fretsShown => _extended ? 24 : 12;

  double get _zoom => _zoomed ? 2 : 1;

  int get _midi => _cell!.midiOn(widget.tuning);

  /// Pitch classes of the selected scale, so the neck can light them up
  /// whatever string the visitor is tuning to.
  Set<int> get _scaleClasses => {
    for (final interval in widget.scale.intervals)
      (widget.scaleRoot + interval) % 12,
  };

  void _select(NeckCell cell) {
    playNote(cell.midiOn(widget.tuning));
    setState(() => _cell = cell);
  }

  /// Roots stay inside the octave the rest of the app demos scales in, so
  /// tapping twelve chips in a row never walks the highlight off the neck.
  int _rootAt(int pitch) =>
      scaleRootMidi(pitch, around: widget.tuning.openMidis.first + octave);

  void _setExtended(bool on) => setState(() {
    _extended = on;
    // A fret past the shortened neck would fall off the board.
    if (on == false && (_cell?.fret ?? 0) > 12) _cell = null;
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                L.f(context, '{short} up to fret {n}', {
                  'short': L.t(context, widget.tuning.short),
                  'n': '$_fretsShown',
                }),
                style: theme.textTheme.titleMedium,
              ),
              ..._labeledSwitch(
                'notes-switch',
                'note names',
                _showNotes,
                (v) => setState(() => _showNotes = v),
              ),
              ..._labeledSwitch(
                'frets-switch',
                '24 frets',
                _extended,
                _setExtended,
              ),
              ..._labeledSwitch(
                'zoom-switch',
                'zoom',
                _zoomed,
                (v) => setState(() => _zoomed = v),
              ),
              ..._labeledSwitch(
                'dots-switch',
                'inlay dots',
                _showDots,
                (v) => setState(() => _showDots = v),
              ),
              ..._labeledSwitch(
                'scale-switch',
                'scale',
                widget.highlightScale,
                widget.onToggleHighlight,
              ),
            ],
          ),
          if (widget.highlightScale) ..._scalePanel(theme),
          const SizedBox(height: 12),
          Text(
            L.t(
              context,
              'Tap any position to hear it and read its name. The left column '
              'sits behind the nut, so it is the string played open.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _boardCard(theme),
        ],
      ),
    );
  }

  /// A caption and its switch, as two children of the Wrap above.
  List<Widget> _labeledSwitch(
    String key,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) => [
    Text(L.t(context, label), style: Theme.of(context).textTheme.bodySmall),
    Switch(key: Key(key), value: value, onChanged: onChanged),
  ];

  List<Widget> _scalePanel(ThemeData theme) => [
    const SizedBox(height: 14),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final shape in commonScales)
          ChoiceChip(
            label: Text(L.t(context, shape.name)),
            selected: widget.scale == shape,
            onSelected: (_) => widget.onSelectScale(shape),
          ),
      ],
    ),
    const SizedBox(height: 10),
    Text(
      L.f(context, '{name} on {root}: {notes}', {
        'name': L.t(context, widget.scale.name),
        'root': PitchNames.withOctave(widget.scaleRoot),
        'notes': widget.scale
            .midisFrom(widget.scaleRoot)
            .map(PitchNames.of)
            .join(' '),
      }),
      style: theme.textTheme.titleSmall,
    ),
    const SizedBox(height: 8),
    Text(L.t(context, 'root note'), style: theme.textTheme.bodySmall),
    Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var pitch = 0; pitch < 12; pitch++)
          ChoiceChip(
            label: Text(noteNames[pitch]),
            selected: widget.scaleRoot % 12 == pitch,
            onSelected: (_) => widget.onSelectRoot(_rootAt(pitch)),
          ),
      ],
    ),
    const SizedBox(height: 8),
    Text(
      L.t(
        context,
        'Every dot of that colour is one of those notes, on every '
        'string. The brighter dots are the root.',
      ),
      style: theme.textTheme.bodySmall,
    ),
  ];

  Widget _boardCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          Fretboard(
            tuning: widget.tuning,
            fretsShown: _fretsShown,
            zoom: _zoom,
            showNotes: _showNotes,
            showDots: _showDots,
            selected: _cell,
            scaleClasses: widget.highlightScale ? _scaleClasses : const {},
            scaleRoot: widget.highlightScale ? widget.scaleRoot % 12 : null,
            onTapCell: _select,
          ),
          if (_cell != null) _readout(theme),
        ],
      ),
    );
  }

  Widget _readout(ThemeData theme) {
    final cell = _cell!;
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          L.f(context, 'String {n} - {pos}', {
            'n': '${stringNumbers[cell.stringIndex]}',
            'pos': cell.fret == 0
                ? L.t(context, 'open')
                : L.f(context, 'fret {n}', {'n': '${cell.fret}'}),
          }),
          style: theme.textTheme.titleSmall,
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '${PitchNames.withOctave(_midi)} - '
                '${PitchNames.frequencyOf(_midi).toStringAsFixed(1)} Hz',
              ),
            ),
            IconButton(
              tooltip: L.t(context, 'Play again'),
              icon: const Icon(Icons.volume_up),
              onPressed: () => playNote(_midi),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          L.f(context, 'Its 5th is {a} and its octave is {b}.', {
            'a': PitchNames.of(_midi + perfectFifth),
            'b': PitchNames.withOctave(_midi + octave),
          }),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
