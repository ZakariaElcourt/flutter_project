import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'studio_surface.dart';

import '../l10n/l10n.dart';
import '../models/dashboard_models.dart';
import '../theme/app_theme.dart';

/// Graphique d'évolution des notes sur 20 basé sur `fl_chart`.
class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.points,
    this.title,
    this.subtitle,
    this.targetScore,
    this.height = 220,
    this.emptyMessage,
  });

  final List<GradePoint> points;
  final String? title;
  final String? subtitle;
  final double? targetScore;
  final double height;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final l10n = context.l10n;
    final effectiveTitle = title ?? l10n.chartDefaultTitle;
    final effectiveSubtitle = subtitle ?? l10n.chartDefaultSubtitle;
    final effectiveEmpty = emptyMessage ?? l10n.chartEmptyMessage;
    final hasPoints = points.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Studio.panel(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const StudioIcon(Icons.show_chart_rounded, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      effectiveTitle,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      effectiveSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (targetScore != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.violetSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flag_rounded, size: 14, color: colors.violet),
                      const SizedBox(width: 4),
                      Text(
                        l10n.chartTargetLabel(
                          AcademicFormatters.formatScore(targetScore!),
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.violet,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (!hasPoints)
            _EmptyChartPlaceholder(height: height, message: effectiveEmpty)
          else
            SizedBox(
              height: height,
              child: LineChart(
                _buildChartData(colors),
                duration: Studio.motion(context),
              ),
            ),
        ],
      ),
    );
  }

  LineChartData _buildChartData(AppSemanticColors colors) {
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].score.clamp(0.0, 20.0)),
    ];

    final maxX = points.length <= 1 ? 1.0 : (points.length - 1).toDouble();
    final step = points.length > 7 ? (points.length / 5).ceilToDouble() : 1.0;

    return LineChartData(
      minX: 0,
      maxX: maxX,
      minY: 0,
      maxY: 20,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 5,
        getDrawingHorizontalLine: (value) => FlLine(
          color: colors.border,
          strokeWidth: 1,
          dashArray: value == 0 ? null : [5, 5],
        ),
      ),
      borderData: FlBorderData(show: false),
      extraLinesData: targetScore == null
          ? const ExtraLinesData()
          : ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: targetScore!.clamp(0.0, 20.0),
                  color: colors.violet.withValues(alpha: 0.45),
                  strokeWidth: 1.5,
                  dashArray: [6, 4],
                ),
              ],
            ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 5,
            reservedSize: 32,
            getTitlesWidget: (value, meta) {
              if (value % 5 != 0) return const SizedBox.shrink();
              return Text(
                value.toInt().toString(),
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: step,
            reservedSize: 28,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if ((value - index).abs() > 0.01 ||
                  index < 0 ||
                  index >= points.length) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  points[index].label,
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => Studio.ink,
          tooltipBorderRadius: BorderRadius.circular(12),
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((spot) {
              final index = spot.x.round().clamp(0, points.length - 1);
              final point = points[index];
              final formattedScore = AcademicFormatters.formatScore(
                point.score,
              );
              final moduleSuffix = point.moduleName != null
                  ? '\n${point.moduleName}'
                  : '';

              return LineTooltipItem(
                '$formattedScore / 20',
                TextStyle(
                  color: Studio.paper,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                children: [
                  TextSpan(
                    text: ' • ${point.label}$moduleSuffix',
                    style: TextStyle(
                      color: Studio.paper.withValues(alpha: .88),
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: false,
          preventCurveOverShooting: true,
          barWidth: 3.2,
          isStrokeCapRound: true,
          gradient: LinearGradient(colors: [colors.blue, colors.violet]),
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 4.2,
                  color: colors.surface,
                  strokeWidth: 2.6,
                  strokeColor:
                      Color.lerp(colors.blue, colors.violet, percent / 100) ??
                      colors.blue,
                ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors.blue.withValues(alpha: 0.14),
                colors.violet.withValues(alpha: 0.08),
                colors.violet.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyChartPlaceholder extends StatelessWidget {
  const _EmptyChartPlaceholder({required this.height, required this.message});

  final double height;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return SizedBox(
      height: height,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.infoSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.show_chart_rounded,
                color: colors.blue,
                size: 28,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
