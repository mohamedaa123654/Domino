import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../theme.dart';
import 'strategy_screen.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = LanguageScope.stringsOf(context);

    return Container(
      decoration: const BoxDecoration(gradient: TableColors.feltGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(s.howToPlay)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              for (final (heading, points) in s.rules)
                Padding(
                  padding: const EdgeInsets.only(bottom: 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.ar ? heading : heading.toUpperCase(),
                        style: TextStyle(
                          color: TableColors.gold,
                          fontSize: s.ar ? 15 : 12,
                          letterSpacing: s.ar ? 0 : 1.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final point in points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  top: 7,
                                  end: 10,
                                ),
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: TableColors.gold.withValues(
                                      alpha: 0.7,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  point,
                                  style: TextStyle(
                                    color: TableColors.parchment.withValues(
                                      alpha: 0.88,
                                    ),
                                    fontSize: 14.5,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              // The rules say what is legal; the guide says what is good. It
              // is worth reaching mid-game, not only from the menu.
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StrategyScreen(),
                  ),
                ),
                child: Text(s.strategy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
