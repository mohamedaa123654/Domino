import 'package:flutter/material.dart';

import '../../game/ai_player.dart';
import '../../game/game_controller.dart';
import '../../game/game_engine.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/hand_view.dart';
import 'rules_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.mode,
    required this.difficulty,
    required this.targetScore,
  });

  final GameMode mode;
  final AiDifficulty difficulty;
  final int targetScore;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GameController(
      mode: widget.mode,
      difficulty: widget.difficulty,
      targetScore: widget.targetScore,
    )..newMatch();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = LanguageScope.stringsOf(context);
    final partners = widget.mode == GameMode.partners;

    return Container(
      decoration: const BoxDecoration(gradient: TableColors.feltGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final engine = _controller.engine;
              return Stack(
                children: [
                  Column(
                    children: [
                      _ScoreBar(
                        controller: _controller,
                        strings: s,
                        onMenu: () => _confirmQuit(context, s),
                        onRules: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RulesScreen(),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: partners ? 66 : 74,
                        child: _seatRack(kPartner, Axis.horizontal, s),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            if (partners)
                              SizedBox(
                                width: 66,
                                child: _seatRack(kSeatLeft, Axis.vertical, s),
                              ),
                            Expanded(child: BoardView(controller: _controller)),
                            if (partners)
                              SizedBox(
                                width: 66,
                                child: _seatRack(kSeatRight, Axis.vertical, s),
                              ),
                          ],
                        ),
                      ),
                      _ActionBar(controller: _controller, strings: s),
                      SizedBox(
                        height: 132,
                        child: PlayerHand(controller: _controller),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                  if (engine.phase == GamePhase.roundOver ||
                      engine.phase == GamePhase.matchOver)
                    _RoundOverlay(
                      controller: _controller,
                      strings: s,
                      onNextRound: _controller.nextRound,
                      onRematch: () => _controller.newMatch(),
                      onQuit: () => Navigator.of(context).pop(),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// In singles there is only one opponent, and it sits across the table.
  Widget _seatRack(int seat, Axis axis, Strings s) {
    final engine = _controller.engine;
    final opponentSeat = engine.mode == GameMode.singles ? 1 : seat;

    return SeatRack(
      name: s.seatName(opponentSeat, engine.mode),
      count: _controller.handCountOf(opponentSeat),
      axis: axis,
      active:
          engine.phase == GamePhase.playing &&
          engine.currentPlayer == opponentSeat,
      isPartner: engine.mode == GameMode.partners && seat == kPartner,
    );
  }

  Future<void> _confirmQuit(BuildContext context, Strings s) async {
    final navigator = Navigator.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.leaveTitle),
        content: Text(s.leaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.keepPlaying),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.leave),
          ),
        ],
      ),
    );
    if (leave ?? false) navigator.pop();
  }
}

/// Running match score, round number, and the two navigation affordances.
class _ScoreBar extends StatelessWidget {
  const _ScoreBar({
    required this.controller,
    required this.strings,
    required this.onMenu,
    required this.onRules,
  });

  final GameController controller;
  final Strings strings;
  final VoidCallback onMenu;
  final VoidCallback onRules;

  @override
  Widget build(BuildContext context) {
    final engine = controller.engine;
    final myTeam = engine.teamOf(kHuman);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onMenu,
            icon: const Icon(Icons.close_rounded),
            color: TableColors.parchment,
          ),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: ScorePill(
                        label: strings.teamName(myTeam, engine.mode),
                        score: engine.scores[myTeam],
                        active:
                            engine.phase == GamePhase.playing &&
                            engine.teamOf(engine.currentPlayer) == myTeam,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        strings.toTarget(engine.targetScore),
                        style: TextStyle(
                          color: TableColors.parchment.withValues(alpha: 0.5),
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Flexible(
                      child: ScorePill(
                        label: strings.teamName(1 - myTeam, engine.mode),
                        score: engine.scores[1 - myTeam],
                        active:
                            engine.phase == GamePhase.playing &&
                            engine.teamOf(engine.currentPlayer) != myTeam,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  strings.roundLine(
                    engine.roundNumber,
                    strings.difficultyName(controller.difficulty),
                  ),
                  style: TextStyle(
                    color: TableColors.parchment.withValues(alpha: 0.45),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRules,
            icon: const Icon(Icons.help_outline_rounded),
            color: TableColors.parchment,
          ),
        ],
      ),
    );
  }
}

class ScorePill extends StatelessWidget {
  const ScorePill({
    super.key,
    required this.label,
    required this.score,
    required this.active,
  });

  final String label;
  final int score;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: active
            ? TableColors.gold.withValues(alpha: 0.18)
            : Colors.black.withValues(alpha: 0.18),
        border: Border.all(
          color: active
              ? TableColors.gold
              : TableColors.parchment.withValues(alpha: 0.15),
          width: active ? 1.6 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: TableColors.parchment.withValues(alpha: 0.7),
              fontSize: 10,
              letterSpacing: 0.4,
            ),
          ),
          Text(
            '$score',
            style: const TextStyle(
              color: TableColors.parchment,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Boneyard, turn prompt, and the draw/pass controls.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.controller, required this.strings});

  final GameController controller;
  final Strings strings;

  @override
  Widget build(BuildContext context) {
    final engine = controller.engine;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Row(
        children: [
          // With four seats every tile is dealt, so there is no pile to show.
          if (engine.mode.hasBoneyard) ...[
            BoneyardView(
              remaining: engine.boneyard.length,
              canDraw: controller.canDraw,
              onDraw: controller.drawTile,
              label: strings.boneyard,
              emptyLabel: strings.boneyardEmpty,
              drawLabel: strings.tapToDraw,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              _prompt(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: controller.pendingTile != null
                    ? TableColors.gold
                    : TableColors.parchment.withValues(alpha: 0.8),
                fontSize: 13,
                fontWeight: controller.pendingTile != null
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (controller.pendingTile != null)
            OutlinedButton(
              onPressed: controller.cancelPending,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              child: Text(strings.cancel),
            )
          else if (controller.canPass)
            FilledButton(
              onPressed: controller.passTurn,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              child: Text(strings.pass),
            )
          else
            const SizedBox(width: 72),
        ],
      ),
    );
  }

  String _prompt() {
    final status = controller.effectiveStatus;
    final mode = controller.engine.mode;
    final seatName = status.seat == null
        ? ''
        : strings.seatName(status.seat!, mode);

    return switch (status.message) {
      TableMessage.none => '',
      TableMessage.yourTurn => strings.yourTurn,
      TableMessage.thinking => '$seatName… ${strings.thinking}',
      TableMessage.chooseEnd => strings.chooseEnd,
      TableMessage.mustDraw => strings.noMatchDraw,
      TableMessage.mustPass => strings.noMovesPass,
      TableMessage.youDrew => strings.youDrew('${status.tile}'),
      TableMessage.seatDrew => strings.seatDrew(seatName),
      TableMessage.seatPassed => strings.seatPassed(seatName),
    };
  }
}

/// Covers the table when a round or the match ends.
class _RoundOverlay extends StatelessWidget {
  const _RoundOverlay({
    required this.controller,
    required this.strings,
    required this.onNextRound,
    required this.onRematch,
    required this.onQuit,
  });

  final GameController controller;
  final Strings strings;
  final VoidCallback onNextRound;
  final VoidCallback onRematch;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    final engine = controller.engine;
    final result = engine.lastResult;
    if (result == null) return const SizedBox.shrink();

    final s = strings;
    final mode = engine.mode;
    final myTeam = engine.teamOf(kHuman);
    final matchOver = engine.phase == GamePhase.matchOver;
    final weWon = matchOver
        ? engine.matchWinnerTeam == myTeam
        : result.winnerTeam == myTeam;

    final String title;
    if (matchOver) {
      title = s.matchWon(
        s.teamName(engine.matchWinnerTeam!, mode),
        engine.matchWinnerTeam == myTeam,
      );
    } else {
      title = switch (result.reason) {
        RoundEndReason.domino =>
          result.winnerSeat == kHuman
              ? s.youWentOut
              : s.wentOut(s.seatName(result.winnerSeat!, mode)),
        RoundEndReason.blocked => s.roundBlocked,
        RoundEndReason.drawn => s.roundDrawn,
      };
    }

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.68),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
              constraints: const BoxConstraints(maxWidth: 380),
              decoration: BoxDecoration(
                color: TableColors.feltDark,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: TableColors.gold.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    matchOver
                        ? (weWon
                              ? Icons.emoji_events_rounded
                              : Icons.flag_rounded)
                        : Icons.style_rounded,
                    color: TableColors.gold,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TableColors.parchment,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (result.reason == RoundEndReason.drawn)
                    Text(
                      s.equalPips,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TableColors.gold,
                        fontSize: 15,
                      ),
                    )
                  else
                    Text(
                      s.scored(
                        s.teamName(result.winnerTeam!, mode),
                        result.points,
                        secondPerson:
                            mode == GameMode.singles &&
                            result.winnerTeam == myTeam,
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TableColors.gold,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 16),
                  _PipSummary(result: result, engine: engine, strings: s),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: ScorePill(
                          label: s.teamName(myTeam, mode),
                          score: engine.scores[myTeam],
                          active: weWon,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: ScorePill(
                          label: s.teamName(1 - myTeam, mode),
                          score: engine.scores[1 - myTeam],
                          active: !weWon,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (matchOver) ...[
                    FilledButton(
                      onPressed: onRematch,
                      child: Text(s.playAgain),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: onQuit,
                      child: Text(
                        s.backToMenu,
                        style: const TextStyle(color: TableColors.parchment),
                      ),
                    ),
                  ] else
                    FilledButton(
                      onPressed: onNextRound,
                      child: Text(s.nextRound),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PipSummary extends StatelessWidget {
  const _PipSummary({
    required this.result,
    required this.engine,
    required this.strings,
  });

  final RoundResult result;
  final GameEngine engine;
  final Strings strings;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, int pips) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: TableColors.parchment.withValues(alpha: 0.7),
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            strings.pipsLeft(pips),
            style: const TextStyle(
              color: TableColors.parchment,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (var seat = 0; seat < engine.seatCount; seat++)
            row(
              seat == kHuman
                  ? strings.yourHand
                  : strings.handOf(strings.seatName(seat, engine.mode)),
              result.pipsBySeat[seat],
            ),
        ],
      ),
    );
  }
}
