import 'dart:math';

import 'package:domino/game/ai_player.dart';
import 'package:domino/game/game_controller.dart';
import 'package:domino/game/game_engine.dart';
import 'package:domino/models/domino_tile.dart';
import 'package:domino/l10n/strings.dart';
import 'package:domino/ui/theme.dart';
import 'package:domino/ui/widgets/board_view.dart';
import 'package:domino/ui/widgets/domino_tile_view.dart';
import 'package:domino/ui/widgets/hand_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/position.dart';

/// Mounts the board and the rack together, which is the pair the end-choice
/// interaction runs across.
Widget harness(GameController controller) {
  // The board and rack read their labels from the language scope, so the
  // harness has to provide one exactly as the app does.
  return LanguageScope(
    language: AppLanguage.en,
    setLanguage: (_) {},
    child: MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            children: [
              SizedBox(height: 160, child: BoardView(controller: controller)),
              SizedBox(height: 140, child: PlayerHand(controller: controller)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Finds the hand tile showing [tile], which is drawn low half on top.
Finder handTile(DominoTile tile) => find.byWidgetPredicate(
  (w) =>
      w is DominoTileView &&
      w.first == tile.low &&
      w.second == tile.high &&
      w.axis == Axis.vertical &&
      !w.faceDown,
);

void main() {
  late GameController controller;

  setUp(() {
    controller = GameController(
      difficulty: AiDifficulty.easy,
      random: Random(4),
    );
    // Deal through the engine rather than GameController.newMatch(): the
    // controller would start the opponent's turn straight away and sit busy,
    // ignoring the taps these tests are here to make. Each test then installs
    // the position it actually wants.
    controller.engine.startMatch();
  });

  tearDown(() => controller.dispose());

  testWidgets('a one-way tile plays on the only end that fits', (tester) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 5), const DominoTile(0, 6)],
      ai: [const DominoTile(1, 1), const DominoTile(4, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    await tester.tap(handTile(const DominoTile(2, 5)));
    await tester.pump();

    // Went straight down without asking, since only the 2 end matches.
    expect(controller.pendingTile, isNull);
    expect(controller.engine.leftEnd, 5);
    expect(controller.engine.chain, hasLength(2));

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('a two-way tile asks which end, then plays there', (
    tester,
  ) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 3), const DominoTile(0, 6)],
      ai: [const DominoTile(1, 1), const DominoTile(4, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    await tester.tap(handTile(const DominoTile(2, 3)));
    await tester.pump();

    // Nothing played yet; both ends are offered as targets.
    expect(controller.pendingTile, const DominoTile(2, 3));
    expect(controller.engine.chain, hasLength(1));
    expect(find.byType(DottedSlot), findsNWidgets(2));

    // Take the right end, which shows a 3.
    await tester.tap(find.byType(DottedSlot).last);
    await tester.pump();

    expect(controller.pendingTile, isNull);
    expect(controller.engine.chain, hasLength(2));
    expect(controller.engine.rightEnd, 2);

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('the end choice can be cancelled', (tester) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 3), const DominoTile(0, 6)],
      ai: [const DominoTile(1, 1), const DominoTile(4, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    await tester.tap(handTile(const DominoTile(2, 3)));
    await tester.pump();
    expect(controller.pendingTile, isNotNull);

    // Tapping the same tile again puts it back down.
    await tester.tap(handTile(const DominoTile(2, 3)));
    await tester.pump();

    expect(controller.pendingTile, isNull);
    expect(controller.engine.chain, hasLength(1));
  });

  testWidgets('an unplayable tile is ignored', (tester) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(0, 1), const DominoTile(2, 5)],
      ai: [const DominoTile(1, 1), const DominoTile(4, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    await tester.tap(handTile(const DominoTile(0, 1)), warnIfMissed: false);
    await tester.pump();

    expect(controller.engine.chain, hasLength(1));
    expect(controller.pendingTile, isNull);

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('drawing is blocked until the player is actually stuck', (
    tester,
  ) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 5)],
      ai: [const DominoTile(1, 1)],
      boneyard: [const DominoTile(6, 6)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    expect(controller.canDraw, isFalse);
    controller.drawTile();
    expect(controller.engine.boneyard, hasLength(1));
  });

  testWidgets('a stuck player draws, then passes when the boneyard is dry', (
    tester,
  ) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(0, 1)],
      ai: [const DominoTile(6, 6), const DominoTile(5, 5)],
      boneyard: [const DominoTile(0, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    expect(controller.canDraw, isTrue);
    expect(controller.canPass, isFalse);

    controller.drawTile();
    await tester.pump();

    // Still nothing that matches a 2 or a 3, and the boneyard is now empty.
    expect(controller.canDraw, isFalse);
    expect(controller.canPass, isTrue);

    controller.passTurn();
    await tester.pump();
    expect(controller.engine.currentPlayer, kComputer);

    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('going out ends the round and banks the points', (tester) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 5)],
      ai: [const DominoTile(6, 6), const DominoTile(1, 4)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    controller.engine.scores[kHuman] = 0;
    await tester.pumpWidget(harness(controller));

    await tester.tap(handTile(const DominoTile(2, 5)));
    await tester.pump();

    expect(controller.engine.phase, GamePhase.roundOver);
    expect(controller.engine.lastResult!.winnerTeam, kHuman);
    expect(controller.engine.scores[kHuman], 17);
  });

  testWidgets('input is refused while the computer is moving', (tester) async {
    setPosition(
      controller.engine,
      human: [const DominoTile(2, 5), const DominoTile(0, 6)],
      ai: [const DominoTile(3, 4), const DominoTile(1, 1)],
      chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
    );
    await tester.pumpWidget(harness(controller));

    // Hand over the turn.
    await tester.tap(handTile(const DominoTile(2, 5)));
    await tester.pump();
    expect(controller.isBusy, isTrue);
    expect(controller.isHumanTurn, isFalse);

    // A tap landing mid-think must not sneak a tile out.
    final before = controller.engine.chain.length;
    controller.tapTile(const DominoTile(0, 6));
    expect(controller.engine.chain, hasLength(before));

    await tester.pumpAndSettle(const Duration(seconds: 6));
  });
}
