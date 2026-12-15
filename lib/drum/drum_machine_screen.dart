import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../audio/click_voice.dart';
import '../audio/drum_engine.dart';
import '../l10n/strings.dart';
import '../widgets/tempo_controls.dart';
import 'bar_strip.dart';
import 'drum_grid.dart';
import 'drum_patterns.dart';
import 'drum_slots.dart';

/// What the space bar and the two Play buttons choose between: the whole set
/// of bars, or only the one the grid is showing.
enum DrumRun { song, bar }

/// The drum machine: bars of sixteenth notes, one lane per sample the
/// metronome already ships. Tapping a cell puts a drum on that step, the grid
/// shows the bar being written, and Play runs every bar in order on a loop.
class DrumMachineScreen extends StatefulWidget {
  /// Whose saved beats to list. A visitor gets the machine with nothing
  /// saved, since the browser has no one to file them under.
  final AccountBook book;

  /// The STATISTICS page, where an account is made.
  final VoidCallback onOpenAccount;

  const DrumMachineScreen({
    super.key,
    required this.book,
    required this.onOpenAccount,
  });

  @override
  State<DrumMachineScreen> createState() => DrumMachineScreenState();
}

class DrumMachineScreenState extends State<DrumMachineScreen> {
  static const int _minBpm = 40;
  static const int _maxBpm = 200;

  int _bpm = 100;

  /// Which of the two Play buttons is lit. The value also survives a stop, so
  /// the space bar resumes the run the player last asked for.
  DrumRun _run = DrumRun.song;
  bool _playing = false;

  /// The song, in the order Play runs it. The rock beat opens it, so the first
  /// tap of Play is not silence.
  final List<DrumBar> _bars = [DrumBar.from(drumPresets.first)];

  /// Which bar the grid is showing and tapping edits.
  int _writing = 0;

  /// What the next saved set will be called.
  final _slotName = TextEditingController();

  /// The saved beats of whoever is signed in. The page stays alive in the
  /// shell's stack, so it follows the account rather than the tap.
  DrumSlots? _slots;

  @override
  void initState() {
    super.initState();
    // The Save button is dead until there is a name to save under, and the
    // field is the only thing that decides that.
    _slotName.addListener(() {
      if (mounted) setState(() {});
    });
    widget.book.addListener(_readSlots);
    _readSlots();
  }

  String _owner() => widget.book.current?.id ?? '';

  Future<void> _readSlots() async {
    final owner = _owner();
    final slots = await DrumSlots.of(widget.book);
    if (!mounted || _owner() != owner) return;
    setState(() => _slots = slots);
  }

  /// The playhead as an index into the whole song, so the strip and the grid
  /// can both light from one number. Minus one once stopped.
  int _cursor = -1;

  /// A single bar is numbered from its own downbeat, so the playhead has to be
  /// read as a step of the bar the grid is showing.
  int get _sounding {
    if (_cursor < 0) return -1;
    return _run == DrumRun.bar ? _writing : _cursor ~/ drumSteps;
  }

  int get _stepInBar => _cursor < 0 ? -1 : _cursor % drumSteps;

  @override
  void dispose() {
    stopDrumLoop();
    widget.book.removeListener(_readSlots);
    _slotName.dispose();
    super.dispose();
  }

  /// The engine hands over a step of the run, not of a bar, and asks again for
  /// each booking, so the bars may grow and shrink while it runs. Playing one
  /// bar reads the bar the grid is on, which means a card tapped mid-loop
  /// changes what comes round next without a restart.
  List<ClickVoice> _voicesAt(int step) {
    if (_run == DrumRun.bar) return _bars[_writing].voicesOn(step);
    final bar = step ~/ drumSteps;
    if (bar >= _bars.length) return const [];
    return _bars[bar].voicesOn(step % drumSteps);
  }

  void _start(DrumRun run) {
    setState(() {
      _run = run;
      _playing = true;
      _cursor = -1;
    });
    startDrumLoop(
      bpm: _bpm.toDouble(),
      stepCount: () =>
          _run == DrumRun.bar ? drumSteps : _bars.length * drumSteps,
      voicesAt: _voicesAt,
      onStep: (step) {
        if (mounted) setState(() => _cursor = step);
      },
    );
  }

  void _stop() {
    stopDrumLoop();
    setState(() {
      _playing = false;
      _cursor = -1;
    });
  }

  /// What the space bar does: stop whatever is running, or start the run the
  /// player last picked.
  void togglePlay() {
    if (_playing) {
      _stop();
    } else {
      _start(_run);
    }
  }

  void _setBpm(int bpm) {
    final next = bpm.clamp(_minBpm, _maxBpm);
    if (next == _bpm) return;
    setState(() => _bpm = next);
    setDrumTempo(next.toDouble());
  }

  void _toggle(ClickVoice lane, int step) {
    setState(() => _bars[_writing].toggle(lane, step));
  }

  void _load(DrumPattern pattern) {
    setState(() => _bars[_writing] = DrumBar.from(pattern));
  }

  void _clear() {
    setState(() => _bars[_writing].clear());
  }

  /// A fresh bar lands after the one being written, not at the end of the
  /// song, so bars can be inserted into the middle of a running order.
  void _addBar({DrumBar? copy}) {
    setState(() {
      _bars.insert(_writing + 1, copy ?? DrumBar({}));
      _writing += 1;
    });
  }

  void _deleteBar() {
    if (_bars.length == 1) return;
    setState(() {
      _bars.removeAt(_writing);
      if (_writing >= _bars.length) _writing = _bars.length - 1;
      // The song is shorter than the pass the engine booked, so the playhead
      // is parked until the next one arrives.
      _cursor = -1;
    });
  }

  /// The saved sets belong to whoever is signed in, and they come from the
  /// site rather than this machine. A visitor gets the machine with nothing
  /// kept, and the reason is said out loud rather than hidden: the moment to
  /// make an account is while a beat you like is on screen.
  Widget _slotSection(BuildContext context) {
    final theme = Theme.of(context);
    final slots = _slots;
    final signedIn = widget.book.isSignedIn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                L.t(context, 'Saved beats'),
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (slots != null) Text('${slots.slots.length}/${DrumSlots.max}'),
          ],
        ),
        const SizedBox(height: 8),
        if (!signedIn) ...[
          Text(
            L.t(
              context,
              'An account keeps up to eight of these sets on the site, so they '
              'are still there from another computer. Without one the grid '
              'starts empty every time the page reloads.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('open-account'),
              onPressed: widget.onOpenAccount,
              icon: const Icon(Icons.person_add_alt),
              label: Text(L.t(context, 'Make an account')),
            ),
          ),
        ] else if (slots == null) ...[
          Text(
            L.t(context, 'Reading your saved beats.'),
            style: theme.textTheme.bodySmall,
          ),
        ] else ...[
          _SlotField(
            name: _slotName,
            canSave: _slotName.text.trim().isNotEmpty && slots.hasRoom,
            onSubmit: _saveSlot,
          ),
          const SizedBox(height: 8),
          if (slots.slots.isEmpty)
            Text(
              L.t(context, 'Nothing saved yet.'),
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in slots.slots)
                  InputChip(
                    key: Key('slot-${slot.name}'),
                    label: Text(_slotLabel(context, slot)),
                    onPressed: () => _loadSlot(slot),
                    onDeleted: () => _deleteSlot(slot.name),
                  ),
              ],
            ),
          const SizedBox(height: 6),
          Text(
            slots.hasRoom
                ? L.t(
                    context,
                    'Saving over a name you already used replaces that set. '
                    'A chip loads its bars back into the grid.',
                  )
                : L.t(
                    context,
                    'Eight sets is the most one account keeps. Delete one to '
                    'save another.',
                  ),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  String _slotLabel(BuildContext context, DrumSlot slot) => L.f(
    context,
    slot.bars.length == 1 ? '{name} - {n} bar' : '{name} - {n} bars',
    {'name': slot.name, 'n': '${slot.bars.length}'},
  );

  Future<void> _saveSlot() async {
    final slots = _slots;
    final name = _slotName.text.trim();
    if (slots == null || name.isEmpty) return;
    final saved = await slots.save(name, _bars);
    if (!mounted) return;
    if (saved) _slotName.clear();
    setState(() {});
    if (saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          L.t(context, 'This beat could not be saved. Check your connection.'),
        ),
      ),
    );
  }

  /// Loading is a new song, so the playhead is parked until the next pass
  /// arrives; the loop itself keeps running on whatever bars are now there.
  void _loadSlot(DrumSlot slot) {
    setState(() {
      _bars
        ..clear()
        ..addAll([for (final bar in slot.bars) bar.copied()]);
      _writing = 0;
      _cursor = -1;
    });
  }

  Future<void> _deleteSlot(String name) async {
    final slots = _slots;
    if (slots == null) return;
    await slots.remove(name);
    if (mounted) setState(() {});
  }

  Widget _tempoCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TempoRow(bpm: _bpm, onNudge: (delta) => _setBpm(_bpm + delta)),
          TempoSlider(
            bpm: _bpm,
            min: _minBpm,
            max: _maxBpm,
            onChanged: _setBpm,
          ),
          TempoPresetChips(
            bpm: _bpm,
            onSelect: _setBpm,
            trailing: _runButton(
              DrumRun.bar,
              context,
              label: 'Play',
              icon: Icons.bolt,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            L.t(context, 'The space bar drives whichever run is lit.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  /// One of the two Play buttons. The running one reads Stop, and pressing the
  /// other hands the loop over to it, so a bar can be checked inside a song
  /// without hunting for the button that started it.
  Widget _runButton(
    DrumRun run,
    BuildContext context, {
    required String label,
    required IconData icon,
  }) {
    final stopping = _playing && _run == run;
    return FilledButton.tonalIcon(
      key: Key('run-${run.name}'),
      onPressed: () => stopping ? _stop() : _start(run),
      icon: Icon(stopping ? Icons.stop : icon),
      label: Text(L.t(context, stopping ? 'Stop' : label)),
    );
  }

  Widget _barSection(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                L.t(context, 'Bars'),
                style: theme.textTheme.titleSmall,
              ),
            ),
            Text('${_bars.length}', style: theme.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 6),
        BarStrip(
          bars: _bars,
          writing: _writing,
          sounding: _sounding,
          stepInBar: _stepInBar,
          onSelect: (index) => setState(() => _writing = index),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _runButton(
              DrumRun.song,
              context,
              label: 'Play all bars',
              icon: Icons.play_arrow,
            ),
            ActionChip(
              key: const Key('add-bar'),
              avatar: const Icon(Icons.add),
              label: Text(L.t(context, 'Add bar')),
              onPressed: () => _addBar(),
            ),
            ActionChip(
              key: const Key('copy-bar'),
              avatar: const Icon(Icons.copy_all_outlined),
              label: Text(L.t(context, 'Copy bar')),
              onPressed: () => _addBar(copy: _bars[_writing].copied()),
            ),
            if (_bars.length > 1)
              ActionChip(
                key: const Key('delete-bar'),
                avatar: const Icon(Icons.delete_outline),
                label: Text(L.t(context, 'Delete bar')),
                onPressed: _deleteBar,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          L.t(
            context,
            'Play loops only the bar you picked. Play all bars loops the set '
            'in order. A preset or Clear touches the bar being written.',
          ),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _presetRow(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final pattern in drumPresets)
          ActionChip(
            label: Text(L.t(context, pattern.name)),
            onPressed: () => _load(pattern),
          ),
        ActionChip(label: Text(L.t(context, 'Clear')), onPressed: _clear),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            L.t(context, 'Drum machine'),
            style: theme.textTheme.titleMedium,
          ),
          Text(
            L.t(context, 'Tap a cell to put a drum on that step.'),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          _tempoCard(context),
          const SizedBox(height: 22),
          _barSection(context),
          const SizedBox(height: 22),
          _slotSection(context),
          const SizedBox(height: 18),
          Text(L.t(context, 'Start from'), style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          _presetRow(context),
          const SizedBox(height: 18),
          DrumGrid(
            hits: _bars[_writing].hits,
            current: _sounding == _writing ? _stepInBar : -1,
            onTapCell: _toggle,
          ),
          const SizedBox(height: 10),
          Text(
            L.t(context, 'Four cells to a beat, sixteen to a bar.'),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// A name and the button that files the current bars under it.
class _SlotField extends StatelessWidget {
  final TextEditingController name;
  final bool canSave;
  final VoidCallback onSubmit;

  const _SlotField({
    required this.name,
    required this.canSave,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TextField(
            key: const Key('slot-name'),
            controller: name,
            maxLength: 20,
            decoration: InputDecoration(
              labelText: L.t(context, 'Name this beat'),
              counterText: '',
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => onSubmit(),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          key: const Key('save-slot'),
          onPressed: canSave ? onSubmit : null,
          icon: const Icon(Icons.save_outlined),
          label: Text(L.t(context, 'Save')),
        ),
      ],
    );
  }
}
