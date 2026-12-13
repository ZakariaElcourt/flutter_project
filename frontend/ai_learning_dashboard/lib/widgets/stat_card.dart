import 'package:flutter/material.dart';

import 'studio_surface.dart';

import '../theme/app_theme.dart';

/// Carte statistique réutilisable pour afficher un indicateur clé du dashboard.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.subtitle,
    this.badgeText,
    this.isHorizontal = false,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final String? subtitle;
  final String? badgeText;
  final bool isHorizontal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.semanticColors;

    final badge = StudioIcon(icon, tone: accentColor, size: 36);
    final number = Text(
      value,
      style: textTheme.titleLarge?.copyWith(
        color: colors.navy,
        fontWeight: FontWeight.w800,
        letterSpacing: -.6,
      ),
    );
    final label = Text(
      title,
      style: textTheme.bodySmall?.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
    final extra = subtitle == null
        ? null
        : Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
          );
    return MergeSemantics(
      child: Material(
        color: colors.surface,
        shape: Studio.shape(colors.border),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, box) {
                final horizontal =
                    isHorizontal &&
                    box.maxWidth >= 300 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 16;
                if (horizontal) {
                  return Row(
                    children: [
                      badge,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [label, ?extra],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: number),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        badge,
                        number,
                        if (badgeText != null) Text(badgeText!),
                      ],
                    ),
                    const SizedBox(height: 8),
                    label,
                    ?extra,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
