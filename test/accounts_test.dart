import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/accounts/account.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/drum/drum_patterns.dart';
import 'package:projet_ecole/drum/drum_slots.dart';
import 'package:projet_ecole/stats/quiz_log.dart';
import 'package:projet_ecole/store/memory_backend.dart';

/// A bar with the one hit the test is about.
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

  group('quiz log rounds', () {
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
  });

  group('quiz log kept short and read wide', () {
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
}
