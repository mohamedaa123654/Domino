import 'dart:math';

import 'package:domino/game/ai_player.dart';
import 'package:domino/game/game_controller.dart';
import 'package:domino/l10n/strings.dart';
import 'package:domino/models/domino_tile.dart';
import 'package:domino/ui/theme.dart';
import 'package:domino/ui/widgets/board_view.dart';
import 'package:domino/ui/widgets/domino_tile_view.dart';
import 'package:domino/ui/widgets/hand_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/position.dart';

/// A phone-sized board area.
const Size _boardBox = Size(360, 300);
const Size _handBox = Size(360, 132);

Widget wrap(Widget child, Size size) => LanguageScope(
  language: AppLanguage.en,
  setLanguage: (_) {},
  child: MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    ),
  ),
);

/// Builds a legal chain of [length] tiles by walking values along.
List<PlacedTile> buildChain(int length) {
  final chain = <PlacedTile>[];
  var left = 0;
  for (var i = 0; i < length; i++) {
    final right = (left + 1) % 7;
    chain.add(PlacedTile(DominoTile(left, right), left, right));
    left = right;
  }
  return chain;
}

/// Face-up tiles currently painted.
Finder get faceUpTiles =>
    find.byWidgetPredicate((w) => w is DominoTileView && !w.faceDown);

void main() {
  late GameController controller;

  setUp(() {
    controller = GameController(
      difficulty: AiDifficulty.easy,
      random: Random(4),
    );
    controller.engine.startMatch();
  });

  tearDown(() => controller.dispose());

  group('the line always fits', () {
    for (final length in [1, 4, 8, 14, 20, 27]) {
      testWidgets('$length tiles are all on screen at once', (tester) async {
        setPosition(
          controller.engine,
          human: [const DominoTile(0, 0)],
          ai: [const DominoTile(1, 1)],
          chain: buildChain(length),
        );

        await tester.pumpWidget(
          wrap(BoardView(controller: controller), _boardBox),
        );

        // Nothing is dropped and nothing scrolls out of reach: every played
        // tile is in the tree.
        expect(faceUpTiles, findsNWidgets(length));
        expect(tester.takeException(), isNull);

        // Nothing spills outside the board area either.
        final board = tester.getRect(find.byType(BoardView));
        for (final element in faceUpTiles.evaluate()) {
          final rect = tester.getRect(
            find.byElementPredicate((e) => e == element),
          );
          expect(
            board.contains(rect.topLeft),
            isTrue,
            reason: 'a tile started outside the board at length $length',
          );
          expect(
            board.contains(rect.bottomRight - const Offset(0.01, 0.01)),
            isTrue,
            reason: 'a tile ran past the board at length $length',
          );
        }
      });
    }

    testWidgets('tiles get smaller as the line gets longer', (tester) async {
      double unitFor(int length) {
        return tester
            .widgetList<DominoTileView>(faceUpTiles)
            .map((w) => w.unit)
            .reduce(min);
      }

      setPosition(
        controller.engine,
        human: [const DominoTile(0, 0)],
        ai: [const DominoTile(1, 1)],
        chain: buildChain(3),
      );
      await tester.pumpWidget(
        wrap(BoardView(controller: controller), _boardBox),
      );
      final short = unitFor(3);

      setPosition(
        controller.engine,
        human: [const DominoTile(0, 0)],
        ai: [const DominoTile(1, 1)],
        chain: buildChain(24),
      );
      await tester.pumpWidget(
        wrap(BoardView(controller: controller), _boardBox),
      );
      final long = unitFor(24);

      expect(long, lessThan(short));
    });

    for (final length in [9, 14, 20, 27]) {
      testWidgets('the bend connects each row to the next at $length tiles', (
        tester,
      ) async {
        setPosition(
          controller.engine,
          human: [const DominoTile(0, 0)],
          ai: [const DominoTile(1, 1)],
          chain: buildChain(length),
        );
        await tester.pumpWidget(
          wrap(BoardView(controller: controller), _boardBox),
        );

        // Every tile in a row shares the row's vertical centre, whatever its
        // own height, so that groups them into rows.
        final byRow = <double, List<Rect>>{};
        for (var i = 0; i < length; i++) {
          final r = tester.getRect(faceUpTiles.at(i));
          final key = (r.center.dy * 10).roundToDouble() / 10;
          byRow.putIfAbsent(key, () => []).add(r);
        }

        final rows = byRow.keys.toList()..sort();
        expect(
          rows.length,
          greaterThan(1),
          reason: 'expected the line to turn at $length tiles',
        );

        for (var r = 0; r + 1 < rows.length; r++) {
          final upper = byRow[rows[r]]!;
          final lower = byRow[rows[r + 1]]!;

          // A row running left to right turns down at its right edge, so the
          // row below has to end at that same edge; a row running the other
          // way turns at its left edge.
          final turnsRight = r.isEven;
          final upperEdge = turnsRight
              ? upper.map((e) => e.right).reduce(max)
              : upper.map((e) => e.left).reduce(min);
          final lowerEdge = turnsRight
              ? lower.map((e) => e.right).reduce(max)
              : lower.map((e) => e.left).reduce(min);

          expect(
            (upperEdge - lowerEdge).abs(),
            lessThan(1.0),
            reason:
                'rows $r and ${r + 1} do not meet at the bend '
                '($upperEdge vs $lowerEdge) at $length tiles',
          );
        }
      });
    }

    testWidgets('the line snakes instead of running off the side', (
      tester,
    ) async {
      setPosition(
        controller.engine,
        human: [const DominoTile(0, 0)],
        ai: [const DominoTile(1, 1)],
        chain: buildChain(16),
      );
      await tester.pumpWidget(
        wrap(BoardView(controller: controller), _boardBox),
      );

      // More than one distinct row of tiles means the line turned back on
      // itself rather than continuing off the edge.
      final tops = tester
          .widgetList<DominoTileView>(faceUpTiles)
          .toList()
          .asMap()
          .keys
          .map((i) => tester.getRect(faceUpTiles.at(i)).top.roundToDouble())
          .toSet();
      expect(tops.length, greaterThan(1));
    });
  });

  group('the rack always fits', () {
    for (final size in [7, 10, 14]) {
      testWidgets('a hand of $size fits the width without scrolling', (
        tester,
      ) async {
        final hand = DominoTile.fullSet().take(size).toList();
        setPosition(
          controller.engine,
          human: hand,
          ai: [const DominoTile(1, 1)],
          chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
        );

        await tester.pumpWidget(
          wrap(PlayerHand(controller: controller), _handBox),
        );

        expect(faceUpTiles, findsNWidgets(size));
        expect(tester.takeException(), isNull);
        // A scrollable would mean tiles off the edge; there should be none.
        expect(find.byType(Scrollable), findsNothing);

        final rack = tester.getRect(find.byType(PlayerHand));
        for (var i = 0; i < size; i++) {
          final rect = tester.getRect(faceUpTiles.at(i));
          expect(rect.left, greaterThanOrEqualTo(rack.left - 0.01));
          expect(rect.right, lessThanOrEqualTo(rack.right + 0.01));
        }
      });
    }
  });
}
