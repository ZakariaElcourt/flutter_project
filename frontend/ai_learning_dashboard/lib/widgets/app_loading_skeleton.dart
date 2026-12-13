import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Loading placeholders fit narrow screens and announce one status, not each bar.
class AppLoadingSkeleton extends StatelessWidget {
  const AppLoadingSkeleton({super.key, required this.label, this.cards = 3});

  final String label;
  final int cards;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      key: const ValueKey('app-loading-skeleton'),
      label: label,
      container: true,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
          children: [
            Row(
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  color: colors.primary,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var index = 0; index < cards; index++) ...[
              DecoratedBox(
                decoration: Studio.panel(context),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: .55,
                        child: _Bar(color: colors.surfaceContainerHighest),
                      ),
                      const SizedBox(height: 10),
                      _Bar(color: colors.surfaceContainerHighest),
                      const SizedBox(height: 10),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: .72,
                        child: _Bar(color: colors.surfaceContainerHighest),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}
