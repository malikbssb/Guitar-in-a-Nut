import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/accounts/account.dart';
import 'package:projet_ecole/main.dart';
import 'package:projet_ecole/store/memory_backend.dart';
import 'package:projet_ecole/widgets/option_button.dart';

/// Every section stays mounted inside the shell's IndexedStack, so text from a
/// hidden section is still in the tree. Scope finders to the screen.
Finder inScreen(Type screen, Finder matching) =>
    find.descendant(of: find.byType(screen), matching: matching);

/// An account to pump the app with, on a database that exists only for this
/// test. Without one a widget test would sign up on the real site.
AccountBook testBook() => AccountBook(MemoryBackend());

/// A tall surface: each section is a ListView and never builds what falls below
/// the viewport, and the buttons we tap sit at the bottom.
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(900, 1800),
  AccountBook? book,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(GuitarInANutApp(book: book ?? testBook()));
  await tester.pumpAndSettle();
}

Future<void> skipToTools(WidgetTester tester) async {
  await tester.tap(find.text('No, take me to the tools'));
  await tester.pumpAndSettle();
}

/// The rail starts as a hamburger strip; open it to reach the labels.
Future<void> openRail(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

/// Straight from the entry screen to one section of the shell.
Future<void> openSection(WidgetTester tester, String label) async {
  await pumpApp(tester);
  await skipToTools(tester);
  await openRail(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Sections build lazily inside their ListView, so anything below the fold has
/// to be scrolled into view before it can be tapped.
Future<void> scrollIn(WidgetTester tester, Type screen, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    360,
    scrollable: find
        .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

/// Both quizzes draw random rounds, so the tests read the buttons themselves
/// to find the right or the wrong answer instead of a fixed question list.
Future<void> tapAnswer(
  WidgetTester tester,
  Type screen, {
  bool correctly = true,
}) async {
  final buttons = tester
      .widgetList<OptionButton>(inScreen(screen, find.byType(OptionButton)))
      .toList();
  expect(buttons, hasLength(4));

  final wanted = buttons.firstWhere((button) => button.isAnswer == correctly);
  await tester.tap(
    inScreen(screen, find.widgetWithText(OptionButton, wanted.text)),
  );
  await tester.pumpAndSettle();
}
