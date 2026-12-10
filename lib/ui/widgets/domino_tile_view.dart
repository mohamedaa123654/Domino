import 'package:flutter/material.dart';

import '../../models/domino_tile.dart';
import '../theme.dart';

/// A drawn domino bone.
///
/// The two halves are given as [first]/[second] rather than as a [DominoTile]
/// because orientation matters on the table: the same bone reads 3|5 or 5|3
/// depending on which way it was laid. Along [Axis.horizontal], [first] is the
/// left half; along [Axis.vertical], it is the top half.
class DominoTileView extends StatelessWidget {
  const DominoTileView({
    super.key,
    required this.first,
    required this.second,
    required this.unit,
    this.axis = Axis.vertical,
    this.faceDown = false,
    this.highlighted = false,
    this.dimmed = false,
    this.selected = false,
  });

  /// Builds a hand tile, which is drawn upright with the low half on top.
  DominoTileView.fromTile(
    DominoTile tile, {
    Key? key,
    required double unit,
    Axis axis = Axis.vertical,
    bool faceDown = false,
    bool highlighted = false,
    bool dimmed = false,
    bool selected = false,
  }) : this(
         key: key,
         first: tile.low,
         second: tile.high,
         unit: unit,
         axis: axis,
         faceDown: faceDown,
         highlighted: highlighted,
         dimmed: dimmed,
         selected: selected,
       );

  /// Builds a tile as it lies in the line of play, preserving its orientation.
  DominoTileView.placed(
    PlacedTile placed, {
    Key? key,
    required double unit,
    bool highlighted = false,
  }) : this(
         key: key,
         first: placed.left,
         second: placed.right,
         unit: unit,
         // A double is laid crosswise to the line, which is how a real board
         // reads: it is the one tile whose halves match, so it turns.
         axis: placed.isDouble ? Axis.vertical : Axis.horizontal,
         highlighted: highlighted,
       );

  /// Value on the left (horizontal) or top (vertical) half.
  final int first;

  /// Value on the right (horizontal) or bottom (vertical) half.
  final int second;

  /// Side length of one square half. The tile is [unit] x 2*[unit].
  final double unit;

  final Axis axis;
  final bool faceDown;
  final bool highlighted;
  final bool dimmed;
  final bool selected;

  double get width => axis == Axis.horizontal ? unit * 2 : unit;

  double get height => axis == Axis.horizontal ? unit : unit * 2;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(unit * 0.16);

    // Size is set outright rather than animated. The board rescales every
    // tile whenever the line grows, and tweening those sizes leaves tiles at
    // their old width for a few frames — long enough to overflow the row they
    // were just packed into. Only the highlight is worth animating.
    return SizedBox(
      width: width,
      height: height,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: selected ? 0.55 : 0.35),
              blurRadius: selected ? unit * 0.32 : unit * 0.18,
              offset: Offset(0, selected ? unit * 0.14 : unit * 0.07),
            ),
          ],
          border: highlighted || selected
              ? Border.all(
                  color: selected
                      ? TableColors.gold
                      : TableColors.gold.withValues(alpha: 0.65),
                  width: selected ? 2.5 : 1.8,
                )
              : null,
        ),
        foregroundDecoration: dimmed
            ? BoxDecoration(
                borderRadius: radius,
                color: TableColors.feltDark.withValues(alpha: 0.55),
              )
            : null,
        child: ClipRRect(
          borderRadius: radius,
          child: CustomPaint(
            painter: _DominoPainter(
              first: first,
              second: second,
              axis: axis,
              faceDown: faceDown,
            ),
            size: Size(width, height),
          ),
        ),
      ),
    );
  }
}

class _DominoPainter extends CustomPainter {
  const _DominoPainter({
    required this.first,
    required this.second,
    required this.axis,
    required this.faceDown,
  });

  final int first;
  final int second;
  final Axis axis;
  final bool faceDown;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;

    if (faceDown) {
      _paintBack(canvas, size, full);
      return;
    }

    canvas.drawRect(
      full,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFBF7EC),
            TableColors.ivory,
            TableColors.ivoryShade,
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(full),
    );

    final (halfA, halfB) = axis == Axis.horizontal
        ? (
            Rect.fromLTWH(0, 0, size.width / 2, size.height),
            Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height),
          )
        : (
            Rect.fromLTWH(0, 0, size.width, size.height / 2),
            Rect.fromLTWH(0, size.height / 2, size.width, size.height / 2),
          );

    _paintPips(canvas, halfA, first);
    _paintPips(canvas, halfB, second);
    _paintDivider(canvas, size);

    // A hairline inset lifts the bone off the felt without a heavy border.
    canvas.drawRect(
      full.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = TableColors.pip.withValues(alpha: 0.18),
    );
  }

  void _paintBack(Canvas canvas, Size size, Rect full) {
    canvas.drawRect(
      full,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TableColors.backFace, TableColors.backFaceDark],
        ).createShader(full),
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10);

    // Lattice pattern, spaced off the short side so it scales with the tile.
    final step = size.shortestSide / 3.5;
    for (var d = -size.height; d < size.width + size.height; d += step) {
      canvas.drawLine(Offset(d, 0), Offset(d + size.height, size.height), line);
      canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), line);
    }

    canvas.drawRect(
      full.deflate(size.shortestSide * 0.12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = TableColors.gold.withValues(alpha: 0.45),
    );
  }

  void _paintDivider(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = TableColors.pip.withValues(alpha: 0.55);

    final inset = size.shortestSide * 0.14;
    if (axis == Axis.horizontal) {
      final x = size.width / 2;
      canvas.drawLine(Offset(x, inset), Offset(x, size.height - inset), paint);
    } else {
      final y = size.height / 2;
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), paint);
    }
  }

  /// Pip positions on a 3x3 grid, listed as (column, row) in 0..2.
  static const Map<int, List<(int, int)>> _layouts = {
    0: [],
    1: [(1, 1)],
    2: [(0, 0), (2, 2)],
    3: [(0, 0), (1, 1), (2, 2)],
    4: [(0, 0), (2, 0), (0, 2), (2, 2)],
    5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)],
    6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)],
  };

  void _paintPips(Canvas canvas, Rect half, int value) {
    var spots = _layouts[value] ?? const <(int, int)>[];
    if (spots.isEmpty) return;

    // The grid above describes an upright bone. A bone laid along the line is
    // the same bone turned a quarter turn, and its pips turn with it — a six
    // reads as two columns of three upright, three columns of two on its side.
    // Rotating the grid keeps that true instead of redrawing the face.
    if (axis == Axis.horizontal) {
      spots = [for (final (col, row) in spots) (2 - row, col)];
    }

    final side = half.shortestSide;
    final radius = side * 0.093;
    final margin = side * 0.26;

    final left = half.center.dx - (half.width / 2) + margin;
    final top = half.center.dy - (half.height / 2) + margin;
    final spanX = half.width - margin * 2;
    final spanY = half.height - margin * 2;

    final fill = Paint()..color = TableColors.pip;
    final gloss = Paint()..color = Colors.white.withValues(alpha: 0.22);

    for (final (col, row) in spots) {
      final center = Offset(left + spanX * (col / 2), top + spanY * (row / 2));
      canvas.drawCircle(
        center.translate(0, radius * 0.16),
        radius,
        Paint()..color = Colors.black.withValues(alpha: 0.15),
      );
      canvas.drawCircle(center, radius, fill);
      canvas.drawCircle(
        center.translate(-radius * 0.28, -radius * 0.28),
        radius * 0.32,
        gloss,
      );
    }
  }

  @override
  bool shouldRepaint(_DominoPainter old) =>
      old.first != first ||
      old.second != second ||
      old.axis != axis ||
      old.faceDown != faceDown;
}
