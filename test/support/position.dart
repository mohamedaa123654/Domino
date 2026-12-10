import 'package:domino/game/game_engine.dart';
import 'package:domino/models/domino_tile.dart';

/// In singles the computer sits at seat 1; the alias keeps head-to-head
/// tests from reading as though they were about a four-seat table.
const int kComputer = kSeatRight;

/// Replaces the dealt hands so a specific position can be set up.
///
/// Tests reach past the shuffle deliberately: a rule is far easier to pin down
/// on a hand-built board than on whatever seed 3 happened to deal.
void setPosition(
  GameEngine engine, {
  required List<DominoTile> human,
  required List<DominoTile> ai,
  List<DominoTile> boneyard = const [],
  List<PlacedTile> chain = const [],
  int toMove = kHuman,
}) {
  engine.hands[kHuman]
    ..clear()
    ..addAll(human);
  engine.hands[kComputer]
    ..clear()
    ..addAll(ai);
  engine.boneyard
    ..clear()
    ..addAll(boneyard);
  engine.chain
    ..clear()
    ..addAll(chain);
  engine.currentPlayer = toMove;
  engine.phase = GamePhase.playing;
}
