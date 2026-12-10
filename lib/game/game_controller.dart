import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/domino_tile.dart';
import 'ai_player.dart';
import 'game_engine.dart';

/// What the status line should currently say. The controller reports the
/// situation; the widget layer turns it into words, so nothing here is tied to
/// a language.
enum TableMessage {
  none,
  yourTurn,
  thinking,
  chooseEnd,
  mustDraw,
  mustPass,
  youDrew,
  seatDrew,
  seatPassed,
}

class TableStatus {
  const TableStatus(this.message, {this.seat, this.tile});

  final TableMessage message;
  final int? seat;
  final DominoTile? tile;

  static const idle = TableStatus(TableMessage.none);
}

/// Owns a [GameEngine], drives the computer seats, and exposes the derived
/// bits the widgets need. All mutation of the engine goes through here so that
/// turn sequencing lives in exactly one place.
class GameController extends ChangeNotifier {
  GameController({
    GameMode mode = GameMode.singles,
    AiDifficulty difficulty = AiDifficulty.medium,
    int targetScore = 100,
    Random? random,
  }) : _difficulty = difficulty,
       _random = random ?? Random(),
       engine = GameEngine(
         mode: mode,
         targetScore: targetScore,
         random: random,
       ) {
    _ai = AiPlayer(difficulty: difficulty, random: random);
  }

  final GameEngine engine;
  final Random _random;
  AiDifficulty _difficulty;
  late AiPlayer _ai;

  /// Pacing for a computer turn. Instant moves read as glitches; these delays
  /// make the opponents legible without dragging.
  static const Duration _thinkDelay = Duration(milliseconds: 750);
  static const Duration _drawDelay = Duration(milliseconds: 380);

  bool _busy = false;
  bool _disposed = false;

  /// Set when the tapped tile fits both ends and the player must pick one.
  DominoTile? pendingTile;

  /// The tile most recently added to the line, for the placement highlight.
  DominoTile? lastPlaced;
  BoardEnd? lastPlacedEnd;

  /// Transient feedback for the status line.
  TableStatus status = TableStatus.idle;

  GameMode get mode => engine.mode;

  AiDifficulty get difficulty => _difficulty;

  bool get isBusy => _busy;

  bool get isHumanTurn =>
      engine.phase == GamePhase.playing &&
      engine.currentPlayer == kHuman &&
      !_busy;

  List<DominoTile> get humanHand => engine.handOf(kHuman);

  int handCountOf(int seat) => engine.handOf(seat).length;

  /// Tiles in the player's hand that have at least one legal placement.
  Set<DominoTile> get playableTiles =>
      engine.legalMoves(kHuman).map((m) => m.tile).toSet();

  bool get canDraw => !_busy && engine.mustDraw(kHuman);

  bool get canPass => !_busy && engine.mustPass(kHuman);

  /// What the status line should say right now, preferring the transient
  /// message when there is one.
  TableStatus get effectiveStatus {
    if (pendingTile != null) return const TableStatus(TableMessage.chooseEnd);
    if (status.message != TableMessage.none) return status;
    if (canPass) return const TableStatus(TableMessage.mustPass);
    if (canDraw) return const TableStatus(TableMessage.mustDraw);
    if (_busy) {
      return TableStatus(TableMessage.thinking, seat: engine.currentPlayer);
    }
    if (isHumanTurn) return const TableStatus(TableMessage.yourTurn);
    return TableStatus.idle;
  }

  // ------------------------------------------------------------------ setup

  void newMatch({AiDifficulty? difficulty}) {
    if (difficulty != null) {
      _difficulty = difficulty;
      _ai = AiPlayer(difficulty: difficulty, random: _random);
    }
    pendingTile = null;
    lastPlaced = null;
    status = TableStatus.idle;
    engine.startMatch();
    _notify();
    _maybeRunAiTurn();
  }

  void nextRound() {
    if (engine.phase != GamePhase.roundOver) return;
    pendingTile = null;
    lastPlaced = null;
    status = TableStatus.idle;
    engine.startRound();
    _notify();
    _maybeRunAiTurn();
  }

  // ------------------------------------------------------------ human input

  /// Handles a tap on a tile in the player's hand. Plays it outright when
  /// there is only one place it can go, otherwise asks which end.
  void tapTile(DominoTile tile) {
    if (!isHumanTurn) return;

    if (pendingTile == tile) {
      pendingTile = null;
      _notify();
      return;
    }

    final options = engine
        .legalMoves(kHuman)
        .where((m) => m.tile == tile)
        .toList();
    if (options.isEmpty) return;

    if (options.length == 1) {
      _play(options.first);
      return;
    }
    pendingTile = tile;
    _notify();
  }

  /// Resolves the end choice raised by [pendingTile].
  void playPendingAt(BoardEnd end) {
    final tile = pendingTile;
    if (tile == null || !isHumanTurn) return;
    final options = engine
        .legalMoves(kHuman)
        .where((m) => m.tile == tile && m.end == end);
    if (options.isEmpty) return;
    pendingTile = null;
    _play(options.first);
  }

  void cancelPending() {
    if (pendingTile == null) return;
    pendingTile = null;
    _notify();
  }

  void drawTile() {
    if (!canDraw) return;
    final tile = engine.draw(kHuman);
    status = TableStatus(TableMessage.youDrew, seat: kHuman, tile: tile);
    _notify();
  }

  void passTurn() {
    if (!canPass) return;
    engine.pass(kHuman);
    status = TableStatus.idle;
    _notify();
    _maybeRunAiTurn();
  }

  void _play(Move move) {
    try {
      engine.play(kHuman, move);
    } on IllegalMove {
      return;
    }
    lastPlaced = move.tile;
    lastPlacedEnd = move.end;
    status = TableStatus.idle;
    _notify();
    _maybeRunAiTurn();
  }

  // --------------------------------------------------------------- ai turns

  void _maybeRunAiTurn() {
    if (engine.phase != GamePhase.playing) return;
    if (engine.currentPlayer == kHuman) return;
    unawaited(_runAiTurn());
  }

  /// Plays out every computer seat until the turn comes back round to the
  /// human or the round ends.
  Future<void> _runAiTurn() async {
    if (_busy) return;
    _busy = true;
    _notify();

    try {
      while (engine.phase == GamePhase.playing &&
          engine.currentPlayer != kHuman) {
        final seat = engine.currentPlayer;
        await _wait(_thinkDelay);
        if (_disposed) return;

        // A seat may need several boneyard pulls before it has a move.
        if (engine.mustDraw(seat)) {
          engine.draw(seat);
          status = TableStatus(TableMessage.seatDrew, seat: seat);
          _notify();
          await _wait(_drawDelay);
          continue;
        }

        if (engine.mustPass(seat)) {
          engine.pass(seat);
          status = TableStatus(TableMessage.seatPassed, seat: seat);
          _notify();
          continue;
        }

        final move = _ai.chooseMove(engine, seat);
        if (move == null) break;
        engine.play(seat, move);
        lastPlaced = move.tile;
        lastPlacedEnd = move.end;
        status = TableStatus.idle;
        _notify();
      }
    } finally {
      _busy = false;
      if (!_disposed) _notify();
    }
  }

  Future<void> _wait(Duration d) => Future<void>.delayed(d);

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
