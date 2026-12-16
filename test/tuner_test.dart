import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/tuner/tuner_readout.dart';
import 'package:projet_ecole/tuner/tuner_screen.dart';

import 'helpers.dart';

/// The readout on its own, so a fake pitch can be drawn without a microphone.
Future<void> pumpArrows(WidgetTester tester, TunerReadout readout) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: TunerArrows(readout: readout)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('tuner the open strings', () {
    testWidgets('the six open strings are printed above the readout', (
      tester,
    ) async {
      await pumpApp(tester);
      await skipToTools(tester);

      for (final letter in ['E', 'A', 'D', 'G', 'B']) {
        expect(
          inScreen(TunerScreen, find.text(letter)),
          findsWidgets,
          reason: '$letter should head one string',
        );
      }
      expect(inScreen(TunerScreen, find.text('(E standard)')), findsOneWidget);
      expect(
        inScreen(
          TunerScreen,
          find.text(
            'Enable your microphone, pluck a string and get to tuning!',
          ),
        ),
        findsOneWidget,
      );
      expect(
        inScreen(
          TunerScreen,
          find.text(
            'Confused? Click here to get a quick guide to get you started',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('tuner the tuning menu', () {
    testWidgets('the tuning menu changes the target notes', (tester) async {
      await pumpApp(tester);
      await skipToTools(tester);

      await tester.tap(find.text('Standard (E A D G B E)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drop D').last);
      await tester.pumpAndSettle();

      expect(inScreen(TunerScreen, find.text('(Drop D)')), findsOneWidget);

      await tester.tap(find.text('Drop D'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Half step down').last);
      await tester.pumpAndSettle();

      expect(inScreen(TunerScreen, find.text('(Eb standard)')), findsOneWidget);
      expect(
        inScreen(TunerScreen, find.text('Standard (E A D G B E)')),
        findsNothing,
      );
    });

    testWidgets('the quick guide link opens the theory section', (
      tester,
    ) async {
      await pumpApp(tester);
      await skipToTools(tester);

      await tester.tap(
        inScreen(
          TunerScreen,
          find.text(
            'Confused? Click here to get a quick guide to get you started',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Why that one?'), findsOneWidget);
    });
  });

  group('tuner the needle', () {
    testWidgets('a flat note fills the left side and points up to the pitch', (
      tester,
    ) async {
      await pumpArrows(tester, TunerReadout.closestTo(69 - 0.4, [69]));

      expect(find.text('A'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_left), findsNothing);
      expect(
        tester.getCenter(find.byIcon(Icons.keyboard_arrow_right)).dx,
        lessThan(tester.getCenter(find.text('A')).dx),
        reason: 'flat sits on the b side of the note',
      );
      expect(
        tester.widget<Text>(find.text('b')).style?.color,
        const Color(0xFFFF5C5C),
        reason: 'the flat marker is the lit one',
      );
    });

    testWidgets('a sharp note fills the right side and points down', (
      tester,
    ) async {
      await pumpArrows(tester, TunerReadout.closestTo(69 + 0.4, [69]));

      expect(find.text('A'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_right), findsNothing);
      expect(
        tester.getCenter(find.byIcon(Icons.keyboard_arrow_left)).dx,
        greaterThan(tester.getCenter(find.text('A')).dx),
        reason: 'sharp sits on the # side of the note',
      );
      expect(
        tester.widget<Text>(find.text('#')).style?.color,
        const Color(0xFFFF5C5C),
      );
    });

    test('the arrow count grows with the distance and stops at four', () {
      expect(TunerReadout.closestTo(69 - 0.01, [69]).arrows, 0);
      expect(TunerReadout.closestTo(69 - 0.3, [69]).arrows, 1);
      expect(TunerReadout.closestTo(69 + 2.5, [69]).arrows, 3);
      expect(TunerReadout.closestTo(69 + 9, [69]).arrows, 4);
    });
  });
}
