import 'domino_tile.dart';

enum GameEventKind { roundStart, open, play, draw, pass, blocked, roundEnd }

/// A structured record of something that happened at the table.
///
/// The engine emits these instead of sentences so the same round can be
/// narrated in any language; the UI turns them into text.
class GameEvent {
  const GameEvent({
    required this.kind,
    this.seat,
    this.tile,
    this.count,
    this.points,
  });

  final GameEventKind kind;

  /// Seat the event belongs to, where applicable.
  final int? seat;

  final DominoTile? tile;

  /// Tiles drawn, for [GameEventKind.draw]; round number for roundStart.
  final int? count;

  final int? points;

  @override
  String toString() => '${kind.name}(seat: $seat, tile: $tile, count: $count)';
}
