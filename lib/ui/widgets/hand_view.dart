import 'package:flutter/material.dart';

import '../../game/game_controller.dart';
import '../../models/domino_tile.dart';
import '../theme.dart';
import 'domino_tile_view.dart';

/// The player's rack. Tiles that have somewhere to go are lit; the rest are
/// dimmed, so the legal moves are visible without counting pips.
class PlayerHand extends StatelessWidget {
  const PlayerHand({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final hand = controller.humanHand;
    final playable = controller.playableTiles;
    final myTurn = controller.isHumanTurn;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (hand.isEmpty) return const SizedBox.shrink();

        // The whole hand is always on screen: the rack never scrolls, so the
        // tiles shrink to share the width between them. Drawing from the
        // boneyard can push a hand past seven, and it still has to fit.
        const sidePadding = 12.0;
        final gap = hand.length > 9 ? 3.0 : 5.0;
        final available =
            constraints.maxWidth - sidePadding * 2 - gap * (hand.length - 1);

        final byWidth = available / hand.length;
        final byHeight = constraints.maxHeight / 2.3;
        final unit = byWidth < byHeight ? byWidth : byHeight;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < hand.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                _HandTile(
                  tile: hand[i],
                  unit: unit,
                  playable: myTurn && playable.contains(hand[i]),
                  selected: controller.pendingTile == hand[i],
                  dimmed: myTurn && !playable.contains(hand[i]),
                  onTap: myTurn ? () => controller.tapTile(hand[i]) : null,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _HandTile extends StatelessWidget {
  const _HandTile({
    required this.tile,
    required this.unit,
    required this.playable,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final DominoTile tile;
  final double unit;
  final bool playable;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      offset: Offset(0, selected ? -0.09 : 0),
      child: Semantics(
        button: true,
        enabled: playable,
        label: 'Domino ${tile.low} ${tile.high}',
        child: GestureDetector(
          onTap: onTap,
          child: DominoTileView.fromTile(
            tile,
            unit: unit,
            highlighted: playable && !selected,
            selected: selected,
            dimmed: dimmed,
          ),
        ),
      ),
    );
  }
}

/// A computer seat's rack, face down, with its name and tile count.
///
/// [axis] is the direction the rack runs: horizontal for the seat across the
/// table, vertical for the seats at either side.
class SeatRack extends StatelessWidget {
  const SeatRack({
    super.key,
    required this.name,
    required this.count,
    required this.axis,
    required this.active,
    this.isPartner = false,
  });

  final String name;
  final int count;
  final Axis axis;
  final bool active;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    final label = _Nameplate(
      name: name,
      count: count,
      active: active,
      isPartner: isPartner,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      // A side rack is only as wide as its column, so its nameplate is
      // stretched to that width and left to ellipsize. Sized to its content it
      // overflows the column and gets clipped at the screen edge.
      crossAxisAlignment: axis == Axis.horizontal
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: axis == Axis.horizontal
          ? [Flexible(child: _tiles()), const SizedBox(height: 4), label]
          : [label, const SizedBox(height: 6), Flexible(child: _tiles())],
    );
  }

  Widget _tiles() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Across the rack the tile is capped by the room available; along it
        // the tiles overlap so a full hand never outgrows the space.
        final across = axis == Axis.horizontal
            ? constraints.maxHeight / 2.2
            : constraints.maxWidth;
        final unit = across.clamp(9.0, axis == Axis.horizontal ? 26.0 : 20.0);
        final step = unit * 0.72 + 3;

        return AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: active ? 1 : 0.82,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < count; i++)
                Transform.translate(
                  offset: axis == Axis.horizontal
                      ? Offset((i - (count - 1) / 2) * step, 0)
                      : Offset(0, (i - (count - 1) / 2) * step),
                  child: DominoTileView(
                    first: 0,
                    second: 0,
                    unit: unit,
                    axis: axis == Axis.horizontal
                        ? Axis.vertical
                        : Axis.horizontal,
                    faceDown: true,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Nameplate extends StatelessWidget {
  const _Nameplate({
    required this.name,
    required this.count,
    required this.active,
    required this.isPartner,
  });

  final String name;
  final int count;
  final bool active;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: active
            ? TableColors.gold.withValues(alpha: 0.2)
            : Colors.black.withValues(alpha: 0.18),
        border: Border.all(
          color: active
              ? TableColors.gold
              : (isPartner
                    ? TableColors.gold.withValues(alpha: 0.35)
                    : TableColors.parchment.withValues(alpha: 0.14)),
          width: active ? 1.4 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? TableColors.gold : TableColors.parchment,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: TextStyle(
              color: TableColors.parchment.withValues(alpha: 0.75),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The boneyard, drawn as a stack with the remaining count on it.
class BoneyardView extends StatelessWidget {
  const BoneyardView({
    super.key,
    required this.remaining,
    required this.canDraw,
    required this.onDraw,
    required this.label,
    required this.emptyLabel,
    required this.drawLabel,
  });

  final int remaining;
  final bool canDraw;
  final VoidCallback onDraw;
  final String label;
  final String emptyLabel;
  final String drawLabel;

  @override
  Widget build(BuildContext context) {
    final empty = remaining == 0;

    return Semantics(
      button: canDraw,
      child: GestureDetector(
        onTap: canDraw ? onDraw : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.black.withValues(alpha: 0.22),
            border: Border.all(
              color: canDraw
                  ? TableColors.gold
                  : TableColors.parchment.withValues(alpha: 0.18),
              width: canDraw ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: empty ? 0.3 : 1,
                child: const DominoTileView(
                  first: 0,
                  second: 0,
                  unit: 15,
                  faceDown: true,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    empty ? emptyLabel : '$remaining',
                    style: TextStyle(
                      color: canDraw ? TableColors.gold : TableColors.parchment,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    canDraw ? drawLabel : label,
                    style: TextStyle(
                      color: TableColors.parchment.withValues(alpha: 0.6),
                      fontSize: 10.5,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
