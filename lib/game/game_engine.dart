import 'dart:math';

import '../models/domino_tile.dart';
import '../models/game_event.dart';

/// Seat 0 is always the human player. The rest are filled by the computer.
///
/// Seats run in turn order. In [GameMode.partners] they are laid out around
/// the table as bottom, right, top, left, so seat 2 sits opposite the human
/// and is their partner.
const int kHuman = 0;
const int kSeatRight = 1;
const int kPartner = 2;
const int kSeatLeft = 3;

const int kHandSize = 7;
const int kTeamCount = 2;

/// How many seats are at the table.
enum GameMode {
  /// One human against one computer, with a boneyard to draw from.
  singles,

  /// Four seats in two partnerships. All 28 tiles are dealt, so there is no
  /// boneyard and a stuck player simply passes.
  partners,
}

extension GameModeInfo on GameMode {
  int get seatCount => this == GameMode.singles ? 2 : 4;

  /// With four seats every tile is dealt, leaving nothing to draw from.
  bool get hasBoneyard => this == GameMode.singles;
}

enum GamePhase { notStarted, playing, roundOver, matchOver }

enum RoundEndReason { domino, blocked, drawn }

/// Why the engine refused a call. Surfaced so the UI never has to guess.
enum PlayError {
  notYourTurn,
  notInHand,
  endMismatch,
  cannotPassYet,
  boneyardEmpty,
}

class IllegalMove implements Exception {
  final PlayError reason;
  const IllegalMove(this.reason);
  @override
  String toString() => 'IllegalMove(${reason.name})';
}

class RoundResult {
  const RoundResult({
    required this.winnerTeam,
    required this.winnerSeat,
    required this.reason,
    required this.points,
    required this.pipsBySeat,
    required this.pipsByTeam,
  });

  /// Team that scored, or null on a drawn round.
  final int? winnerTeam;

  /// Seat that emptied its hand, or null when the board blocked.
  final int? winnerSeat;

  final RoundEndReason reason;
  final int points;
  final List<int> pipsBySeat;
  final List<int> pipsByTeam;
}

/// Dominoes on a double-six set, in either of two shapes.
///
/// **Singles** is the draw game: two seats, seven tiles each, and a boneyard of
/// fourteen. A player who cannot match either open end must draw until they
/// can, and may only pass once the boneyard is dry.
///
/// **Partners** is the block game: four seats in two teams, seats 0 and 2
/// against seats 1 and 3. All 28 tiles are dealt, so there is nothing to draw
/// and a stuck player passes immediately.
///
/// Common to both:
///  - The first round of a match opens with the highest double in play (the
///    heaviest tile if nobody holds a double). That move is forced, so the
///    engine makes it. Later rounds are opened freely by the previous winner.
///  - A round ends when a hand is emptied ("domino") or every seat passes in
///    succession (blocked).
///  - Going out scores the pips left with the opposing team. A blocked board
///    is won by the lighter team, scoring the difference between the teams.
///    Equal totals is a draw.
class GameEngine {
  GameEngine({
    this.mode = GameMode.singles,
    this.targetScore = 100,
    Random? random,
  }) : _random = random ?? Random();

  final GameMode mode;
  final int targetScore;
  final Random _random;

  int get seatCount => mode.seatCount;

  /// Seats 0 and 2 form team 0; seats 1 and 3 form team 1.
  int teamOf(int seat) => seat % kTeamCount;

  /// The seat sharing a team with [seat], or null in singles.
  int? partnerOf(int seat) =>
      mode == GameMode.partners ? (seat + 2) % seatCount : null;

  final List<List<DominoTile>> hands = [];
  final List<DominoTile> boneyard = [];
  final List<PlacedTile> chain = [];

  /// Match score, indexed by team.
  final List<int> scores = List<int>.filled(kTeamCount, 0);

  /// Suits a seat has provably run out of, learned when it passes. The AI
  /// reads this; it is public information either way, since everyone at the
  /// table saw the pass.
  final List<Set<int>> knownVoids = [];

  /// Tiles each seat has taken from the boneyard during the current turn.
  final List<int> drawCounts = [];

  GamePhase phase = GamePhase.notStarted;
  int currentPlayer = kHuman;
  int _consecutivePasses = 0;
  int? _nextRoundStarter;
  int roundNumber = 0;
  RoundResult? lastResult;
  int? matchWinnerTeam;

  /// Play-by-play, newest last, as structured events for the UI to narrate.
  final List<GameEvent> events = [];

  // ---------------------------------------------------------------- queries

  bool get boardIsEmpty => chain.isEmpty;

  int? get leftEnd => chain.isEmpty ? null : chain.first.left;

  int? get rightEnd => chain.isEmpty ? null : chain.last.right;

  List<DominoTile> handOf(int seat) => List.unmodifiable(hands[seat]);

  int pipsInHand(int seat) => hands[seat].fold(0, (sum, t) => sum + t.pips);

  int pipsInTeam(int team) {
    var total = 0;
    for (var seat = 0; seat < seatCount; seat++) {
      if (teamOf(seat) == team) total += pipsInHand(seat);
    }
    return total;
  }

  bool get isMatchOver => matchWinnerTeam != null;

  /// Every play available to [seat] right now. A tile that matches both ends
  /// yields two moves, so the UI can offer the choice.
  List<Move> legalMoves(int seat) {
    if (phase != GamePhase.playing) return const [];
    final moves = <Move>[];
    if (chain.isEmpty) {
      for (final tile in hands[seat]) {
        moves.add(Move(tile, BoardEnd.right));
      }
      return moves;
    }
    final left = leftEnd!;
    final right = rightEnd!;
    for (final tile in hands[seat]) {
      if (tile.has(left)) moves.add(Move(tile, BoardEnd.left));
      // A tile matching both ends of an identical-end board is one placement,
      // not two: offering both would be a distinction without a difference.
      if (tile.has(right) && right != left) {
        moves.add(Move(tile, BoardEnd.right));
      }
    }
    return moves;
  }

  bool canPlay(int seat) => legalMoves(seat).isNotEmpty;

  /// True when the rules oblige [seat] to take from the boneyard.
  bool mustDraw(int seat) =>
      phase == GamePhase.playing &&
      currentPlayer == seat &&
      !canPlay(seat) &&
      boneyard.isNotEmpty;

  /// True when [seat] is stuck with nothing left to draw, so passing is legal.
  bool mustPass(int seat) =>
      phase == GamePhase.playing &&
      currentPlayer == seat &&
      !canPlay(seat) &&
      boneyard.isEmpty;

  // ------------------------------------------------------------ match setup

  void startMatch() {
    scores.fillRange(0, kTeamCount, 0);
    matchWinnerTeam = null;
    roundNumber = 0;
    _nextRoundStarter = null;
    lastResult = null;
    events.clear();
    startRound();
  }

  void startRound() {
    final deck = DominoTile.fullSet()..shuffle(_random);

    hands
      ..clear()
      ..addAll(List.generate(seatCount, (_) => <DominoTile>[]));
    knownVoids
      ..clear()
      ..addAll(List.generate(seatCount, (_) => <int>{}));
    drawCounts
      ..clear()
      ..addAll(List<int>.filled(seatCount, 0));

    for (var i = 0; i < kHandSize * seatCount; i++) {
      hands[i % seatCount].add(deck[i]);
    }
    boneyard
      ..clear()
      ..addAll(deck.sublist(kHandSize * seatCount));

    for (final hand in hands) {
      hand.sort(_byWeight);
    }

    chain.clear();
    _consecutivePasses = 0;
    lastResult = null;
    roundNumber++;
    phase = GamePhase.playing;
    events.add(GameEvent(kind: GameEventKind.roundStart, count: roundNumber));

    final starter = _nextRoundStarter;
    if (starter == null) {
      _forceOpeningMove();
    } else {
      currentPlayer = starter;
    }
  }

  /// The opening move of a match is dictated by the rules, not chosen, so the
  /// engine plays it and hands the turn on.
  void _forceOpeningMove() {
    int? bestSeat;
    DominoTile? bestTile;

    // Highest double wins the open; failing that, the heaviest tile.
    for (final wantDouble in [true, false]) {
      for (var seat = 0; seat < seatCount; seat++) {
        for (final tile in hands[seat]) {
          if (tile.isDouble != wantDouble) continue;
          if (bestTile == null ||
              tile.pips > bestTile.pips ||
              (tile.pips == bestTile.pips && tile.high > bestTile.high)) {
            bestTile = tile;
            bestSeat = seat;
          }
        }
      }
      if (bestTile != null) break;
    }

    final seat = bestSeat!;
    final tile = bestTile!;
    currentPlayer = seat;
    _applyMove(seat, Move(tile, BoardEnd.right));
    events.add(GameEvent(kind: GameEventKind.open, seat: seat, tile: tile));
    _advanceAfterMove(seat);
  }

  // ----------------------------------------------------------------- action

  void play(int seat, Move move) {
    if (phase != GamePhase.playing || currentPlayer != seat) {
      throw const IllegalMove(PlayError.notYourTurn);
    }
    if (!hands[seat].contains(move.tile)) {
      throw const IllegalMove(PlayError.notInHand);
    }
    if (!legalMoves(seat).contains(move)) {
      throw const IllegalMove(PlayError.endMismatch);
    }
    _applyMove(seat, move);
    events.add(
      GameEvent(kind: GameEventKind.play, seat: seat, tile: move.tile),
    );
    _advanceAfterMove(seat);
  }

  void _applyMove(int seat, Move move) {
    final tile = move.tile;
    hands[seat].remove(tile);

    if (chain.isEmpty) {
      chain.add(PlacedTile(tile, tile.low, tile.high));
    } else if (move.end == BoardEnd.left) {
      final value = leftEnd!;
      chain.insert(0, PlacedTile(tile, tile.other(value), value));
    } else {
      final value = rightEnd!;
      chain.add(PlacedTile(tile, value, tile.other(value)));
    }
    _consecutivePasses = 0;
  }

  /// Draws one tile. The caller keeps calling while [mustDraw] is true.
  DominoTile draw(int seat) {
    if (phase != GamePhase.playing || currentPlayer != seat) {
      throw const IllegalMove(PlayError.notYourTurn);
    }
    if (boneyard.isEmpty) {
      throw const IllegalMove(PlayError.boneyardEmpty);
    }
    final tile = boneyard.removeLast();
    hands[seat].add(tile);
    hands[seat].sort(_byWeight);
    drawCounts[seat]++;
    return tile;
  }

  void pass(int seat) {
    if (phase != GamePhase.playing || currentPlayer != seat) {
      throw const IllegalMove(PlayError.notYourTurn);
    }
    if (!mustPass(seat)) {
      throw const IllegalMove(PlayError.cannotPassYet);
    }
    // A pass with nothing left to draw proves the seat holds neither end suit,
    // and nothing can change that for the rest of the round.
    final left = leftEnd;
    final right = rightEnd;
    if (left != null) knownVoids[seat].add(left);
    if (right != null) knownVoids[seat].add(right);

    events.add(
      GameEvent(kind: GameEventKind.pass, seat: seat, count: drawCounts[seat]),
    );
    drawCounts[seat] = 0;

    _consecutivePasses++;
    if (_consecutivePasses >= seatCount) {
      _endRoundBlocked();
      return;
    }
    currentPlayer = (seat + 1) % seatCount;
  }

  void _advanceAfterMove(int seat) {
    drawCounts[seat] = 0;
    if (hands[seat].isEmpty) {
      _endRoundDomino(seat);
      return;
    }
    currentPlayer = (seat + 1) % seatCount;
  }

  // -------------------------------------------------------------- round end

  void _endRoundDomino(int seat) {
    final team = teamOf(seat);
    final losingTeam = (team + 1) % kTeamCount;
    final points = pipsInTeam(losingTeam);

    _finishRound(
      RoundResult(
        winnerTeam: team,
        winnerSeat: seat,
        reason: RoundEndReason.domino,
        points: points,
        pipsBySeat: _pipsBySeat(),
        pipsByTeam: _pipsByTeam(),
      ),
    );
  }

  void _endRoundBlocked() {
    events.add(const GameEvent(kind: GameEventKind.blocked));

    final byTeam = _pipsByTeam();
    if (byTeam[0] == byTeam[1]) {
      _finishRound(
        RoundResult(
          winnerTeam: null,
          winnerSeat: null,
          reason: RoundEndReason.drawn,
          points: 0,
          pipsBySeat: _pipsBySeat(),
          pipsByTeam: byTeam,
        ),
      );
      return;
    }

    final winner = byTeam[0] < byTeam[1] ? 0 : 1;
    _finishRound(
      RoundResult(
        winnerTeam: winner,
        winnerSeat: null,
        reason: RoundEndReason.blocked,
        points: (byTeam[0] - byTeam[1]).abs(),
        pipsBySeat: _pipsBySeat(),
        pipsByTeam: byTeam,
      ),
    );
  }

  void _finishRound(RoundResult result) {
    lastResult = result;
    if (result.winnerTeam != null) {
      scores[result.winnerTeam!] += result.points;
      // The seat that went out opens next; on a blocked board the open passes
      // to the lighter team's seat that is next in turn order.
      _nextRoundStarter = result.winnerSeat ?? _firstSeatOf(result.winnerTeam!);
    } else {
      // A drawn round passes the open along so it does not stick.
      _nextRoundStarter = (currentPlayer + 1) % seatCount;
    }

    events.add(
      GameEvent(
        kind: GameEventKind.roundEnd,
        seat: result.winnerSeat,
        points: result.points,
      ),
    );

    if (result.winnerTeam != null &&
        scores[result.winnerTeam!] >= targetScore) {
      matchWinnerTeam = result.winnerTeam;
      phase = GamePhase.matchOver;
    } else {
      phase = GamePhase.roundOver;
    }
  }

  int _firstSeatOf(int team) {
    for (var i = 0; i < seatCount; i++) {
      final seat = (currentPlayer + i) % seatCount;
      if (teamOf(seat) == team) return seat;
    }
    return team;
  }

  List<int> _pipsBySeat() => [
    for (var seat = 0; seat < seatCount; seat++) pipsInHand(seat),
  ];

  List<int> _pipsByTeam() => [
    for (var team = 0; team < kTeamCount; team++) pipsInTeam(team),
  ];

  static int _byWeight(DominoTile a, DominoTile b) {
    final byPips = b.pips.compareTo(a.pips);
    return byPips != 0 ? byPips : b.high.compareTo(a.high);
  }
}
