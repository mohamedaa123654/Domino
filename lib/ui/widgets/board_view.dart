import 'package:flutter/material.dart';

import '../../game/game_controller.dart';
import '../../game/game_engine.dart';
import '../../l10n/strings.dart';
import '../../models/domino_tile.dart';
import '../theme.dart';
import 'domino_tile_view.dart';

/// One thing laid out along the line: a played tile, or an open-end target.
class _BoardItem {
  const _BoardItem({
    required this.units,
    required this.isTile,
    required this.tall,
    required this.build,
  });

  /// Room taken along the row, in tile short sides. A bone laid lengthwise is
  /// 2; a double, stood crosswise, is 1.
  final double units;

  /// Only tiles may be used as the corner of a turn.
  final bool isTile;

  /// Whether it already stands two units tall, as doubles do.
  final bool tall;

  /// [mirrored] is set on rows running right to left, where a tile's halves
  /// are swapped so the chain stays visually connected. [corner] turns the
  /// tile through ninety degrees to make the bend at the end of a row.
  final Widget Function(double unit, bool mirrored, bool corner) build;
}

/// The snake, measured: its rows, where each one starts, and the box it needs.
class _Snake {
  const _Snake({
    required this.rows,
    required this.lefts,
    required this.blockWidth,
    required this.totalHeight,
  });

  final List<_PackedRow> rows;

  /// Left offset of each row within the block, already shifted so the
  /// leftmost row sits at zero.
  final List<double> lefts;

  final double blockWidth;
  final double totalHeight;
}

/// A row of the snake, once the line has been broken up to fit.
class _PackedRow {
  _PackedRow(this.items);

  final List<_BoardItem> items;

  /// Set on every row but the last: the final tile is turned to make the bend.
  bool turnsAtEnd = false;

  bool get _hasCorner => turnsAtEnd && items.isNotEmpty && items.last.isTile;

  /// Rows of flat bones are one unit tall; a double or a bend makes it two.
  double height(double unit) =>
      (_hasCorner || items.any((i) => i.tall)) ? unit * 2 : unit;
}

/// The line of play, snaked to fit the space it is given.
///
/// A real domino line turns back on itself when it runs out of table, and this
/// does the same: the line runs left to right, turns down through a bone laid
/// crosswise, comes back right to left, and so on. Tile size is chosen so the
/// whole line is on screen at once — nothing scrolls, so as the line grows it
/// shrinks.
///
/// The first row always runs left to right, Arabic included: this is a row of
/// physical objects, not a run of text, and mirroring it would swap which end
/// of the board the player is pointing at.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.controller});

  final GameController controller;

  static const double _gapRatio = 0.06;
  static const double _rowGapRatio = 0.12;
  static const double _maxUnit = 46;
  static const double _minUnit = 7;

  @override
  Widget build(BuildContext context) {
    final s = LanguageScope.stringsOf(context);
    final engine = controller.engine;
    final chain = engine.chain;
    final pending = controller.pendingTile;

    if (chain.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            s.openTheLine,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: TableColors.parchment.withValues(alpha: 0.55),
              fontSize: 15,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    final items = <_BoardItem>[
      if (pending != null) _endTarget(engine.leftEnd!, BoardEnd.left),
      for (final placed in chain) _tile(placed),
      if (pending != null) _endTarget(engine.rightEnd!, BoardEnd.right),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 12;
        final height = constraints.maxHeight - 8;

        final unit = _fitUnit(items, width, height);
        final snake = _measure(items, unit, width);

        return Directionality(
          // The snake is drawn in screen order regardless of language.
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: snake.blockWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var r = 0; r < snake.rows.length; r++)
                    Padding(
                      padding: EdgeInsets.only(
                        left: snake.lefts[r],
                        bottom: r == snake.rows.length - 1
                            ? 0
                            : unit * _rowGapRatio,
                      ),
                      child: _buildRow(
                        snake.rows[r],
                        unit: unit,
                        // Odd rows travel right to left, which is what makes
                        // the line read as one snake rather than as separate
                        // lines that each restart on the left.
                        mirrored: r.isOdd,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRow(
    _PackedRow row, {
    required double unit,
    required bool mirrored,
  }) {
    final gap = unit * _gapRatio;
    final lastIndex = row.items.length - 1;

    final built = <Widget>[
      for (var i = 0; i < row.items.length; i++)
        row.items[i].build(unit, mirrored, row.turnsAtEnd && i == lastIndex),
    ];
    final ordered = mirrored ? built.reversed.toList() : built;

    return SizedBox(
      height: row.height(unit),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < ordered.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            ordered[i],
          ],
        ],
      ),
    );
  }

  _BoardItem _tile(PlacedTile placed) {
    return _BoardItem(
      units: placed.isDouble ? 1 : 2,
      isTile: true,
      tall: placed.isDouble,
      build: (unit, mirrored, corner) {
        // At a bend the bone is laid crosswise, reading top to bottom in the
        // direction of travel: the half that met the previous tile on top, the
        // half the next row continues from underneath. That holds whichever
        // way the row was running.
        if (corner && !placed.isDouble) {
          return DominoTileView(
            first: placed.left,
            second: placed.right,
            unit: unit,
            axis: Axis.vertical,
            highlighted: placed.tile == controller.lastPlaced,
          );
        }
        return DominoTileView(
          first: mirrored ? placed.right : placed.left,
          second: mirrored ? placed.left : placed.right,
          unit: unit,
          axis: placed.isDouble ? Axis.vertical : Axis.horizontal,
          highlighted: placed.tile == controller.lastPlaced,
        );
      },
    );
  }

  _BoardItem _endTarget(int value, BoardEnd end) {
    return _BoardItem(
      units: 1.5,
      isTile: false,
      tall: false,
      build: (unit, mirrored, corner) => _EndTarget(
        value: value,
        unit: unit,
        enabled: _canPlaceAt(end),
        onTap: () => controller.playPendingAt(end),
      ),
    );
  }

  /// Largest tile size at which the whole line still fits the box.
  double _fitUnit(List<_BoardItem> items, double width, double height) {
    for (var unit = _maxUnit; unit > _minUnit; unit -= 0.5) {
      final snake = _measure(items, unit, width);
      if (snake.totalHeight <= height && snake.blockWidth <= width) {
        return unit;
      }
    }
    return _minUnit;
  }

  /// Works out where each row of the snake sits.
  ///
  /// Rows are placed against each other, not against the container. A row that
  /// does not fill the width — and turning its last bone crosswise makes it
  /// narrower still — would otherwise leave the bend hanging in space, with
  /// the row below starting somewhere the line never reached.
  _Snake _measure(List<_BoardItem> items, double unit, double width) {
    final rows = _pack(items, unit, width);
    final widths = [for (final row in rows) _rowWidth(row, unit)];
    final lefts = List<double>.filled(rows.length, 0);

    for (var r = 1; r < rows.length; r++) {
      lefts[r] = r.isOdd
          // Coming back the other way: this row ends under the bend above it.
          ? lefts[r - 1] + widths[r - 1] - widths[r]
          // Setting off again: this row starts under the bend above it.
          : lefts[r - 1];
    }

    var minLeft = 0.0;
    var maxRight = 0.0;
    for (var r = 0; r < rows.length; r++) {
      if (lefts[r] < minLeft) minLeft = lefts[r];
      final right = lefts[r] + widths[r];
      if (right > maxRight) maxRight = right;
    }
    for (var r = 0; r < rows.length; r++) {
      lefts[r] -= minLeft;
    }

    var totalHeight = 0.0;
    for (var r = 0; r < rows.length; r++) {
      totalHeight += rows[r].height(unit);
      if (r < rows.length - 1) totalHeight += unit * _rowGapRatio;
    }

    return _Snake(
      rows: rows,
      lefts: lefts,
      blockWidth: maxRight - minLeft,
      totalHeight: totalHeight,
    );
  }

  /// Width a row actually draws at, with its bend already turned crosswise.
  double _rowWidth(_PackedRow row, double unit) {
    var total = 0.0;
    for (var i = 0; i < row.items.length; i++) {
      final item = row.items[i];
      final isCorner =
          row.turnsAtEnd && i == row.items.length - 1 && item.isTile;
      total += (isCorner && !item.tall ? 1.0 : item.units) * unit;
      if (i > 0) total += unit * _gapRatio;
    }
    return total;
  }

  /// Greedily fills rows of [width], keeping the chain in order, then marks
  /// where the line bends.
  ///
  /// Corners are decided after packing rather than during it. Turning a bone
  /// crosswise only ever makes it narrower, so a row that fitted flat still
  /// fits once its last tile is stood on end.
  List<_PackedRow> _pack(List<_BoardItem> items, double unit, double width) {
    final gap = unit * _gapRatio;
    final rows = <_PackedRow>[];
    var current = <_BoardItem>[];
    var used = 0.0;

    for (final item in items) {
      final itemWidth = item.units * unit;
      final needed = current.isEmpty ? itemWidth : itemWidth + gap;

      if (current.isNotEmpty && used + needed > width) {
        rows.add(_PackedRow(current));
        current = [item];
        used = itemWidth;
      } else {
        current.add(item);
        used += needed;
      }
    }
    if (current.isNotEmpty) rows.add(_PackedRow(current));

    for (var i = 0; i < rows.length - 1; i++) {
      rows[i].turnsAtEnd = true;
    }
    return rows;
  }

  bool _canPlaceAt(BoardEnd end) {
    final tile = controller.pendingTile;
    if (tile == null) return false;
    return controller.engine
        .legalMoves(kHuman)
        .any((m) => m.tile == tile && m.end == end);
  }
}

/// A tappable slot at one end of the line, shown while the player is choosing
/// which end to lay a two-way tile on.
class _EndTarget extends StatelessWidget {
  const _EndTarget({
    required this.value,
    required this.unit,
    required this.enabled,
    required this.onTap,
  });

  final int value;
  final double unit;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: enabled ? 1 : 0.25,
          child: DottedSlot(unit: unit, value: value, active: enabled),
        ),
      ),
    );
  }
}

/// The outlined slot that marks an open end.
class DottedSlot extends StatelessWidget {
  const DottedSlot({
    super.key,
    required this.unit,
    required this.value,
    required this.active,
  });

  final double unit;
  final int value;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: unit * 1.5,
      height: unit,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(unit * 0.16),
        color: TableColors.gold.withValues(alpha: active ? 0.18 : 0.05),
        border: Border.all(
          color: TableColors.gold.withValues(alpha: active ? 0.9 : 0.3),
          width: 2,
        ),
      ),
      child: Text(
        '$value',
        style: TextStyle(
          color: TableColors.gold,
          fontSize: unit * 0.44,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
