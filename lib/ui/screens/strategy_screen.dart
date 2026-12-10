import 'package:flutter/material.dart';

import '../../l10n/strategy_content.dart';
import '../../l10n/strings.dart';
import '../theme.dart';

/// How to play well, as opposed to how to play — the rules live on their own
/// screen. Each tip leads with why it works, then what to do about it.
class StrategyScreen extends StatelessWidget {
  const StrategyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = LanguageScope.stringsOf(context);
    final tips = s.strategyTips;

    return Container(
      decoration: const BoxDecoration(gradient: TableColors.feltGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(s.strategy)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 22),
                child: Text(
                  s.strategyIntro,
                  style: TextStyle(
                    color: TableColors.gold.withValues(alpha: 0.9),
                    fontSize: 15,
                    height: 1.5,
                    fontStyle: s.ar ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
              ),
              for (var i = 0; i < tips.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _TipCard(tip: tips[i], number: i + 1),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip, required this.number});

  final StrategyTip tip;
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TableColors.gold.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: TableColors.gold.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: TableColors.feltDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    tip.title,
                    style: const TextStyle(
                      color: TableColors.parchment,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tip.lead,
            style: TextStyle(
              color: TableColors.gold.withValues(alpha: 0.88),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          for (final point in tip.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 7, end: 10),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: TableColors.parchment.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: TextStyle(
                        color: TableColors.parchment.withValues(alpha: 0.86),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
