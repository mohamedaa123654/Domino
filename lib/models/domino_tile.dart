import 'package:flutter/foundation.dart';

/// A single domino bone from the double-six set.
///
/// The two halves are normalised so that [low] <= [high]; this makes a tile a
/// value type keyed by its unordered pair, which is what identity means in a
/// hand (there is exactly one 3|5 in the set, and 5|3 is the same bone).
/// Which way round it is *laid on the table* is orientation, and that lives in
/// [PlacedTile] instead.
@immutable
class DominoTile {
  final int low;
  final int high;

  const DominoTile(int a, int b) : low = a < b ? a : b, high = a < b ? b : a;

  bool get isDouble => low == high;

  /// Total pip count, used for scoring and for AI heavy-tile shedding.
  int get pips => low + high;

  bool has(int value) => low == value || high == value;

  /// The value on the other half. Only meaningful when [has] is true.
  int other(int value) => value == low ? high : low;

  String get id => '$low-$high';

  @override
  bool operator ==(Object other) =>
      other is DominoTile && other.low == low && other.high == high;

  @override
  int get hashCode => Object.hash(low, high);

  @override
  String toString() => '[$low|$high]';

  /// The full double-six set, 28 bones.
  static List<DominoTile> fullSet() {
    final tiles = <DominoTile>[];
    for (var a = 0; a <= 6; a++) {
      for (var b = a; b <= 6; b++) {
        tiles.add(DominoTile(a, b));
      }
    }
    return tiles;
  }
}

/// A tile as it sits in the line of play, carrying its orientation.
///
/// Invariant across the chain: `chain[i].right == chain[i + 1].left`.
@immutable
class PlacedTile {
  final DominoTile tile;
  final int left;
  final int right;

  const PlacedTile(this.tile, this.left, this.right);

  bool get isDouble => left == right;

  @override
  String toString() => '[$left|$right]';
}

/// Which open end of the line a tile is being added to.
enum BoardEnd { left, right }

/// A legal play: this tile, on this end.
@immutable
class Move {
  final DominoTile tile;
  final BoardEnd end;

  const Move(this.tile, this.end);

  @override
  bool operator ==(Object other) =>
      other is Move && other.tile == tile && other.end == end;

  @override
  int get hashCode => Object.hash(tile, end);

  @override
  String toString() => '$tile -> ${end.name}';
}
