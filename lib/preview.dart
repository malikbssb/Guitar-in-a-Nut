import 'package:flutter/material.dart';

import 'accounts/account.dart';
import 'app_shell.dart';
import 'audio/click_engine.dart';
import 'audio/click_samples.dart';
import 'chords/chords_screen.dart';
import 'drum/drum_machine_screen.dart';
import 'drum/drum_patterns.dart';
import 'drum/drum_slots.dart';
import 'l10n/strings.dart';
import 'learn/learn_screen.dart';
import 'learn/lessons.dart';
import 'main.dart';
import 'metronome/metronome_screen.dart';
import 'models/chords.dart';
import 'models/notes.dart';
import 'models/scales.dart';
import 'neck/neck_screen.dart';
import 'quiz/ear_training_screen.dart';
import 'quiz/quiz_screen.dart';
import 'start/start_screen.dart';
import 'stats/stats_screen.dart';
import 'store/memory_backend.dart';
import 'theory/theory_screen.dart';
import 'widgets/settings_sheet.dart';

/// Scratch entry used only to screenshot individual screens head-lessly.
///
/// The fragment picks the page, and an optional language in front of it:
/// `#/neck`, `#/fr/neck`, `#/fr/settings`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Same startup as the real app, so a click here is the click the user hears.
  await loadClickSamples();
  await prepareClickEngine();
  runApp(const _PreviewApp());
}

class _PreviewApp extends StatefulWidget {
  const _PreviewApp();

  @override
  State<_PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<_PreviewApp> {
  AppLang _lang = AppLang.en;
  String _page = '';
  bool _lightMode = false;

  /// The screens that ask who is playing get a stand-in database, never the
  /// live one: a screenshot must not write into the teacher's site.
  late final AccountBook _book;

  /// The one page that needs the stand-in to already hold something. Nothing is
  /// built until the fills land, so the screen reads its saved beats the way a
  /// player who signed in on another machine would.
  bool _ready = true;

  AccountBook _openBook() {
    final book = AccountBook(MemoryBackend());
    if (_page == 'drum-slots') {
      _ready = false;
      _fillDemo(book);
    }
    return book;
  }

  Future<void> _fillDemo(AccountBook book) async {
    await book.create('Ana', 'acoustic');
    final slots = await DrumSlots.of(book);
    for (final preset in drumPresets) {
      await slots?.save(preset.name, [DrumBar.from(preset)]);
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  void initState() {
    super.initState();
    final route = _read();
    _lang = route.lang;
    _page = route.page;
    _lightMode = _page == 'light';
    _book = _openBook();
  }

  ({AppLang lang, String page}) _read() {
    final segments = Uri.base.fragment
        .split('/')
        .where((part) => part.isNotEmpty)
        .toList();
    var lang = AppLang.en;
    var page = '';
    if (segments.isNotEmpty &&
        (segments.first == 'fr' || segments.first == 'en')) {
      lang = segments.first == 'fr' ? AppLang.fr : AppLang.en;
      page = segments.length > 1 ? segments[1] : '';
    } else if (segments.isNotEmpty) {
      page = segments.first;
    }
    return (lang: lang, page: page);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: _lightMode ? lightAppTheme : appTheme,
      builder: (context, child) => L(lang: _lang, child: child!),
      home: _ready ? _body(_page) : const SizedBox.shrink(),
    );
  }

  Widget _body(String page) {
    if (page.isEmpty ||
        page == 'home' ||
        page == 'narrow' ||
        page == 'light' ||
        page == 'settings-light') {
      return AppShell(
        lightMode: _lightMode,
        onToggleTheme: () => setState(() => _lightMode = !_lightMode),
        onLang: (lang) => setState(() => _lang = lang),
        book: _book,
      );
    }

    // The entry page brings its own scaffold and buttons, like the shell.
    if (page == 'start') {
      return StartScreen(
        lightMode: _lightMode,
        onToggleTheme: () => setState(() => _lightMode = !_lightMode),
        onLang: (lang) => setState(() => _lang = lang),
        onBeginner: () {},
        onReady: () {},
      );
    }

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: _screen(page),
        ),
      ),
    );
  }

  /// Every other fragment is a single screen, boxed to the width the shell
  /// gives its content so a capture matches what the app draws.
  Widget _screen(String page) {
    final tuning = tunings.first;
    void noop() {}

    Widget lesson(int? index) => LearnScreen(
      tuning: tuning,
      openLesson: index,
      onOpenTuner: noop,
      onOpenChords: noop,
      onOpenNeck: noop,
      onOpenQuiz: noop,
      onOpenEarTraining: noop,
      onOpenMetronome: noop,
    );

    Widget neck({
      bool highlight = false,
      bool extended = false,
      bool zoom = false,
    }) => NeckScreen(
      tuning: tuning,
      scale: commonScales.first,
      scaleRoot: tuning.openMidis.first + 12,
      highlightScale: highlight,
      extended: extended,
      zoomed: zoom,
      onSelectScale: (_) {},
      onSelectRoot: (_) {},
      onToggleHighlight: (_) {},
    );

    return switch (page) {
      'learn' => lesson(null),
      'learn-chord' => lesson(1),
      'learn-scale' => lesson(2),
      'learn-rhythm' => lesson(4),
      'learn-tabs' => lesson(6),
      'learn-metronome' => lesson(7),
      'chords' => ChordsScreen(
        tuning: tuning,
        selected: commonChords.last,
        onSelect: (_) {},
        onOpenTuner: noop,
        scale: commonScales.first,
        scaleRoot: tuning.openMidis.first + 12,
        onSelectScale: (_) {},
        onSelectRoot: (_) {},
        onOpenNeckWithScale: noop,
      ),
      'ear' => EarTrainingScreen(book: _book, onOpenAccount: noop),
      'theory' => TheoryScreen(onContinue: () {}),
      'quiz' => QuizScreen(book: _book, onOpenAccount: noop),
      'roadmap' => lesson(roadmapLessonIndex),
      'metronome' => const MetronomeScreen(),
      'drum' ||
      'drum-slots' => DrumMachineScreen(book: _book, onOpenAccount: noop),
      'stats' => StatsScreen(book: _book),
      'settings' => SettingsSheet(
        onLang: (lang) => setState(() => _lang = lang),
        onToggleTheme: () => setState(() => _lightMode = !_lightMode),
      ),
      'neck-scale' => neck(highlight: true),
      'neck24' => neck(extended: true),
      'neck-zoom' => neck(zoom: true),
      _ => neck(),
    };
  }
}
