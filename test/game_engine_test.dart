import 'dart:math';

import 'package:domino/game/ai_player.dart';
import 'package:domino/game/game_engine.dart';
import 'package:domino/models/domino_tile.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/position.dart';

void main() {
  group('DominoTile', () {
    test('the set is 28 distinct bones', () {
      final set = DominoTile.fullSet();
      expect(set, hasLength(28));
      expect(set.toSet(), hasLength(28));
    });

    test('halves are normalised, so 5|3 and 3|5 are the same bone', () {
      expect(const DominoTile(5, 3), const DominoTile(3, 5));
      expect(const DominoTile(5, 3).low, 3);
      expect(const DominoTile(5, 3).high, 5);
    });

    test('other() returns the opposite half', () {
      expect(const DominoTile(2, 6).other(2), 6);
      expect(const DominoTile(2, 6).other(6), 2);
      expect(const DominoTile(4, 4).other(4), 4);
    });

    test('pips total both halves', () {
      expect(const DominoTile(6, 6).pips, 12);
      expect(const DominoTile(0, 0).pips, 0);
    });
  });

  group('deal', () {
    test('gives seven each and leaves fourteen in the boneyard', () {
      final engine = GameEngine(random: Random(1))..startMatch();
      // The forced opening move has already left one hand a tile short.
      final dealt =
          engine.handOf(kHuman).length + engine.handOf(kComputer).length;
      expect(dealt, kHandSize * 2 - 1);
      expect(engine.boneyard, hasLength(14));
      expect(engine.chain, hasLength(1));
    });

    test('every tile is accounted for exactly once', () {
      for (var seed = 0; seed < 50; seed++) {
        final engine = GameEngine(random: Random(seed))..startMatch();
        final all = <DominoTile>[
          ...engine.handOf(kHuman),
          ...engine.handOf(kComputer),
          ...engine.boneyard,
          ...engine.chain.map((p) => p.tile),
        ];
        expect(all.toSet(), hasLength(28), reason: 'seed $seed');
      }
    });
  });

  group('opening', () {
    test('the match opens with the highest double', () {
      for (var seed = 0; seed < 100; seed++) {
        final engine = GameEngine(random: Random(seed))..startMatch();
        final opener = engine.chain.single.tile;

        final doubles = <DominoTile>[
          ...engine.handOf(kHuman),
          ...engine.handOf(kComputer),
          opener,
        ].where((t) => t.isDouble);

        if (doubles.isNotEmpty) {
          final highest = doubles.reduce((a, b) => a.pips >= b.pips ? a : b);
          expect(opener, highest, reason: 'seed $seed');
        }
      }
    });

    test('the opener does not move again immediately', () {
      final engine = GameEngine(random: Random(7))..startMatch();
      // Whoever laid the opening tile has passed the turn on.
      final openerHasFewerTiles =
          engine.handOf(kHuman).length < engine.handOf(kComputer).length;
      expect(engine.currentPlayer, openerHasFewerTiles ? kComputer : kHuman);
    });
  });

  group('legal moves', () {
    late GameEngine engine;

    setUp(() {
      engine = GameEngine(random: Random(3))..startMatch();
    });

    test('a tile is offered on each end it matches', () {
      setPosition(
        engine,
        human: [const DominoTile(2, 5)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      // Ends are 2 and 3; the 2|5 fits the 2 end only.
      expect(engine.legalMoves(kHuman), [
        const Move(DominoTile(2, 5), BoardEnd.left),
      ]);
    });

    test('a tile matching both different ends yields two moves', () {
      setPosition(
        engine,
        human: [const DominoTile(2, 3)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      expect(engine.legalMoves(kHuman), hasLength(2));
    });

    test('identical ends collapse to a single placement', () {
      setPosition(
        engine,
        human: [const DominoTile(4, 6)],
        ai: [const DominoTile(0, 0)],
        // 4|1 ... 1|4, both ends show 4.
        chain: [
          const PlacedTile(DominoTile(1, 4), 4, 1),
          const PlacedTile(DominoTile(1, 4), 1, 4),
        ],
      );
      expect(engine.legalMoves(kHuman), hasLength(1));
    });

    test('an empty board accepts anything', () {
      setPosition(
        engine,
        human: [const DominoTile(1, 2), const DominoTile(3, 4)],
        ai: [const DominoTile(0, 0)],
      );
      expect(engine.legalMoves(kHuman), hasLength(2));
    });
  });

  group('placement', () {
    test('a left play orients the tile to meet the line', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(2, 5)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left));

      expect(engine.chain.first.left, 5);
      expect(engine.chain.first.right, 2);
      expect(engine.leftEnd, 5);
      expect(engine.rightEnd, 3);
    });

    test('a right play orients the tile to meet the line', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(3, 6)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.play(kHuman, const Move(DominoTile(3, 6), BoardEnd.right));

      expect(engine.chain.last.left, 3);
      expect(engine.chain.last.right, 6);
      expect(engine.rightEnd, 6);
    });

    test('an illegal tile is refused', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(0, 1)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      expect(
        () => engine.play(kHuman, const Move(DominoTile(0, 1), BoardEnd.left)),
        throwsA(isA<IllegalMove>()),
      );
    });

    test('playing out of turn is refused', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(2, 5)],
        ai: [const DominoTile(0, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
        toMove: kComputer,
      );
      expect(
        () => engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left)),
        throwsA(isA<IllegalMove>()),
      );
    });
  });

  group('drawing and passing', () {
    test('a stuck player must draw while the boneyard has tiles', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(0, 1)],
        ai: [const DominoTile(6, 6)],
        boneyard: [const DominoTile(2, 4)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      expect(engine.mustDraw(kHuman), isTrue);
      expect(engine.mustPass(kHuman), isFalse);
      expect(() => engine.pass(kHuman), throwsA(isA<IllegalMove>()));

      engine.draw(kHuman);
      expect(engine.boneyard, isEmpty);
      expect(engine.canPlay(kHuman), isTrue);
    });

    test('passing is legal once the boneyard is dry', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(0, 1)],
        ai: [const DominoTile(6, 6)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      expect(engine.mustPass(kHuman), isTrue);
      engine.pass(kHuman);
      expect(engine.currentPlayer, kComputer);
    });

    test('a pass records the suits the player cannot hold', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(0, 1)],
        ai: [const DominoTile(6, 6)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.pass(kHuman);
      expect(engine.knownVoids[kHuman], containsAll(<int>[2, 3]));
    });
  });

  group('scoring', () {
    test('going out scores the pips left in the other hand', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(2, 5)],
        ai: [const DominoTile(6, 6), const DominoTile(4, 1)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.scores[kHuman] = 0;
      engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left));

      expect(engine.phase, GamePhase.roundOver);
      expect(engine.lastResult!.reason, RoundEndReason.domino);
      expect(engine.lastResult!.winnerTeam, kHuman);
      expect(engine.lastResult!.points, 17);
      expect(engine.scores[kHuman], 17);
    });

    test(
      'a blocked board is won by the lighter hand, scoring the difference',
      () {
        final engine = GameEngine(random: Random(3))..startMatch();
        setPosition(
          engine,
          human: [const DominoTile(0, 1)],
          ai: [const DominoTile(6, 6)],
          chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
        );
        engine.scores[kHuman] = 0;
        engine.scores[kComputer] = 0;

        engine.pass(kHuman);
        engine.pass(kComputer);

        expect(engine.phase, GamePhase.roundOver);
        expect(engine.lastResult!.reason, RoundEndReason.blocked);
        expect(engine.lastResult!.winnerTeam, kHuman);
        expect(engine.lastResult!.points, 11);
        expect(engine.scores[kHuman], 11);
      },
    );

    test('equal pips on a blocked board is a draw', () {
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(0, 1)],
        ai: [const DominoTile(1, 0)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.scores[kHuman] = 0;
      engine.scores[kComputer] = 0;

      engine.pass(kHuman);
      engine.pass(kComputer);

      expect(engine.lastResult!.reason, RoundEndReason.drawn);
      expect(engine.lastResult!.winnerTeam, isNull);
      expect(engine.scores[kHuman], 0);
      expect(engine.scores[kComputer], 0);
    });

    test('reaching the target ends the match', () {
      final engine = GameEngine(targetScore: 20, random: Random(3))
        ..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(2, 5)],
        ai: [const DominoTile(6, 6), const DominoTile(4, 1)],
        chain: [const PlacedTile(DominoTile(2, 3), 2, 3)],
      );
      engine.scores[kHuman] = 5;
      engine.play(kHuman, const Move(DominoTile(2, 5), BoardEnd.left));

      expect(engine.phase, GamePhase.matchOver);
      expect(engine.matchWinnerTeam, kHuman);
    });
  });

  group('AI', () {
    for (final difficulty in AiDifficulty.values) {
      test('${difficulty.name} only ever returns a legal move', () {
        final random = Random(11);
        final ai = AiPlayer(difficulty: difficulty, random: random);

        for (var seed = 0; seed < 40; seed++) {
          final engine = GameEngine(random: Random(seed))..startMatch();
          var guard = 0;
          while (engine.phase == GamePhase.playing && guard++ < 300) {
            final seat = engine.currentPlayer;
            if (engine.mustDraw(seat)) {
              engine.draw(seat);
              continue;
            }
            if (engine.mustPass(seat)) {
              engine.pass(seat);
              continue;
            }
            final move = ai.chooseMove(engine, seat);
            expect(move, isNotNull);
            expect(engine.legalMoves(seat), contains(move));
            engine.play(seat, move!);
          }
          expect(engine.phase, isNot(GamePhase.playing), reason: 'seed $seed');
        }
      });
    }

    test('hard finds the winning line in a solved endgame', () {
      // Boneyard empty, so the AI can deduce the hand it faces exactly.
      // Ends are 1 and 2. Playing 2|6 leaves ends 1 and 6, which the human
      // cannot touch, and the AI goes out next turn. Playing 1|3 instead lets
      // the human play 3|5 and stay alive.
      final engine = GameEngine(random: Random(3))..startMatch();
      setPosition(
        engine,
        human: [const DominoTile(3, 5)],
        ai: [const DominoTile(2, 6), const DominoTile(1, 3)],
        chain: [const PlacedTile(DominoTile(1, 2), 1, 2)],
        toMove: kComputer,
      );

      final ai = AiPlayer(difficulty: AiDifficulty.hard, random: Random(5));
      final move = ai.chooseMove(engine, kComputer);

      expect(move!.tile, const DominoTile(2, 6));
    });

    test('hard beats easy over a run of matches', () {
      var hardWins = 0;
      var easyWins = 0;

      for (var seed = 0; seed < 24; seed++) {
        final engine = GameEngine(targetScore: 100, random: Random(seed));
        // Seat 1 is hard, seat 0 is easy.
        final players = {
          kHuman: AiPlayer(difficulty: AiDifficulty.easy, random: Random(seed)),
          kComputer: AiPlayer(
            difficulty: AiDifficulty.hard,
            random: Random(seed),
          ),
        };
        engine.startMatch();

        var guard = 0;
        while (!engine.isMatchOver && guard++ < 4000) {
          if (engine.phase == GamePhase.roundOver) {
            engine.startRound();
            continue;
          }
          final seat = engine.currentPlayer;
          if (engine.mustDraw(seat)) {
            engine.draw(seat);
            continue;
          }
          if (engine.mustPass(seat)) {
            engine.pass(seat);
            continue;
          }
          engine.play(seat, players[seat]!.chooseMove(engine, seat)!);
        }
        if (engine.matchWinnerTeam == kComputer) {
          hardWins++;
        } else if (engine.matchWinnerTeam == kHuman) {
          easyWins++;
        }
      }

      expect(
        hardWins,
        greaterThan(easyWins),
        reason: 'hard won $hardWins, easy won $easyWins',
      );
    });
  });

  group('fuzz', () {
    test('2000 self-played rounds keep every invariant', () {
      final ai = AiPlayer(difficulty: AiDifficulty.medium, random: Random(99));

      for (var seed = 0; seed < 2000; seed++) {
        final engine = GameEngine(random: Random(seed))..startMatch();

        var guard = 0;
        while (engine.phase == GamePhase.playing) {
          expect(guard++, lessThan(400), reason: 'round did not terminate');

          // The line must stay contiguous after every single action.
          for (var i = 0; i + 1 < engine.chain.length; i++) {
            expect(
              engine.chain[i].right,
              engine.chain[i + 1].left,
              reason: 'broken chain at seed $seed',
            );
          }
          // No tile may appear twice or vanish.
          final all = <DominoTile>[
            ...engine.handOf(kHuman),
            ...engine.handOf(kComputer),
            ...engine.boneyard,
            ...engine.chain.map((p) => p.tile),
          ];
          expect(all, hasLength(28), reason: 'tile count at seed $seed');
          expect(all.toSet(), hasLength(28), reason: 'duplicate at seed $seed');

          final seat = engine.currentPlayer;
          if (engine.mustDraw(seat)) {
            engine.draw(seat);
          } else if (engine.mustPass(seat)) {
            engine.pass(seat);
          } else {
            engine.play(seat, ai.chooseMove(engine, seat)!);
          }
        }

        expect(engine.lastResult, isNotNull, reason: 'seed $seed');
        final result = engine.lastResult!;
        expect(result.points, greaterThanOrEqualTo(0));
        if (result.reason == RoundEndReason.domino) {
          expect(engine.handOf(result.winnerSeat!), isEmpty);
        }
      }
    });
  });
}
