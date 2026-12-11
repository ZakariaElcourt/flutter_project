import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/dashboard_models.dart';
import '../models/statistics_models.dart';
import '../services/statistics_csv.dart';
import '../services/statistics_pdf.dart';
import '../services/statistics_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/date_range_filter.dart';
import '../widgets/statistics_chart_zoom.dart';

/// Backend-driven academic statistics with period and module filters.
String _periodLabel(BuildContext context, StatisticsPeriod period) {
  return switch (period) {
    StatisticsPeriod.last7Days => context.l10n.statisticsPeriod7d,
    StatisticsPeriod.last30Days => context.l10n.statisticsPeriod30d,
    StatisticsPeriod.last3Months => context.l10n.statisticsPeriod3m,
    StatisticsPeriod.all => context.l10n.statisticsPeriodAll,
  };
}

enum _StatisticsExport { gradesCsv, modulesCsv, pdf }

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    required this.repository,
    this.currentNavIndex = 3,
    this.onNavIndexChanged,
    this.refreshToken = 0,
  });

  final StatisticsRepository repository;
  final int currentNavIndex;
  final ValueChanged<int>? onNavIndexChanged;
  final int refreshToken;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  StatisticsPeriod _period = StatisticsPeriod.last30Days;
  String? _moduleId;
  DateTimeRange? _dateRange;
  StatisticsSnapshot? _snapshot;
  String? _errorMessage;
  bool _isLoading = true;
  int _requestId = 0;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  @override
  void didUpdateWidget(covariant StatisticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) {
      _loadStatistics();
    }
  }

  Future<void> _loadStatistics() async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchStatistics(
        period: _period,
        moduleId: _moduleId,
        startDate: _dateRange?.start,
        endDate: _dateRange?.end,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() => _snapshot = result);
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _selectPeriod(StatisticsPeriod period) {
    if (period == _period && _dateRange == null) return;
    setState(() {
      _period = period;
      _dateRange = null;
    });
    _loadStatistics();
  }

  Future<void> _export(_StatisticsExport type) async {
    final data = _snapshot;
    if (data == null || _isExporting) return;
    setState(() => _isExporting = true);
    final labels = context.l10n;
    final isPdf = type == _StatisticsExport.pdf;
    final range = _dateRange;
    final periodLabel = range == null
        ? _periodLabel(context, _period)
        : dateRangeLabel(context, range);
    try {
      final saved = await switch (type) {
        _StatisticsExport.gradesCsv => saveStatisticsCsv(
          StatisticsCsv.grades,
          data,
          labels,
        ),
        _StatisticsExport.modulesCsv => saveStatisticsCsv(
          StatisticsCsv.modules,
          data,
          labels,
        ),
        _StatisticsExport.pdf => saveStatisticsPdf(data, labels, periodLabel),
      };
      if (mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isPdf ? labels.statisticsPdfSaved : labels.csvSaved),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isPdf ? labels.statisticsPdfError : labels.csvError),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _selectModule(String? moduleId) {
    if (moduleId == _moduleId) return;
    setState(() => _moduleId = moduleId);
    _loadStatistics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.semanticColors.background,
      appBar: AppBar(
        actions: [
          PopupMenuButton<_StatisticsExport>(
            tooltip: context.l10n.statisticsExport,
            icon: const Icon(Icons.file_download_outlined),
            enabled:
                !_isLoading &&
                !_isExporting &&
                _errorMessage == null &&
                _snapshot != null,
            onSelected: _export,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _StatisticsExport.gradesCsv,
                child: Text(context.l10n.csvGrades),
              ),
              PopupMenuItem(
                value: _StatisticsExport.modulesCsv,
                child: Text(context.l10n.csvStatistics),
              ),
              PopupMenuItem(
                value: _StatisticsExport.pdf,
                child: Text(context.l10n.statisticsPdfExport),
              ),
            ],
          ),
          DateRangeFilter(
            range: _dateRange,
            onChanged: (range) {
              setState(() => _dateRange = range);
              _loadStatistics();
            },
          ),
        ],
        title: Text(
          context.l10n.statisticsTitle,
          style: TextStyle(
            color: context.semanticColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      bottomNavigationBar: widget.onNavIndexChanged == null
          ? null
          : AppBottomNav(
              currentIndex: widget.currentNavIndex,
              onDestinationSelected: widget.onNavIndexChanged!,
            ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: context.semanticColors.blue,
              ),
            )
          : _errorMessage != null
          ? _StatisticsErrorView(
              message: _errorMessage!,
              onRetry: _loadStatistics,
            )
          : _snapshot == null
          ? _StatisticsErrorView(
              message: context.l10n.statisticsNoResponse,
              onRetry: _loadStatistics,
            )
          : _StatisticsContent(
              snapshot: _snapshot!,
              period: _period,
              dateRange: _dateRange,
              selectedModuleId: _moduleId,
              onPeriodChanged: _selectPeriod,
              onModuleChanged: _selectModule,
              onRefresh: _loadStatistics,
            ),
    );
  }
}

class _StatisticsContent extends StatelessWidget {
  const _StatisticsContent({
    required this.snapshot,
    required this.period,
    required this.dateRange,
    required this.selectedModuleId,
    required this.onPeriodChanged,
    required this.onModuleChanged,
    required this.onRefresh,
  });

  final StatisticsSnapshot snapshot;
  final StatisticsPeriod period;
  final DateTimeRange? dateRange;
  final String? selectedModuleId;
  final ValueChanged<StatisticsPeriod> onPeriodChanged;
  final ValueChanged<String?> onModuleChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: context.semanticColors.blue,
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            children: [
              _PeriodFilter(
                selectedPeriod: dateRange == null ? period : null,
                onChanged: onPeriodChanged,
              ),
              if (dateRange case final range?)
                Text(dateRangeLabel(context, range)),
              const SizedBox(height: 14),
              _ModuleFilter(
                modules: snapshot.availableModules,
                selectedModuleId: selectedModuleId,
                onChanged: onModuleChanged,
              ),
              const SizedBox(height: 20),
              _StatisticsCounts(snapshot: snapshot),
              const SizedBox(height: 14),
              if (snapshot.isEmpty)
                const _EmptyStatisticsState()
              else if (snapshot.hasNoActivity)
                const _NoActivityNotice(),
              const SizedBox(height: 14),
              _OverallAverageCard(average: snapshot.overallAverage),
              const SizedBox(height: 20),
              _SectionHeading(
                title: context.l10n.statisticsGradesProgress,
                subtitle: dateRange == null
                    ? _periodLabel(context, period)
                    : dateRangeLabel(context, dateRange!),
              ),
              const SizedBox(height: 12),
              _GradeProgressCard(points: snapshot.gradeHistory),
              const SizedBox(height: 22),
              _SectionHeading(
                title: context.l10n.statisticsAveragesByModule,
                subtitle: context.l10n.statisticsModuleComparisonSubtitle,
              ),
              const SizedBox(height: 12),
              _ModuleComparisonCard(modules: snapshot.moduleAverages),
              const SizedBox(height: 22),
              _StudyTimeCard(totalMinutes: snapshot.totalStudyMinutes),
              const SizedBox(height: 22),
              _SectionHeading(
                title: context.l10n.statisticsModuleIndicators,
                subtitle: context.l10n.statisticsModuleIndicatorsSubtitle,
              ),
              const SizedBox(height: 12),
              _ModuleStatisticsSection(modules: snapshot.modules),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatisticsCounts extends StatelessWidget {
  const _StatisticsCounts({required this.snapshot});

  final StatisticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cards = [
      _CountCard(
        label: l10n.dashboardModulesCount,
        value: snapshot.totalModules,
        icon: Icons.school_outlined,
      ),
      _CountCard(
        label: l10n.commonAssessmentsLabel,
        value: snapshot.totalAssessments,
        icon: Icons.assignment_outlined,
      ),
      _CountCard(
        label: l10n.commonSessionsLabel,
        value: snapshot.totalStudySessions,
        icon: Icons.schedule_outlined,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = constraints.maxWidth / scale < 290 ? 1 : 3;
        const gap = 8.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final IconData icon;

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 19, color: context.semanticColors.blue),
          ),
          const SizedBox(height: 7),
          Text(
            NumberFormat.decimalPattern(context.l10n.localeName).format(value),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.semanticColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodFilter extends StatelessWidget {
  const _PeriodFilter({required this.selectedPeriod, required this.onChanged});

  final StatisticsPeriod? selectedPeriod;
  final ValueChanged<StatisticsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilterLabel(context.l10n.statisticsPeriodLabel),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final period in StatisticsPeriod.values)
              ChoiceChip(
                label: Text(_periodLabel(context, period)),
                selected: period == selectedPeriod,
                selectedColor: context.semanticColors.infoSoft,
                labelStyle: TextStyle(
                  color: period == selectedPeriod
                      ? context.semanticColors.blue
                      : context.semanticColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(
                  color: period == selectedPeriod
                      ? context.semanticColors.blue.withValues(alpha: 0.35)
                      : context.semanticColors.border,
                ),
                onSelected: (_) => onChanged(period),
              ),
          ],
        ),
      ],
    );
  }
}

class _ModuleFilter extends StatelessWidget {
  const _ModuleFilter({
    required this.modules,
    required this.selectedModuleId,
    required this.onChanged,
  });

  final List<StatisticsModuleOption> modules;
  final String? selectedModuleId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilterLabel(context.l10n.commonModuleLabel),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: selectedModuleId,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: context.semanticColors.surface,
            prefixIcon: const Icon(Icons.menu_book_outlined),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.semanticColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: context.semanticColors.blue,
                width: 1.5,
              ),
            ),
          ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(context.l10n.commonAllModules),
            ),
            for (final module in modules)
              DropdownMenuItem<String?>(
                value: module.id,
                child: Text(
                  module.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: modules.isEmpty ? null : onChanged,
        ),
      ],
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: context.semanticColors.navy,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _OverallAverageCard extends StatelessWidget {
  const _OverallAverageCard({required this.average});

  final double? average;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.semanticColors.navy,
            context.semanticColors.blue,
            context.semanticColors.violet,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.insights_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.dashboardOverallAverage,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      average == null
                          ? '--'
                          : AcademicFormatters.formatScore(average!),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '/ 20',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.semanticColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.semanticColors.textMuted),
        ),
      ],
    );
  }
}

class _GradeProgressCard extends StatefulWidget {
  const _GradeProgressCard({required this.points});

  final List<StatisticsGradePoint> points;

  @override
  State<_GradeProgressCard> createState() => _GradeProgressCardState();
}

class _GradeProgressCardState extends State<_GradeProgressCard> {
  final Set<int> _hiddenModules = {};

  DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);

  Color _seriesColor(BuildContext context, int index) {
    if (index == 0) return context.semanticColors.blue;
    final lightness = Theme.of(context).brightness == Brightness.dark
        ? 0.69
        : 0.41;
    return HSLColor.fromAHSL(
      1,
      (index * 137.5) % 360,
      0.67,
      lightness,
    ).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) {
      return _ChartEmptyCard(
        message: context.l10n.statisticsNoGrades,
        icon: Icons.show_chart_rounded,
      );
    }
    if (points.length == 1) return _SingleGradeCard(point: points.single);

    final grouped = <int, List<StatisticsGradePoint>>{};
    for (final point in points) {
      (grouped[point.moduleId] ??= []).add(point);
    }
    final groups = grouped.entries.toList();
    final series = [
      for (final (index, group) in groups.indexed)
        if (!_hiddenModules.contains(group.key))
          (points: group.value, color: _seriesColor(context, index)),
    ];
    final chronological = [...points]..sort((a, b) => a.date.compareTo(b.date));
    final firstDate = _day(chronological.first.date);
    final lastDay = _day(chronological.last.date).difference(firstDate).inDays;
    final locale = context.l10n.localeName;
    final shortDate = DateFormat.Md(locale);
    final tooltipDate = DateFormat.yMd(locale);
    final score = NumberFormat.decimalPattern(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (groups.length > 1)
          Wrap(
            spacing: 8,
            children: [
              for (final (index, group) in groups.indexed)
                FilterChip(
                  key: ValueKey(group.key),
                  label: Text(group.value.first.moduleName),
                  avatar: Icon(
                    Icons.circle,
                    size: 12,
                    color: _seriesColor(context, index),
                  ),
                  selected: !_hiddenModules.contains(group.key),
                  onSelected: (visible) => setState(() {
                    if (visible) {
                      _hiddenModules.remove(group.key);
                    } else {
                      _hiddenModules.add(group.key);
                    }
                  }),
                ),
            ],
          ),
        if (series.isEmpty)
          _ChartEmptyCard(
            message: context.l10n.statisticsSelectSeries,
            icon: Icons.show_chart_rounded,
          )
        else
          StatisticsChartZoom(
            key: ValueKey((firstDate, lastDay, widget.points.length)),
            chartBuilder: (zoom) => Container(
              height: 248,
              padding: const EdgeInsets.fromLTRB(12, 16, 18, 12),
              decoration: _chartDecoration(context),
              child: LineChart(
                transformationConfig: zoom,
                duration: Duration.zero,
                LineChartData(
                  minX: 0,
                  maxX: lastDay == 0 ? 1 : lastDay.toDouble(),
                  minY: 0,
                  maxY: 20,
                  gridData: const FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 5,
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        reservedSize: 28,
                        getTitlesWidget: (value, _) =>
                            Text(score.format(value)),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: lastDay > 5
                            ? (lastDay / 5).ceilToDouble()
                            : 1,
                        getTitlesWidget: (value, _) => value > lastDay
                            ? const SizedBox.shrink()
                            : Text(
                                shortDate.format(
                                  firstDate.add(Duration(days: value.round())),
                                ),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    for (final group in series)
                      LineChartBarData(
                        spots: [
                          for (final point in group.points)
                            FlSpot(
                              _day(point.date)
                                  .difference(firstDate)
                                  .inDays
                                  .toDouble(),
                              point.score,
                            ),
                        ],
                        barWidth: 3,
                        color: group.color,
                        dotData: const FlDotData(show: true),
                      ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => spots.map((spot) {
                        final point =
                            series[spot.barIndex].points[spot.spotIndex];
                        return LineTooltipItem(
                          '${point.moduleName}\n${score.format(point.score)} / 20 · ${tooltipDate.format(point.date)}',
                          const TextStyle(color: Colors.white, fontSize: 11),
                          textDirection: Directionality.of(context),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ModuleComparisonCard extends StatefulWidget {
  const _ModuleComparisonCard({required this.modules});

  final List<ModuleAverage> modules;

  @override
  State<_ModuleComparisonCard> createState() => _ModuleComparisonCardState();
}

class _ModuleComparisonCardState extends State<_ModuleComparisonCard> {
  final Set<String> _excludedModuleIds = {};

  @override
  Widget build(BuildContext context) {
    final modules = widget.modules;
    if (modules.isEmpty) {
      return _ChartEmptyCard(
        message: context.l10n.statisticsNoModuleAverage,
        icon: Icons.bar_chart_rounded,
      );
    }

    final visible = modules
        .where((module) => !_excludedModuleIds.contains(module.moduleId))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (modules.length > 1) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final module in modules)
                FilterChip(
                  label: Text(module.moduleName),
                  selected: !_excludedModuleIds.contains(module.moduleId),
                  onSelected: (included) => setState(() {
                    if (included) {
                      _excludedModuleIds.remove(module.moduleId);
                    } else {
                      _excludedModuleIds.add(module.moduleId);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (visible.isEmpty)
          _ChartEmptyCard(
            message: context.l10n.statisticsCompareSelect,
            icon: Icons.bar_chart_rounded,
          )
        else
          _buildChart(context, visible),
      ],
    );
  }

  Widget _buildChart(BuildContext context, List<ModuleAverage> modules) {
    final score = NumberFormat.decimalPattern(context.l10n.localeName);
    return Container(
      height: 270,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: _chartDecoration(context),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = constraints.maxWidth < modules.length * 64
              ? modules.length * 64.0
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: BarChart(
                BarChartData(
                  maxY: 20,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 5,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: context.semanticColors.border,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        reservedSize: 28,
                        getTitlesWidget: (value, _) => Text(
                          score.format(value),
                          style: TextStyle(
                            color: context.semanticColors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (value, _) {
                          final index = value.toInt();
                          if (value != index ||
                              index < 0 ||
                              index >= modules.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              width: 60,
                              child: Text(
                                _shorten(modules[index].moduleName),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: context.semanticColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var index = 0; index < modules.length; index++)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: modules[index].average,
                            width: 18,
                            color: index.isEven
                                ? context.semanticColors.blue
                                : context.semanticColors.violet,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                  ],
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => context.semanticColors.navy,
                      getTooltipItem: (group, _, rod, _) {
                        final module = modules[group.x];
                        return BarTooltipItem(
                          '${module.moduleName}\n${score.format(rod.toY)} / 20',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                          textDirection: Directionality.of(context),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _shorten(String name) =>
      name.length > 12 ? '${name.substring(0, 11)}…' : name;
}

class _StudyTimeCard extends StatelessWidget {
  const _StudyTimeCard({required this.totalMinutes});

  final int totalMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.semanticColors.violetSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.timer_outlined,
              color: context.semanticColors.violet,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.statisticsTotalStudyTime,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.semanticColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AcademicFormatters.formatDuration(totalMinutes),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: context.semanticColors.navy,
                    fontWeight: FontWeight.w800,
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

class _ModuleStatisticsSection extends StatelessWidget {
  const _ModuleStatisticsSection({required this.modules});

  final List<StatisticsModuleSummary> modules;

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) {
      return _ChartEmptyCard(
        message: context.l10n.statisticsNoModuleStats,
        icon: Icons.menu_book_outlined,
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < modules.length; index++) ...[
            if (index > 0) const Divider(height: 20),
            _ModuleStatisticsRow(module: modules[index]),
          ],
        ],
      ),
    );
  }
}

class _ModuleStatisticsRow extends StatelessWidget {
  const _ModuleStatisticsRow({required this.module});

  final StatisticsModuleSummary module;

  @override
  Widget build(BuildContext context) {
    final average = module.average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 18,
              color: context.semanticColors.blue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${module.name} · ${module.code}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.semanticColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              average == null
                  ? '-- / 20'
                  : '${AcademicFormatters.formatScore(average)} / 20',
              style: TextStyle(
                color: context.semanticColors.violet,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          context.l10n.statisticsModuleRow(
            module.assessmentCount,
            module.studySessionCount,
            AcademicFormatters.formatDuration(module.totalStudyDuration),
          ),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.semanticColors.textMuted),
        ),
      ],
    );
  }
}

class _SingleGradeCard extends StatelessWidget {
  const _SingleGradeCard({required this.point});

  final StatisticsGradePoint point;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _chartDecoration(context),
      child: Row(
        children: [
          Icon(Icons.looks_one_outlined, color: context.semanticColors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.statisticsSingleGrade,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.semanticColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${point.title} · ${AcademicFormatters.formatShortDate(point.date)}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.semanticColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            '${AcademicFormatters.formatScore(point.score)} / 20',
            style: TextStyle(
              color: context.semanticColors.blue,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoActivityNotice extends StatelessWidget {
  const _NoActivityNotice();

  @override
  Widget build(BuildContext context) {
    return _ChartEmptyCard(
      message: context.l10n.statisticsNoActivity,
      icon: Icons.query_stats_rounded,
    );
  }
}

class _ChartEmptyCard extends StatelessWidget {
  const _ChartEmptyCard({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(18),
      decoration: _chartDecoration(context),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 30, color: context.semanticColors.textMuted),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.semanticColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _chartDecoration(BuildContext context) => BoxDecoration(
  color: context.semanticColors.surface,
  border: Border.all(color: context.semanticColors.border),
  borderRadius: BorderRadius.circular(20),
  boxShadow: AppTheme.shadowFor(context),
);

class _EmptyStatisticsState extends StatelessWidget {
  const _EmptyStatisticsState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 18),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: context.semanticColors.infoSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.query_stats_rounded,
              color: context.semanticColors.blue,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.l10n.statisticsEmptyTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.statisticsEmptyDescription,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.semanticColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatisticsErrorView extends StatelessWidget {
  const _StatisticsErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: context.semanticColors.danger,
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.statisticsLoadErrorTitle,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(context.localizedError(message), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
