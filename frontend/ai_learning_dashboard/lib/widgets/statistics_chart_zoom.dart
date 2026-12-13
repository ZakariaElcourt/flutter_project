import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Horizontal chart zoom that leaves the 0–20 scale readable and fixed.
class StatisticsChartZoom extends StatefulWidget {
  const StatisticsChartZoom({super.key, required this.chartBuilder});

  final Widget Function(FlTransformationConfig) chartBuilder;

  @override
  State<StatisticsChartZoom> createState() => _StatisticsChartZoomState();
}

class _StatisticsChartZoomState extends State<StatisticsChartZoom> {
  static const _maximum = 4.0;
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final scale = (_transform.value.getMaxScaleOnAxis() * factor).clamp(
      1.0,
      _maximum,
    );
    _transform.value = Matrix4.diagonal3Values(scale, scale, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final (increase, decrease, reset) = switch (Localizations.localeOf(context)
        .languageCode) {
      'fr' => (
        'Agrandir le graphique',
        'Réduire le graphique',
        'Réinitialiser le zoom',
      ),
      'ar' => (
        'تكبير الرسم البياني',
        'تصغير الرسم البياني',
        'إعادة ضبط التكبير',
      ),
      _ => ('Zoom in on chart', 'Zoom out of chart', 'Reset chart zoom'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<Matrix4>(
          valueListenable: _transform,
          builder: (context, transform, _) {
            final scale = transform.getMaxScaleOnAxis();
            return Wrap(
              alignment: WrapAlignment.end,
              children: [
                IconButton(
                  tooltip: decrease,
                  onPressed: scale > 1.001 ? () => _zoom(1 / 1.5) : null,
                  icon: const Icon(Icons.zoom_out),
                ),
                IconButton(
                  tooltip: increase,
                  onPressed: scale < _maximum - 0.001 ? () => _zoom(1.5) : null,
                  icon: const Icon(Icons.zoom_in),
                ),
                IconButton(
                  tooltip: reset,
                  onPressed: scale > 1.001
                      ? () => _transform.value = Matrix4.identity()
                      : null,
                  icon: const Icon(Icons.restart_alt),
                ),
              ],
            );
          },
        ),
        widget.chartBuilder(
          FlTransformationConfig(
            scaleAxis: FlScaleAxis.horizontal,
            maxScale: _maximum,
            transformationController: _transform,
          ),
        ),
      ],
    );
  }
}
