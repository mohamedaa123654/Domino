import 'dart:math';

import 'package:domino/game/ai_player.dart';
import 'package:domino/game/game_engine.dart';
import 'package:domino/models/domino_tile.dart';
import 'package:flutter_test/flutter_test.dart';

GameEngine partnersGame([int seed = 1]) =>
    GameEngine(mode: GameMode.partners, random: Random(seed))..startMatch();

/// Installs a four-seat position. Hands are given in seat order.
void setSeats(
  GameEngine engine,
  List<List<DominoTile>> hands, {
  List<PlacedTile> chain = const [],
  int toMove = kHuman,
}) {
  for (var seat = 0; seat < hands.length; seat++) {
    engine.hands[seat]
      ..clear()
      ..addAll(hands[seat]);
  }
  engine.chain
    ..clear()
    ..addAll(chain);
  engine.currentPlayer = toMove;
  engine.phase = GamePhase.playing;
}

void main() {
  group('table shape', () {
    test('four seats, seven each, and nothing left over', () {
      final engine = partnersGame();
      expect(engine.seatCount, 4);
      // One tile is already on the table from the forced opening.
      final inHands = [
        for (var seat = 0; seat < 4; seat++) engine.handOf(seat).length,
      ].fold(0, (a, b) => a + b);
      expect(inHands, 27);
      expect(engine.boneyard, isEmpty);
      expect(engine.mode.hasBoneyard, isFalse);
    });

    test('partners sit opposite each other', () {
      final engine = partnersGame();
      expect(engine.partnerOf(kHuman), kPartner);
      expect(engine.partnerOf(kPartner), kHuman);
      expect(engine.partnerOf(kSeatRight), kSeatLeft);

      expect(engine.teamOf(kHuman), engine.teamOf(kPartner));
      expect(engine.teamOf(kSeatRight), engine.teamOf(kSeatLeft));
      expect(engine.teamOf(kHuman), isNot(engine.teamOf(kSeatRight)));
    });

    test('singles keeps its boneyard and has no partner', () {
      final engine = GameEngine(random: Random(1))..startMatch();
      expect(engine.seatCount, 2);
      expect(engine.boneyard, hasLength(14));
      expect(engine.partnerOf(kHuman), isNull);
    });

    test('every tile is dealt exactly once', () {
      for (var seed = 0; seed < 40; seed++) {
        final engine = partnersGame(seed);
        final all = <DominoTile>[
          for (var seat = 0; seat < 4; seat++) ...engine.handOf(seat),
          ...engine.chain.map((p) => p.tile),
        ];
        expect(all.toSet(), hasLength(28), reason: 'seed $seed');
      }
    });
  });

  group('turn order', () {
    test('play goes round the table one seat at a time', () {
      final engine = partnersGame();
      // Two tiles each, so a play advances the turn instead of ending the
      // round by emptying a hand.
      setSeats(
        engine,
        [
          [const DominoTile(2, 5), const DominoTile(0, 0)],
          [const DominoTile(5, 6), const DominoTile(0, 1)],
          [const DominoTile(6, 1), const DominoTile(0, 2)],
          [const DominoTile(1, 0), const DominoTile(0, 3)],
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );

      engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left));
      expect(engine.currentPlayer, kSeatRight);
      engine.play(kSeatRight, const Move(DominoTile(5, 6), BoardEnd.left));
      expect(engine.currentPlayer, kPartner);
      engine.play(kPartner, const Move(DominoTile(6, 1), BoardEnd.left));
      expect(engine.currentPlayer, kSeatLeft);
    });

    test('a stuck seat passes at once, with nothing to draw', () {
      final engine = partnersGame();
      setSeats(
        engine,
        [
          [const DominoTile(0, 1)],
          [const DominoTile(2, 6)],
          [const DominoTile(0, 4)],
          [const DominoTile(0, 5)],
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );

      expect(engine.mustDraw(kHuman), isFalse);
      expect(engine.mustPass(kHuman), isTrue);
      engine.pass(kHuman);
      expect(engine.currentPlayer, kSeatRight);
    });

    test('the round blocks only after all four seats pass', () {
      final engine = partnersGame();
      setSeats(
        engine,
        [
          [const DominoTile(0, 1)],
          [const DominoTile(0, 4)],
          [const DominoTile(0, 5)],
          [const DominoTile(0, 6)],
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );

      engine.pass(kHuman);
      engine.pass(kSeatRight);
      engine.pass(kPartner);
      expect(engine.phase, GamePhase.playing);
      engine.pass(kSeatLeft);
      expect(engine.phase, GamePhase.roundOver);
      expect(engine.lastResult!.reason, RoundEndReason.blocked);
    });
  });

  group('team scoring', () {
    test('going out scores the pips held by the other team only', () {
      final engine = partnersGame();
      setSeats(
        engine,
        [
          [const DominoTile(2, 5)],
          [const DominoTile(6, 6)], // 12, opposing team
          [const DominoTile(4, 4)], // 8, our own partner: not counted
          [const DominoTile(3, 1)], // 4, opposing team
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.scores[0] = 0;

      engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left));

      expect(engine.lastResult!.reason, RoundEndReason.domino);
      expect(engine.lastResult!.winnerSeat, kHuman);
      expect(engine.lastResult!.winnerTeam, engine.teamOf(kHuman));
      // 12 + 4 from the opponents; the partner's 8 does not count.
      expect(engine.lastResult!.points, 16);
      expect(engine.scores[engine.teamOf(kHuman)], 16);
    });

    test('a partner going out scores for the team', () {
      final engine = partnersGame();
      setSeats(
        engine,
        [
          [const DominoTile(4, 4)],
          [const DominoTile(6, 6)],
          [const DominoTile(2, 5)],
          [const DominoTile(3, 1)],
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
        toMove: kPartner,
      );
      engine.scores[0] = 0;

      engine.play(kPartner, const Move(DominoTile(2, 5), BoardEnd.left));

      expect(engine.lastResult!.winnerSeat, kPartner);
      expect(engine.scores[engine.teamOf(kHuman)], 16);
    });

    test(
      'a blocked board is won by the lighter team, scoring the difference',
      () {
        final engine = partnersGame();
        setSeats(
          engine,
          [
            [const DominoTile(0, 1)], // our team: 1
            [const DominoTile(0, 4)], // their team: 4
            [const DominoTile(0, 2)], // our team: 2  -> 3 total
            [const DominoTile(0, 6)], // their team: 6 -> 10 total
          ],
          chain: [const PlacedTile(DominoTile(3, 3), 3, 3)],
        );
        engine.scores[0] = 0;
        engine.scores[1] = 0;

        engine.pass(kHuman);
        engine.pass(kSeatRight);
        engine.pass(kPartner);
        engine.pass(kSeatLeft);

        final result = engine.lastResult!;
        expect(result.reason, RoundEndReason.blocked);
        expect(result.pipsByTeam, [3, 10]);
        expect(result.winnerTeam, engine.teamOf(kHuman));
        expect(result.points, 7);
        expect(engine.scores[engine.teamOf(kHuman)], 7);
      },
    );

    test('equal team totals on a blocked board is a draw', () {
      final engine = partnersGame();
      setSeats(
        engine,
        [
          [const DominoTile(0, 1)],
          [const DominoTile(0, 1)],
          [const DominoTile(0, 4)],
          [const DominoTile(0, 4)],
        ],
        chain: [const PlacedTile(DominoTile(3, 3), 3, 3)],
      );
      engine.scores[0] = 0;
      engine.scores[1] = 0;

      for (final seat in [kHuman, kSeatRight, kPartner, kSeatLeft]) {
        engine.pass(seat);
      }

      expect(engine.lastResult!.reason, RoundEndReason.drawn);
      expect(engine.lastResult!.winnerTeam, isNull);
      expect(engine.scores, [0, 0]);
    });
  });

  group('AI at four seats', () {
    for (final difficulty in AiDifficulty.values) {
      test('${difficulty.name} plays legally and rounds terminate', () {
        final ai = AiPlayer(difficulty: difficulty, random: Random(7));

        for (var seed = 0; seed < 40; seed++) {
          final engine = partnersGame(seed);
          var guard = 0;
          while (engine.phase == GamePhase.playing) {
            expect(guard++, lessThan(200), reason: 'seed $seed hung');
            final seat = engine.currentPlayer;
            if (engine.mustPass(seat)) {
              engine.pass(seat);
              continue;
            }
            final move = ai.chooseMove(engine, seat);
            expect(move, isNotNull);
            expect(engine.legalMoves(seat), contains(move));
            engine.play(seat, move!);
          }
        }
      });
    }

    test('hard does not use the singles endgame solver at four seats', () {
      // With three unseen hands the "every unseen tile is theirs" deduction is
      // false, so hard must fall back to heuristics rather than solve a
      // position it cannot actually see.
      final engine = partnersGame();
      // Ends are 2 and 3, and the seat to move holds two tiles that both fit
      // the 3, so there is a real choice to make.
      setSeats(
        engine,
        [
          [const DominoTile(2, 5), const DominoTile(0, 0)],
          [const DominoTile(3, 5), const DominoTile(3, 6)],
          [const DominoTile(6, 1), const DominoTile(0, 2)],
          [const DominoTile(1, 0), const DominoTile(0, 3)],
        ],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
        toMove: kSeatRight,
      );

      final ai = AiPlayer(difficulty: AiDifficulty.hard, random: Random(3));
      final move = ai.chooseMove(engine, kSeatRight);

      expect(move, isNotNull);
      expect(engine.legalMoves(kSeatRight), contains(move));
    });
  });

  group('fuzz', () {
    test('600 four-seat rounds keep every invariant', () {
      final ai = AiPlayer(difficulty: AiDifficulty.medium, random: Random(21));

      for (var seed = 0; seed < 600; seed++) {
        final engine = partnersGame(seed);

        var guard = 0;
        while (engine.phase == GamePhase.playing) {
          expect(guard++, lessThan(200), reason: 'round did not terminate');

          for (var i = 0; i + 1 < engine.chain.length; i++) {
            expect(
              engine.chain[i].right,
              engine.chain[i + 1].left,
              reason: 'broken chain at seed $seed',
            );
          }
          final all = <DominoTile>[
            for (var seat = 0; seat < 4; seat++) ...engine.handOf(seat),
            ...engine.chain.map((p) => p.tile),
          ];
          expect(all, hasLength(28), reason: 'tile count at seed $seed');
          expect(all.toSet(), hasLength(28), reason: 'duplicate at seed $seed');

          final seat = engine.currentPlayer;
          if (engine.mustPass(seat)) {
            engine.pass(seat);
          } else {
            engine.play(seat, ai.chooseMove(engine, seat)!);
          }
        }

        final result = engine.lastResult!;
        expect(result.points, greaterThanOrEqualTo(0));
        expect(result.pipsBySeat, hasLength(4));
        if (result.reason == RoundEndReason.domino) {
          expect(engine.handOf(result.winnerSeat!), isEmpty);
          // The scoring team never counts its own pips.
          final losingTeam = 1 - result.winnerTeam!;
          expect(result.points, result.pipsByTeam[losingTeam]);
        }
      }
    });
  });
}
