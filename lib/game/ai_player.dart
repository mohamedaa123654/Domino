import 'dart:math';

import '../models/domino_tile.dart';
import 'game_engine.dart';

enum AiDifficulty { easy, medium, hard }

/// Chooses moves for a computer seat.
///
/// Nothing here reads another seat's hand. The one apparent exception is the
/// singles endgame: once the boneyard is empty there is exactly one other
/// hand, so every unseen tile is provably in it. That is a deduction any
/// strong player makes at the table, and it does not generalise to four seats,
/// where the unseen tiles are split three ways — so the exact solver is only
/// used in [GameMode.singles].
class AiPlayer {
  AiPlayer({this.difficulty = AiDifficulty.medium, Random? random})
    : _random = random ?? Random();

  final AiDifficulty difficulty;
  final Random _random;

  /// How many search nodes the exact endgame solver may expand before it
  /// gives up and falls back to the heuristic estimate.
  static const int _nodeBudget = 120000;

  int _nodesVisited = 0;

  Move? chooseMove(GameEngine game, int seat) {
    final moves = game.legalMoves(seat);
    if (moves.isEmpty) return null;
    if (moves.length == 1) return moves.first;

    return switch (difficulty) {
      AiDifficulty.easy => moves[_random.nextInt(moves.length)],
      AiDifficulty.medium => _bestByHeuristic(game, seat, moves),
      AiDifficulty.hard => _bestByDeduction(game, seat, moves),
    };
  }

  // ------------------------------------------------------------- heuristics

  Move _bestByHeuristic(GameEngine game, int seat, List<Move> moves) {
    var best = moves.first;
    var bestScore = double.negativeInfinity;
    for (final move in moves) {
      final score = _scoreMove(game, seat, move) + _random.nextDouble() * 0.01;
      if (score > bestScore) {
        bestScore = score;
        best = move;
      }
    }
    return best;
  }

  /// Static evaluation of a single candidate play.
  double _scoreMove(GameEngine game, int seat, Move move) {
    final tile = move.tile;
    final hand = game.handOf(seat);
    var score = 0.0;

    // Going out ends the round in our favour; nothing else compares.
    if (hand.length == 1) return 10000;

    // Shed weight: whatever is left in hand when the round ends is what the
    // other team scores.
    score += tile.pips * 1.5;

    // Doubles only ever fit one suit, so they are the tiles most likely to get
    // stranded. Play them while the suit is still open.
    if (tile.isDouble) score += 8;

    final (newLeft, newRight) = _endsAfter(game, move);

    // Keep our own options alive: count what we could still play next turn.
    final remaining = hand.where((t) => t != tile);
    var ourFollowUps = 0;
    for (final t in remaining) {
      if (t.has(newLeft) || t.has(newRight)) ourFollowUps++;
    }
    score += ourFollowUps * 2.0;

    // Suit strength: leaving an end on a number we hold a lot of means we keep
    // control of the line.
    score += _countSuit(remaining, newLeft) * 1.2;
    score += _countSuit(remaining, newRight) * 1.2;

    if (difficulty == AiDifficulty.hard) {
      score += _blockingBonus(game, seat, newLeft, newRight);
      score += _partnerBonus(game, seat, newLeft, newRight);
    }
    return score;
  }

  /// Rewards plays that point the open ends at suits the opposing seats have
  /// proven they cannot match.
  double _blockingBonus(GameEngine game, int seat, int newLeft, int newRight) {
    final myTeam = game.teamOf(seat);
    var bonus = 0.0;

    var opponents = 0;
    var fullyBlocked = 0;
    for (var other = 0; other < game.seatCount; other++) {
      if (game.teamOf(other) == myTeam) continue;
      opponents++;
      final voids = game.knownVoids[other];
      final leftBlocked = voids.contains(newLeft);
      final rightBlocked = voids.contains(newRight);
      if (leftBlocked && rightBlocked) {
        fullyBlocked++;
      } else if (leftBlocked || rightBlocked) {
        bonus += 12;
      }
    }

    // Every opponent stuck is as good as it gets short of going out.
    if (opponents > 0 && fullyBlocked == opponents) {
      bonus += game.boneyard.isEmpty ? 500 : 40;
    } else {
      bonus += fullyBlocked * 45.0;
    }

    // Head-to-head with an empty boneyard, the unseen tiles are exactly the
    // opponent's hand, so squeezing suits can be counted rather than guessed.
    if (game.mode == GameMode.singles && game.boneyard.isEmpty) {
      final unseen = _unseenTiles(game, seat);
      final theirOptions = unseen
          .where((t) => t.has(newLeft) || t.has(newRight))
          .length;
      bonus += (unseen.length - theirOptions) * 3.0;
    }
    return bonus;
  }

  /// Keeps the line playable for a partner. Blocking both ends is only good
  /// when it does not lock out the seat that shares your score.
  double _partnerBonus(GameEngine game, int seat, int newLeft, int newRight) {
    final partner = game.partnerOf(seat);
    if (partner == null) return 0;

    final voids = game.knownVoids[partner];
    final leftDead = voids.contains(newLeft);
    final rightDead = voids.contains(newRight);

    if (leftDead && rightDead) return -60;
    if (leftDead || rightDead) return -10;
    return 6;
  }

  // -------------------------------------------------------------- deduction

  /// Hard play. Head-to-head with a dry boneyard the position is perfect
  /// information, so the round is solved exactly instead of guessed at.
  Move _bestByDeduction(GameEngine game, int seat, List<Move> moves) {
    if (game.mode != GameMode.singles || game.boneyard.isNotEmpty) {
      return _bestByHeuristic(game, seat, moves);
    }

    final opponent = (seat + 1) % game.seatCount;
    final theirHand = _unseenTiles(game, seat);

    // Sanity check the deduction before trusting it: if the unseen count does
    // not match what the opponent actually holds, something is off and the
    // heuristic is the safer answer.
    if (theirHand.length != game.handOf(opponent).length) {
      return _bestByHeuristic(game, seat, moves);
    }

    _nodesVisited = 0;
    final myHand = List<DominoTile>.from(game.handOf(seat));

    var best = moves.first;
    var bestValue = double.negativeInfinity;

    for (final move in _ordered(moves)) {
      final (left, right) = _endsAfter(game, move);
      final nextMine = myHand.where((t) => t != move.tile).toList();

      double value;
      if (nextMine.isEmpty) {
        // Going out: we score every pip they are still holding.
        value = _pipsOf(theirHand).toDouble();
      } else {
        value = -_solve(
          toMove: theirHand,
          waiting: nextMine,
          left: left,
          right: right,
          passes: 0,
          alpha: double.negativeInfinity,
          beta: -bestValue,
        );
      }

      if (value > bestValue) {
        bestValue = value;
        best = move;
      }
      if (_nodesVisited > _nodeBudget) {
        // Out of budget mid-search; the values compared so far are still
        // sound, so keep the best of them rather than restarting blind.
        break;
      }
    }
    return best;
  }

  /// Negamax over the blocked endgame. Returns the score from the point of
  /// view of the side holding [toMove], as (their points) - (opponent points).
  double _solve({
    required List<DominoTile> toMove,
    required List<DominoTile> waiting,
    required int left,
    required int right,
    required int passes,
    required double alpha,
    required double beta,
  }) {
    _nodesVisited++;
    if (_nodesVisited > _nodeBudget) {
      // Budget exhausted: estimate by pip difference, which is the quantity
      // the terminal scoring is built out of anyway.
      return (_pipsOf(waiting) - _pipsOf(toMove)).toDouble();
    }

    final plays = <Move>[];
    for (final tile in toMove) {
      if (tile.has(left)) plays.add(Move(tile, BoardEnd.left));
      if (tile.has(right) && right != left) {
        plays.add(Move(tile, BoardEnd.right));
      }
    }

    if (plays.isEmpty) {
      if (passes + 1 >= 2) {
        // Both sides stuck: the lighter hand takes the difference.
        final mine = _pipsOf(toMove);
        final theirs = _pipsOf(waiting);
        if (mine == theirs) return 0;
        return (theirs - mine).toDouble();
      }
      return -_solve(
        toMove: waiting,
        waiting: toMove,
        left: left,
        right: right,
        passes: passes + 1,
        alpha: -beta,
        beta: -alpha,
      );
    }

    // Heavy tiles first: going out with weight on the table prunes hardest.
    plays.sort((a, b) => b.tile.pips.compareTo(a.tile.pips));

    var value = double.negativeInfinity;
    for (final move in plays) {
      final tile = move.tile;
      final nextEnds = move.end == BoardEnd.left
          ? (tile.other(left), right)
          : (left, tile.other(right));
      final nextToMove = toMove.where((t) => t != tile).toList();

      final double child;
      if (nextToMove.isEmpty) {
        child = _pipsOf(waiting).toDouble();
      } else {
        child = -_solve(
          toMove: waiting,
          waiting: nextToMove,
          left: nextEnds.$1,
          right: nextEnds.$2,
          passes: 0,
          alpha: -beta,
          beta: -alpha,
        );
      }

      if (child > value) value = child;
      if (value > alpha) alpha = value;
      if (alpha >= beta) break;
    }
    return value;
  }

  List<Move> _ordered(List<Move> moves) {
    final sorted = List<Move>.from(moves);
    sorted.sort((a, b) => b.tile.pips.compareTo(a.tile.pips));
    return sorted;
  }

  // ------------------------------------------------------------- primitives

  /// Ends of the line after [move] is played.
  (int, int) _endsAfter(GameEngine game, Move move) {
    if (game.boardIsEmpty) return (move.tile.low, move.tile.high);
    final left = game.leftEnd!;
    final right = game.rightEnd!;
    return move.end == BoardEnd.left
        ? (move.tile.other(left), right)
        : (left, move.tile.other(right));
  }

  /// Every tile neither on the table nor in our own hand.
  List<DominoTile> _unseenTiles(GameEngine game, int seat) {
    final seen = <DominoTile>{
      ...game.handOf(seat),
      ...game.chain.map((p) => p.tile),
    };
    return DominoTile.fullSet().where((t) => !seen.contains(t)).toList();
  }

  static int _countSuit(Iterable<DominoTile> tiles, int suit) =>
      tiles.where((t) => t.has(suit)).length;

  static int _pipsOf(Iterable<DominoTile> tiles) =>
      tiles.fold(0, (sum, t) => sum + t.pips);
}
