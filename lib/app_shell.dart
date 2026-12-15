import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

import 'accounts/account.dart';
import 'chords/chords_screen.dart';
import 'drum/drum_machine_screen.dart';
import 'l10n/strings.dart';
import 'learn/learn_screen.dart';
import 'metronome/metronome_screen.dart';
import 'models/chords.dart';
import 'models/notes.dart';
import 'models/scales.dart';
import 'neck/neck_screen.dart';
import 'quiz/ear_training_screen.dart';
import 'quiz/quiz_data.dart';
import 'quiz/quiz_screen.dart';
import 'stats/stats_screen.dart';
import 'store/backend.dart';
import 'tuner/tuner_screen.dart';
import 'widgets/nav_rail.dart';
import 'widgets/settings_fab.dart';
import 'widgets/theme_fab.dart';
import 'widgets/tuning_menu.dart';
import 'widgets/wood_logo.dart';

/// Below this width the rail collapses to icons, the tagline drops under the
/// header and the opened menu floats over the page.
const compactShellWidth = 640;

/// Frame of the application: wooden logo on the top left, the tuning menu on
/// the right, and a rail on the left that widens when you tap it.
class AppShell extends StatefulWidget {
  final bool lightMode;
  final VoidCallback onToggleTheme;
  final ValueChanged<AppLang> onLang;

  /// Whose account the pages read. Left out in the app, which opens the real
  /// database; a screenshot rig or a test brings a stand-in so neither of them
  /// writes into the site.
  final AccountBook? book;

  const AppShell({
    super.key,
    required this.lightMode,
    required this.onToggleTheme,
    required this.onLang,
    this.book,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// null means the tuner, which is also the home screen.
  AppSection? _section;
  bool _railOpen = false;

  /// The lesson LEARN should open straight away, set by the tuner guide.
  int? _learnLesson;

  Tuning _tuning = tunings.first;
  int? _stringIndex;
  ChordShape? _chord;

  /// Who is using this browser, if anyone. The shell holds it because the
  /// quizzes write to it and the statistics page reads it, and both have to
  /// agree on the same account.
  late final AccountBook _book = widget.book ?? AccountBook(Backend());

  @override
  void initState() {
    super.initState();
    // Who is signed in changes what several pages show, and the answer arrives
    // from a request rather than from a tap on the page being looked at.
    _book.addListener(_accountChanged);
    // Finding out who was last signed in is a request, so the page is drawn
    // first and the account lands on it a moment later.
    unawaited(_book.restore());
  }

  void _accountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _book.removeListener(_accountChanged);
    super.dispose();
  }

  /// The two pages that keep time are reached by the space bar through their
  /// state, since only they know whether a run is going on.
  final GlobalKey<MetronomeScreenState> _metronomeKey = GlobalKey(
    debugLabel: 'metronome',
  );
  final GlobalKey<DrumMachineScreenState> _drumKey = GlobalKey(
    debugLabel: 'drum',
  );

  /// Space starts and stops the machine on screen. Hands full of guitar have
  /// nothing left for a mouse, and the pages stay alive in the stack, so only
  /// the one being looked at is asked: a metronome running while the player
  /// reads a lesson keeps running.
  KeyEventResult _spaceBar(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    final toggle = switch (_section) {
      AppSection.metronome => _metronomeKey.currentState?.togglePlay,
      AppSection.drumMachine => _drumKey.currentState?.togglePlay,
      _ => null,
    };
    if (toggle == null) return KeyEventResult.ignored;
    toggle();
    return KeyEventResult.handled;
  }

  /// The scale the CHORDS page demos and the NECK page can light up.
  GuitarScale _scale = commonScales.first;
  int _scaleRoot = tunings.first.openMidis.first + 12;
  bool _highlightScale = false;

  void _go(AppSection? section, {int? lesson}) => setState(() {
    _section = section;
    _learnLesson = section == AppSection.learn ? lesson : null;
    // On a phone the opened rail covers most of the content, so it folds
    // back as soon as a choice is made.
    if (MediaQuery.sizeOf(context).width < compactShellWidth) _railOpen = false;
  });

  String _tagline(BuildContext context) => switch (_section) {
    null => L.t(
      context,
      'Enable your microphone, pluck a string and get to tuning!',
    ),
    AppSection.chords => L.f(
      context,
      '{n} shapes, sorted by the key they fit '
      'in.',
      {'n': '${allChords.length}'},
    ),
    AppSection.neck => L.t(context, 'Every note of the neck, one tap away.'),
    AppSection.learn => L.t(
      context,
      'Short pages that answer the questions beginners ask.',
    ),
    AppSection.quiz => L.f(
      context,
      'Questions drawn from a pool of {n}. Pick the level and the length.',
      {'n': '${quizPool.length}'},
    ),
    AppSection.earTraining => L.t(
      context,
      'No names on screen. Listen, guess, then read why.',
    ),
    AppSection.metronome => L.t(
      context,
      'Set the speed, count the bar, pick the click.',
    ),
    AppSection.drumMachine => L.t(
      context,
      'Build a bar of drums, one step at a time.',
    ),
    AppSection.statistics => L.t(
      context,
      'An account is what turns a finished round into something to work on.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: ThemeFab(
        lightMode: widget.lightMode,
        onPressed: widget.onToggleTheme,
      ),
      // The whole frame, not just the page: the rail and the header are tapped
      // on the way to a metronome session, and a key only reaches a handler
      // that sits above whatever holds the focus.
      body: Focus(
        autofocus: true,
        onKeyEvent: _spaceBar,
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  _header(context),
                  Expanded(child: _content(context)),
                ],
              ),
            ),
            // The rail runs the full height, so a gear pinned to the corner
            // would sit on top of the last section and swallow its taps.
            Positioned(
              left: 12 + (_railOpen ? expandedRailWidth : collapsedRailWidth),
              bottom: 12,
              child: SettingsFab(
                onLang: widget.onLang,
                onToggleTheme: widget.onToggleTheme,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < compactShellWidth;
        final logo = WoodLogo(
          onTap: () => _go(null),
          height: compact ? 40 : 56,
        );
        final menu = TuningMenu(
          tuning: _tuning,
          maxLabelWidth: compact ? 110 : 190,
          onChanged: (tuning) => setState(() {
            _tuning = tuning;
            _stringIndex = null;
          }),
        );
        final tagline = Text(
          _tagline(context),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontStyle: FontStyle.italic,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );

        return Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.12),
              ),
            ),
          ),
          // A phone cannot fit logo, tagline and tuning menu side by
          // side, so the tagline drops under them.
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        logo,
                        const SizedBox(width: 10),
                        Expanded(child: menu),
                      ],
                    ),
                    const SizedBox(height: 10),
                    tagline,
                  ],
                )
              : Row(
                  children: [
                    logo,
                    const SizedBox(width: 20),
                    Expanded(child: tagline),
                    const SizedBox(width: 16),
                    menu,
                  ],
                ),
        );
      },
    );
  }

  Widget _content(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rail = NavRail(
          expanded: _railOpen,
          current: _section,
          onSelect: _go,
          onToggle: () => setState(() => _railOpen = !_railOpen),
        );

        // On a phone the opened menu floats over the page: pushing it
        // aside would leave a few usable pixels for the content.
        if (constraints.maxWidth < compactShellWidth) {
          return Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.only(left: collapsedRailWidth),
                  child: _pages(),
                ),
              ),
              if (_railOpen)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _railOpen = false),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: 0,
                top: 0,
                bottom: 0,
                child: rail,
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            rail,
            Expanded(child: _pages()),
          ],
        );
      },
    );
  }

  /// Sections keep a readable column instead of stretching across a wide
  /// desktop window.
  Widget _pages() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 980),
      child: IndexedStack(
        index: _section == null ? 0 : _section!.index + 1,
        children: [
          TunerScreen(
            tuning: _tuning,
            stringIndex: _stringIndex,
            chord: _chord,
            onPickString: (index) => setState(() {
              _chord = null;
              _stringIndex = index;
            }),
            onOpenGuide: () => _go(AppSection.learn, lesson: 0),
          ),
          ChordsScreen(
            tuning: _tuning,
            selected: _chord,
            onSelect: (chord) => setState(() => _chord = chord),
            onOpenTuner: () => _go(null),
            scale: _scale,
            scaleRoot: _scaleRoot,
            onSelectScale: (scale) => setState(() => _scale = scale),
            onSelectRoot: (midi) => setState(() => _scaleRoot = midi),
            onOpenNeckWithScale: () => setState(() {
              _highlightScale = true;
              _go(AppSection.neck);
            }),
          ),
          NeckScreen(
            tuning: _tuning,
            scale: _scale,
            scaleRoot: _scaleRoot,
            highlightScale: _highlightScale,
            onSelectScale: (scale) => setState(() => _scale = scale),
            onSelectRoot: (midi) => setState(() => _scaleRoot = midi),
            onToggleHighlight: (on) => setState(() => _highlightScale = on),
          ),
          LearnScreen(
            tuning: _tuning,
            openLesson: _learnLesson,
            onOpenTuner: () => _go(null),
            onOpenChords: () => _go(AppSection.chords),
            onOpenNeck: () => _go(AppSection.neck),
            onOpenQuiz: () => _go(AppSection.quiz),
            onOpenEarTraining: () => _go(AppSection.earTraining),
            onOpenMetronome: () => _go(AppSection.metronome),
          ),
          QuizScreen(
            book: _book,
            onOpenAccount: () => _go(AppSection.statistics),
          ),
          EarTrainingScreen(
            book: _book,
            onOpenAccount: () => _go(AppSection.statistics),
          ),
          MetronomeScreen(key: _metronomeKey),
          DrumMachineScreen(
            key: _drumKey,
            book: _book,
            onOpenAccount: () => _go(AppSection.statistics),
          ),
          StatsScreen(book: _book),
        ],
      ),
    ),
  );
}
