import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/accounts/account.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_machine_screen.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';
import 'package:projet_ecole/drum/drum_slots.dart';
import 'package:projet_ecole/quiz/quiz_screen.dart';
import 'package:projet_ecole/stats/quiz_log.dart';
import 'package:projet_ecole/stats/stats_screen.dart';
import 'package:projet_ecole/store/memory_backend.dart';

import 'helpers.dart';

/// The shell, with the entry screen stepped past, and the site it reads.
Future<({AccountBook book, MemoryBackend backend})> startShell(
  WidgetTester tester,
) async {
  final backend = MemoryBackend();
  final book = AccountBook(backend);
  await pumpApp(tester, book: book);
  await skipToTools(tester);
  return (book: book, backend: backend);
}

/// One rail tap, which is how a player moves between sections. The app is not
/// pumped again: a second `pumpWidget` keeps the tree, and the entry screen is
/// already behind it.
Future<void> goTo(WidgetTester tester, String label) async {
  if (find.text(label).evaluate().isEmpty) await openRail(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// An account made through the page, which is how the app means it to happen.
Future<void> signUp(WidgetTester tester, String name, String password) async {
  await goTo(tester, 'STATISTICS');
  await tester.tap(find.byKey(const Key('toggle-join')));
  await tester.pumpAndSettle();
  await sendForm(tester, name, password, 'create-account');
}

/// The same form with the toggle left alone, which is what "Sign in" is.
Future<void> signIn(WidgetTester tester, String name, String password) =>
    sendForm(tester, name, password, 'sign-in');

Future<void> sendForm(
  WidgetTester tester,
  String name,
  String password,
  String button,
) async {
  await tester.enterText(find.byKey(const Key('account-name')), name);
  await tester.enterText(find.byKey(const Key('account-password')), password);
  await tester.tap(find.byKey(Key(button)));
  await tester.pumpAndSettle();
}

/// Cells the grid shows as a hit, across every lane of the bar being written.
int litCells(WidgetTester tester) {
  final machine = find.byType(DrumMachineScreen);
  final primary = Theme.of(tester.element(machine)).colorScheme.primary;
  var lit = 0;
  for (final lane in drumLanes) {
    for (var step = 0; step < drumSteps; step++) {
      final cell = find.descendant(
        of: machine,
        matching: find.byKey(Key('drum-${lane.name}-$step')),
      );
      if (cell.evaluate().isEmpty) continue;
      final box =
          tester
                  .widget<AnimatedContainer>(
                    find.descendant(
                      of: cell,
                      matching: find.byType(AnimatedContainer),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      if (box.color == primary) lit++;
    }
  }
  return lit;
}

DrumBar oneBar(ClickVoice lane, int step) => DrumBar({
  lane: {step},
});

void main() {
  group('accounts', () {
    test('an account is made on the site and read back from it', () async {
      final backend = MemoryBackend();
      final book = AccountBook(backend);
      expect(await book.create('Ana', 'acoustic'), AccountProblem.none);
      expect(book.current?.name, 'Ana');
      expect(book.current?.role, AccountRole.player);

      // Signing out does not destroy the account: it was never the browser's.
      await book.signOut();
      expect(book.isSignedIn, isFalse);

      final again = AccountBook(backend);
      expect(await again.signIn('Ana', 'acoustic'), AccountProblem.none);
      expect(again.current?.name, 'Ana');
    });

    test(
      'the admin role is what the row says, not what the browser says',
      () async {
        final backend = MemoryBackend();
        final book = AccountBook(backend);
        await book.create('Ana', 'acoustic');
        expect(book.isAdmin, isFalse);

        // The only way a role moves: the SQL, from the other side of the table.
        backend.promote('Ana', 'admin');
        await book.restore();
        expect(book.current?.role, AccountRole.admin);
        expect(book.isAdmin, isTrue);
      },
    );

    test('one name is one name, however it is typed', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      expect(await book.create('ANA', 'classical'), AccountProblem.nameTaken);
      expect(await book.signIn('aNa', 'acoustic'), AccountProblem.none);
    });

    test('a name and a password are both checked', () async {
      final book = AccountBook(MemoryBackend());
      expect(await book.create('   ', 'acoustic'), AccountProblem.nameBlank);
      expect(await book.create('Ana', '123'), AccountProblem.passwordShort);
      expect(await book.create('a' * 25, 'acoustic'), AccountProblem.nameLong);
      expect(
        await book.signIn('Nobody', 'acoustic'),
        AccountProblem.badCredentials,
      );
      expect(book.isSignedIn, isFalse);
    });

    test('a wrong password is refused without saying which half', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      expect(
        await book.signIn('Ana', 'classical'),
        AccountProblem.badCredentials,
      );
      expect(await book.signIn('Ana', 'acoustic'), AccountProblem.none);
    });

    test('a visitor has no log and no saved beats', () async {
      final book = AccountBook(MemoryBackend());
      expect(await QuizLog.of(book), isNull);
      expect(await DrumSlots.of(book), isNull);
    });
  });

  group('quiz log', () {
    test('a round is filed under the player who played it', () async {
      final backend = MemoryBackend();
      final book = AccountBook(backend);
      await book.create('Ana', 'acoustic');
      final ana = (await QuizLog.of(book))!;
      await ana.record(
        quiz: 'Written quiz',
        level: 1,
        score: 7,
        total: 10,
        missed: const ['What is a fifth?'],
      );
      await ana.record(
        quiz: 'Chords only',
        level: 0,
        score: 8,
        total: 10,
        missed: const ['What is a fifth?', 'Name this note'],
      );

      // A second player on the same site reads none of them.
      final bo = AccountBook(backend.elsewhere());
      await bo.create('Bo', 'acoustic');
      expect((await QuizLog.of(bo))!.rounds, isEmpty);

      // Ana's own numbers survive being read again.
      final read = (await QuizLog.of(book))!;
      expect(read.rounds, hasLength(2));
      expect(read.asked, 20);
      expect(read.right, 15);
      expect(read.accuracy, closeTo(0.75, 0.001));
      expect(read.mostMissed.first.value, 2);
    });

    test('a player cannot write rounds for anyone else', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      final log = (await QuizLog.of(book))!;
      expect(
        await log.backend.insert('rounds', {
          'user_id': 'someone-else',
          'quiz': 'Written quiz',
          'level': 0,
          'score': 10,
          'total': 10,
          'missed': const <String>[],
        }),
        isFalse,
      );
      expect((await QuizLog.of(book))!.rounds, isEmpty);
    });

    test('the page reads a habit out of the rounds', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      final log = (await QuizLog.of(book))!;
      await log.record(
        quiz: 'Written quiz',
        level: 1,
        score: 4,
        total: 5,
        missed: const ['What is a fifth?'],
      );
      await log.record(
        quiz: 'Chords only',
        level: 2,
        score: 1,
        total: 5,
        missed: const [
          'What is a fifth?',
          'What is a fifth?',
          'Name this note',
        ],
      );

      // One round each, so the favourite is the one going better.
      expect(log.favourite?.quiz, 'Written quiz');
      expect(log.mostMissed.first.key, 'What is a fifth?');
      expect(log.mostMissed.first.value, 3);
      expect(log.mostMissed.last.key, 'Name this note');
      expect([for (final one in log.byLevel) one.level], [1, 2]);
      expect(log.byLevel.first.accuracy, closeTo(0.8, 0.001));
    });

    test('a player keeps their last rounds, not all of them', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      final log = (await QuizLog.of(book))!;
      for (var i = 0; i < 70; i++) {
        await log.record(
          quiz: 'Written quiz',
          level: 0,
          score: i,
          total: 70,
          missed: const [],
        );
      }
      final read = (await QuizLog.of(book))!;
      expect(read.rounds, hasLength(60));
      expect(read.rounds.first.score, 10);
      expect(read.rounds.last.score, 69);
    });

    test('an admin reads the whole site, a player reads one account', () async {
      final backend = MemoryBackend();
      final ana = AccountBook(backend);
      await ana.create('Ana', 'acoustic');
      await (await QuizLog.of(ana))!.record(
        quiz: 'Written quiz',
        level: 0,
        score: 3,
        total: 5,
        missed: const [],
      );

      final bo = AccountBook(backend.elsewhere());
      await bo.create('Bo', 'acoustic');
      await (await QuizLog.of(bo))!.record(
        quiz: 'Chords only',
        level: 1,
        score: 5,
        total: 5,
        missed: const [],
      );

      // Bo is a player: asking for the class gets their own row and nothing
      // else, which is what the row policy buys.
      expect([for (final one in await QuizLog.everyone(bo)) one.owner], ['Bo']);

      backend.promote('Ana', 'admin');
      final teacher = AccountBook(backend.elsewhere());
      await teacher.signIn('Ana', 'acoustic');
      final everyone = await QuizLog.everyone(teacher);
      expect([for (final one in everyone) one.owner], ['Ana', 'Bo']);
      expect(everyone.first.asked, 5);
    });
  });

  group('drum slots', () {
    test('a saved beat comes back from the site', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      final rock = DrumBar.from(drumPresets.first);
      await (await DrumSlots.of(book))!.save('My beat', [
        DrumBar({
          ClickVoice.kick: {0, 4},
          ClickVoice.hatClosed: {1},
        }),
        rock,
      ]);

      final slot = (await DrumSlots.of(book))!.slots.single;
      expect(slot.name, 'My beat');
      expect(slot.bars, hasLength(2));
      expect(slot.bars[0].hits[ClickVoice.kick], {0, 4});
      expect(slot.bars[0].hits[ClickVoice.hatClosed], {1});
      expect(slot.bars[1].litCells, rock.litCells);

      // Editing a bar does not rewrite what was stored.
      slot.bars[0].toggle(ClickVoice.kick, 8);
      expect(
        (await DrumSlots.of(book))!.slots.single.bars[0].hits[ClickVoice.kick],
        {0, 4},
      );
    });

    test('a name saves over itself and eight sets is the most', () async {
      final book = AccountBook(MemoryBackend());
      await book.create('Ana', 'acoustic');
      final slots = (await DrumSlots.of(book))!;
      for (var i = 0; i < 10; i++) {
        await slots.save('beat $i', [oneBar(ClickVoice.snare, i)]);
      }
      expect(slots.slots, hasLength(DrumSlots.max));
      expect(slots.hasRoom, isFalse);

      // A name the player has never used is refused; writing over one they
      // know is what "Save" means next to a chip.
      expect(await slots.save('beat 9', [oneBar(ClickVoice.kick, 1)]), isFalse);
      expect(await slots.save('BEAT 0', [oneBar(ClickVoice.clap, 3)]), isTrue);
      expect(slots.slots, hasLength(DrumSlots.max));
      expect(slots.slots.first.name, 'BEAT 0');
      expect(slots.slots.first.bars.single.hits[ClickVoice.clap], {3});

      await slots.remove('BEAT 0');
      expect(slots.slots, hasLength(DrumSlots.max - 1));
      expect(slots.hasRoom, isTrue);
    });

    test('one player never reads another set', () async {
      final backend = MemoryBackend();
      final book = AccountBook(backend);
      await book.create('Ana', 'acoustic');
      await (await DrumSlots.of(book))!
          .save('mine', [oneBar(ClickVoice.kick, 0)]);

      final bo = AccountBook(backend.elsewhere());
      await bo.create('Bo', 'acoustic');
      expect((await DrumSlots.of(bo))!.slots, isEmpty);
    });
  });

  group('statistics page', () {
    testWidgets('a visitor keeps the whole site and is only told what is '
        'missing', (tester) async {
      await startShell(tester);
      await goTo(tester, 'STATISTICS');

      expect(find.text('What an account keeps'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      // Nothing is hidden from someone who ignores the recommendation.
      expect(find.text('Everyone who plays here'), findsNothing);
      expect(find.text('Do the levels get harder?'), findsNothing);
    });

    testWidgets('a new account is a player, so it sees only itself', (
      tester,
    ) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');

      expect(find.byType(StatsScreen), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Player'), findsOneWidget);
      // The page no longer explains to a player whose numbers they get to see.
      expect(find.text('Sees only their own scores.'), findsNothing);
      expect(find.text('Everyone who plays here'), findsNothing);
      expect(find.text('Do the levels get harder?'), findsNothing);
    });

    testWidgets('an account made admin sees the class cards', (tester) async {
      final rig = await startShell(tester);
      await signUp(tester, 'prof', 'acoustic');
      await tester.tap(find.byKey(const Key('sign-out')));
      await tester.pumpAndSettle();

      // The role arrives from the database, so signing back in is what shows
      // it: nobody typing can claim it.
      rig.backend.promote('prof', 'admin');
      await goTo(tester, 'STATISTICS');
      await signIn(tester, 'prof', 'acoustic');

      expect(find.text('Teacher'), findsOneWidget);
      expect(
        find.text('Sees how every account on the site is doing.'),
        findsOneWidget,
      );
      expect(find.text('Everyone who plays here'), findsOneWidget);
      expect(find.text('Do the levels get harder?'), findsOneWidget);
      expect(find.text('No rounds played yet.'), findsOneWidget);
    });

    testWidgets('a finished round lands on the page', (tester) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');

      await goTo(tester, 'QUIZ');
      await tester.tap(inScreen(QuizScreen, find.text('5')));
      await tester.pumpAndSettle();
      await tester.tap(inScreen(QuizScreen, find.text('Draw 5 questions')));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tapAnswer(tester, QuizScreen, correctly: i != 2);
        await tester.tap(
          inScreen(
            QuizScreen,
            find.text(i == 4 ? 'See my score' : 'Next question'),
          ),
        );
        await tester.pumpAndSettle();
      }
      // The visitor's nudge has nothing to say to a signed-in player.
      expect(inScreen(QuizScreen, find.text('Make an account')), findsNothing);

      await goTo(tester, 'STATISTICS');
      // ana stayed a player, so the only 80% on the page is her own round.
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('1 round'), findsOneWidget);
      expect(find.text('Missed most often'), findsOneWidget);
      expect(find.textContaining('Written quiz - 1 time at'), findsOneWidget);
      expect(find.text('4 / 5'), findsNothing);
    });
  });

  group('saved beats on the machine', () {
    testWidgets('a beat is only kept once there is an account to keep it '
        'for', (tester) async {
      await startShell(tester);
      await goTo(tester, 'DRUM MACHINE');
      await scrollIn(tester, DrumMachineScreen, find.text('Saved beats'));

      expect(find.text('Saved beats'), findsOneWidget);
      expect(find.byKey(const Key('slot-name')), findsNothing);
      expect(find.byKey(const Key('open-account')), findsOneWidget);
    });

    testWidgets('saving names the set and tapping it fills the grid again', (
      tester,
    ) async {
      await startShell(tester);
      await signUp(tester, 'ana', 'acoustic');
      await goTo(tester, 'DRUM MACHINE');
      await scrollIn(tester, DrumMachineScreen, find.text('Saved beats'));

      expect(litCells(tester), greaterThan(0));
      await tester.enterText(find.byKey(const Key('slot-name')), 'First try');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-slot')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('slot-First try')), findsOneWidget);

      await scrollIn(tester, DrumMachineScreen, find.text('Clear'));
      await tester.tap(inScreen(DrumMachineScreen, find.text('Clear')));
      await tester.pumpAndSettle();
      expect(litCells(tester), 0);

      await scrollIn(tester, DrumMachineScreen, find.text('First try - 1 bar'));
      await tester.tap(find.byKey(const Key('slot-First try')));
      await tester.pumpAndSettle();
      expect(litCells(tester), greaterThan(0));
    });
  });
}
