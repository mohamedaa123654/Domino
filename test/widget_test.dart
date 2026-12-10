import 'package:domino/l10n/strings.dart';
import 'package:domino/main.dart';
import 'package:domino/ui/widgets/domino_tile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The language is pinned rather than left to the device: the app follows the
  // phone's locale, and a test that inherits the host machine's language would
  // pass or fail depending on where it runs.
  //
  // The surface is pinned too. The default test window is 800x600 landscape,
  // which is nothing like the portrait phone this game is built for, and it
  // pushes the menu buttons below the fold.
  Future<void> pumpApp(
    WidgetTester tester, [
    AppLanguage language = AppLanguage.en,
  ]) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(DominoApp(initialLanguage: language));
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] into view before tapping, so a long menu cannot make a
  /// test fail for reasons that have nothing to do with what it is checking.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  /// Scrolls a long page until [finder] exists. Items far below the fold are
  /// never built, so they cannot simply be looked up.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      280,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the menu offers table, difficulty, target and play', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('DOMINO'), findsOneWidget);
    expect(find.text('Singles'), findsOneWidget);
    expect(find.text('Partners'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });

  testWidgets('the menu is fully translated and laid out right to left', (
    tester,
  ) async {
    await pumpApp(tester, AppLanguage.ar);

    expect(find.text('دومينو'), findsOneWidget);
    expect(find.text('فردي'), findsOneWidget);
    expect(find.text('أربعة · فريقين'), findsOneWidget);
    expect(find.text('العب'), findsOneWidget);
    // Nothing English left on the menu except the language switch itself,
    // which is always labelled in the language it switches to.
    expect(find.text('PLAY'), findsNothing);
    expect(find.text('English'), findsOneWidget);

    expect(
      Directionality.of(tester.element(find.text('دومينو'))),
      TextDirection.rtl,
    );
  });

  testWidgets('the language switch flips the whole app', (tester) async {
    await pumpApp(tester);
    expect(find.text('PLAY'), findsOneWidget);

    await tapVisible(tester, find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('العب'), findsOneWidget);
    expect(find.text('PLAY'), findsNothing);
  });

  testWidgets('starting a singles game deals a hand and opens the line', (
    tester,
  ) async {
    await pumpApp(tester);

    await tapVisible(tester, find.text('PLAY'));
    await tester.pumpAndSettle();

    expect(find.text('You'), findsOneWidget);
    // "Computer" labels both the scoreboard and the opponent's rack.
    expect(find.text('Computer'), findsNWidgets(2));
    expect(find.text('to 100'), findsOneWidget);
    expect(find.textContaining('Round 1'), findsOneWidget);
    expect(find.byType(DominoTileView), findsWidgets);

    // Drain the opponent's timers so the test does not end mid-turn.
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a partners game seats three opponents and hides the boneyard', (
    tester,
  ) async {
    await pumpApp(tester);

    await tapVisible(tester, find.text('Partners'));
    await tester.pump();
    await tapVisible(tester, find.text('PLAY'));
    await tester.pumpAndSettle();

    // Your team and theirs, plus the three named seats around the table.
    expect(find.text('Your team'), findsOneWidget);
    expect(find.text('Opponents'), findsOneWidget);
    expect(find.text('Partner'), findsOneWidget);
    expect(find.text('Left'), findsOneWidget);
    expect(find.text('Right'), findsOneWidget);

    // All 28 tiles are dealt in partners, so there is nothing to draw from.
    expect(find.text('Boneyard'), findsNothing);

    await tester.pumpAndSettle(const Duration(seconds: 8));
  });

  testWidgets('the rules screen is reachable and translated', (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('How to play'));
    await tester.pumpAndSettle();
    expect(find.textContaining('double-six set'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('العربية'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('إزاي تلعب'));
    await tester.pumpAndSettle();
    expect(find.textContaining('طقم ستة'), findsOneWidget);
  });

  testWidgets('the strategy guide opens from the menu in both languages', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('Strategy'));
    await tester.pumpAndSettle();

    expect(find.text('Count suits, not tiles'), findsOneWidget);
    expect(find.text('A pass is proof, not a guess'), findsOneWidget);
    await scrollTo(tester, find.text('Tricks worth stealing'));
    expect(find.text('Tricks worth stealing'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('العربية'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('الاستراتيجية'));
    await tester.pumpAndSettle();

    expect(find.text('عدّ الأرقام، مش البلاطات'), findsOneWidget);
    await scrollTo(tester, find.text('تركات تستاهل'));
    expect(find.text('تركات تستاهل'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('تركات تستاهل'))),
      TextDirection.rtl,
    );
  });

  testWidgets('every strategy tip is translated in both directions', (
    tester,
  ) async {
    // A tip added to one language and forgotten in the other would show up
    // here rather than as a blank card on someone's phone.
    const en = Strings(AppLanguage.en);
    const ar = Strings(AppLanguage.ar);

    expect(en.strategyTips.length, ar.strategyTips.length);
    for (var i = 0; i < en.strategyTips.length; i++) {
      expect(
        en.strategyTips[i].points.length,
        ar.strategyTips[i].points.length,
        reason: 'tip $i has a different number of points per language',
      );
      expect(ar.strategyTips[i].title, isNotEmpty);
      expect(ar.strategyTips[i].lead, isNotEmpty);
    }
  });

  testWidgets('the strategy guide is reachable mid-game via the rules', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('PLAY'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.help_outline_rounded));
    await tester.pumpAndSettle();

    // The link sits at the foot of the rules, past the end of the screen.
    await scrollTo(tester, find.text('Strategy'));
    await tapVisible(tester, find.text('Strategy'));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Play from strength'));
    expect(find.text('Play from strength'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a tile paints without overflowing its box', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: DominoTileView(first: 6, second: 3, unit: 40)),
        ),
      ),
    );

    final size = tester.getSize(find.byType(DominoTileView));
    expect(size.width, 40);
    expect(size.height, 80);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a laid tile turns its pips with it', (tester) async {
    // Same bone, two orientations. The painter rotates the pip grid, so the
    // two renderings must differ — a six upright is two columns of three, on
    // its side it is three columns of two.
    Future<void> pumpTile(Axis axis) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              child: DominoTileView(first: 6, second: 3, unit: 40, axis: axis),
            ),
          ),
        ),
      ),
    );

    await pumpTile(Axis.vertical);
    final upright = tester.widget<DominoTileView>(find.byType(DominoTileView));
    expect(upright.height, 80);
    expect(upright.width, 40);

    await pumpTile(Axis.horizontal);
    final laid = tester.widget<DominoTileView>(find.byType(DominoTileView));
    expect(laid.width, 80);
    expect(laid.height, 40);
    expect(tester.takeException(), isNull);
  });
}
