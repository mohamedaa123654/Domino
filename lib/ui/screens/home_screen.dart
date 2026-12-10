import 'package:flutter/material.dart';

import '../../game/ai_player.dart';
import '../../game/game_engine.dart';
import '../../l10n/strings.dart';
import '../../models/domino_tile.dart';
import '../theme.dart';
import '../widgets/domino_tile_view.dart';
import 'game_screen.dart';
import 'rules_screen.dart';
import 'strategy_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameMode _mode = GameMode.singles;
  AiDifficulty _difficulty = AiDifficulty.medium;
  int _targetScore = 100;

  static const _targets = [50, 100, 150];

  @override
  Widget build(BuildContext context) {
    final s = LanguageScope.stringsOf(context);

    return Container(
      decoration: const BoxDecoration(gradient: TableColors.feltGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              // The menu goes in first so the language toggle stacks above it:
              // the scroll view fills the screen and would otherwise swallow
              // every tap aimed at the toggle.
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 56, 28, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Title(strings: s),
                        const SizedBox(height: 30),
                        _SettingBlock(
                          label: s.tableLabel,
                          child: _Choices<GameMode>(
                            values: GameMode.values,
                            selected: _mode,
                            labelOf: s.modeName,
                            onSelect: (m) => setState(() => _mode = m),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _Blurb(text: s.modeBlurb(_mode)),
                        const SizedBox(height: 20),
                        _SettingBlock(
                          label: s.opponent,
                          child: _Choices<AiDifficulty>(
                            values: AiDifficulty.values,
                            selected: _difficulty,
                            labelOf: s.difficultyName,
                            onSelect: (d) => setState(() => _difficulty = d),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _Blurb(text: s.difficultyBlurb(_difficulty)),
                        const SizedBox(height: 20),
                        _SettingBlock(
                          label: s.matchTo,
                          child: _Choices<int>(
                            values: _targets,
                            selected: _targetScore,
                            labelOf: (t) => '$t',
                            onSelect: (t) => setState(() => _targetScore = t),
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _startGame,
                            child: Text(s.play),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const RulesScreen(),
                                  ),
                                ),
                                child: Text(
                                  s.howToPlay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const StrategyScreen(),
                                  ),
                                ),
                                child: Text(
                                  s.strategy,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Align(
                alignment: AlignmentDirectional.topEnd,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: _LanguageToggle(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startGame() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          mode: _mode,
          difficulty: _difficulty,
          targetScore: _targetScore,
        ),
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final scope = LanguageScope.of(context);
    // A language switcher labels itself in the language it switches to.
    final next = scope.language == AppLanguage.ar
        ? AppLanguage.en
        : AppLanguage.ar;

    return TextButton.icon(
      onPressed: () => scope.setLanguage(next),
      icon: const Icon(Icons.language_rounded, size: 18),
      label: Text(next.endonym),
      style: TextButton.styleFrom(
        foregroundColor: TableColors.parchment,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.strings});

  final Strings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.rotate(
              angle: -0.16,
              child: DominoTileView.fromTile(const DominoTile(6, 6), unit: 38),
            ),
            const SizedBox(width: 14),
            Transform.rotate(
              angle: 0.12,
              child: DominoTileView.fromTile(const DominoTile(3, 5), unit: 38),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          strings.appTitle,
          style: TextStyle(
            color: TableColors.parchment,
            fontSize: strings.ar ? 46 : 44,
            fontWeight: FontWeight.w800,
            letterSpacing: strings.ar ? 2 : 8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.tagline,
          style: TextStyle(
            color: TableColors.gold.withValues(alpha: 0.85),
            fontSize: 13,
            letterSpacing: strings.ar ? 0.5 : 2.2,
          ),
        ),
      ],
    );
  }
}

class _Blurb extends StatelessWidget {
  const _Blurb({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: TableColors.parchment.withValues(alpha: 0.6),
        fontSize: 12.5,
        height: 1.4,
      ),
    );
  }
}

class _SettingBlock extends StatelessWidget {
  const _SettingBlock({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              color: TableColors.parchment.withValues(alpha: 0.5),
              fontSize: 11,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// A row of mutually exclusive chips.
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final value in values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _ChoiceChip(
                label: labelOf(value),
                selected: value == selected,
                onTap: () => onSelect(value),
              ),
            ),
          ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? TableColors.gold.withValues(alpha: 0.9)
                : Colors.black.withValues(alpha: 0.2),
            border: Border.all(
              color: selected
                  ? TableColors.gold
                  : TableColors.parchment.withValues(alpha: 0.2),
              width: 1.4,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? TableColors.feltDark : TableColors.parchment,
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
