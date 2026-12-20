import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../widgets/studio_surface.dart';

import '../controllers/module_details_controller.dart';
import '../l10n/l10n.dart';
import '../models/dashboard_models.dart';
import '../models/module_details_models.dart';
import '../services/module_details_repository.dart';
import '../widgets/app_loading_skeleton.dart';
import '../theme/app_theme.dart';

/// Details, history and assessment actions for a single academic module.
class ModuleDetailsScreen extends StatefulWidget {
  const ModuleDetailsScreen({
    super.key,
    required this.repository,
    this.module,
    this.moduleId,
  }) : assert((module == null) != (moduleId == null));

  final ModuleDetailsRepository repository;
  final LearningModule? module;
  final String? moduleId;

  @override
  State<ModuleDetailsScreen> createState() => _ModuleDetailsScreenState();
}

class _ModuleDetailsScreenState extends State<ModuleDetailsScreen> {
  late final ModuleDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ModuleDetailsController(
      repository: widget.repository,
      module: widget.module,
      moduleId: widget.moduleId,
    );
    if (widget.module == null) {
      _controller.loadModule();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addAssessment() async {
    final input = await _showAssessmentForm();
    if (input == null || !mounted) return;

    final success = await _controller.createAssessment(input);
    if (mounted) {
      _showMutationResult(success, context.l10n.assessmentAddedMessage);
    }
  }

  Future<void> _editAssessment(ModuleAssessment assessment) async {
    final input = await _showAssessmentForm(assessment: assessment);
    if (input == null || !mounted) return;

    final success = await _controller.updateAssessment(assessment.id, input);
    if (mounted) {
      _showMutationResult(success, context.l10n.assessmentUpdatedMessage);
    }
  }

  Future<void> _deleteAssessment(ModuleAssessment assessment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.assessmentDeleteConfirmTitle),
        content: Text(
          context.l10n.assessmentDeleteConfirmBody(assessment.title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.semanticColors.danger,
            ),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await _controller.deleteAssessment(assessment.id);
    if (mounted) {
      _showMutationResult(success, context.l10n.assessmentDeletedMessage);
    }
  }

  Future<ModuleAssessmentInput?> _showAssessmentForm({
    ModuleAssessment? assessment,
  }) {
    return showDialog<ModuleAssessmentInput>(
      context: context,
      builder: (context) => _AssessmentFormDialog(assessment: assessment),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.localizedError(message)),
          backgroundColor: isError
              ? context.semanticColors.danger
              : context.semanticColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showMutationResult(bool success, String successMessage) {
    if (!success) {
      _showMessage(
        _controller.errorMessage ?? context.l10n.assessmentOperationFailed,
        isError: true,
      );
      return;
    }

    if (_controller.status == ModuleDetailsStatus.error) {
      _showMessage(
        context.l10n.moduleRefreshAfterOperationFailed,
        isError: true,
      );
      return;
    }

    _showMessage(successMessage);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final module = _controller.module;
        final status = _controller.status;
        return Scaffold(
          backgroundColor: context.semanticColors.background,
          appBar: AppBar(
            title: Text(
              context.l10n.modulesDetailsTitle,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: switch (status) {
            ModuleDetailsStatus.loading => AppLoadingSkeleton(
              label: context.l10n.commonLoading,
            ),
            ModuleDetailsStatus.error => _LoadErrorView(
              message: _controller.errorMessage ?? context.l10n.moduleLoadError,
              onRetry: _controller.loadModule,
            ),
            ModuleDetailsStatus.loaded when module != null =>
              _ModuleDetailsContent(
                module: module,
                onAddAssessment: _addAssessment,
                onEditAssessment: _editAssessment,
                onDeleteAssessment: _deleteAssessment,
                isBusy: _controller.isMutating,
              ),
            ModuleDetailsStatus.loaded => Center(
              child: Text(context.l10n.moduleNotFound),
            ),
          },
          bottomNavigationBar:
              status != ModuleDetailsStatus.loaded || module == null
              ? null
              : Material(
                  color: context.semanticColors.background,
                  child: SafeArea(
                    minimum: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1024),
                        child: Align(
                          heightFactor: 1,
                          alignment: AlignmentDirectional.centerEnd,
                          child: FloatingActionButton.extended(
                            onPressed: _controller.isMutating
                                ? null
                                : _addAssessment,
                            icon: const Icon(Icons.add_rounded),
                            label: Text(context.l10n.assessmentAddButton),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _ModuleDetailsContent extends StatelessWidget {
  const _ModuleDetailsContent({
    required this.module,
    required this.onAddAssessment,
    required this.onEditAssessment,
    required this.onDeleteAssessment,
    required this.isBusy,
  });

  final LearningModule module;
  final VoidCallback onAddAssessment;
  final ValueChanged<ModuleAssessment> onEditAssessment;
  final ValueChanged<ModuleAssessment> onDeleteAssessment;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final statistics = module.statistics;
    final assessments = module.chronologicalAssessments;

    final measures = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AverageCard(average: statistics.average),
        const SizedBox(height: 16),
        _StatisticsGrid(statistics: statistics),
      ],
    );
    final history = <Widget>[
      if (assessments.length > 1) ...[
        _SectionHeading(
          title: context.l10n.moduleDetailsEvolutionTitle,
          subtitle: context.l10n.moduleDetailsEvolutionSubtitle,
        ),
        const SizedBox(height: 12),
        _AssessmentHistoryChart(assessments: assessments),
      ] else if (assessments.length == 1) ...[
        _SectionHeading(
          title: context.l10n.moduleDetailsEvolutionTitle,
          subtitle: context.l10n.moduleDetailsAddAnotherForTrend,
        ),
        const SizedBox(height: 12),
        _SingleAssessmentCard(assessment: assessments.single),
      ] else
        _EmptyAssessmentsCard(onAddAssessment: onAddAssessment),
      const SizedBox(height: 24),
      _SectionHeading(
        title: context.l10n.moduleDetailsHistoryTitle,
        subtitle: context.l10n.moduleDetailsHistorySubtitle,
      ),
      const SizedBox(height: 12),
      if (assessments.isEmpty)
        const _EmptyHistoryMessage()
      else
        for (final assessment in assessments.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _AssessmentListTile(
              assessment: assessment,
              onEdit: isBusy ? null : () => onEditAssessment(assessment),
              onDelete: isBusy ? null : () => onDeleteAssessment(assessment),
            ),
          ),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 860 &&
                MediaQuery.textScalerOf(context).scale(16) < 22;
            final padding = wide ? 28.0 : 18.0;
            return ListView(
              padding: EdgeInsets.fromLTRB(padding, 12, padding, 24),
              children: [
                _ModuleHeader(module: module),
                const SizedBox(height: 18),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 310, child: measures),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: history,
                        ),
                      ),
                    ],
                  )
                else ...[
                  measures,
                  const SizedBox(height: 24),
                  ...history,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ModuleHeader extends StatelessWidget {
  const _ModuleHeader({required this.module});

  final LearningModule module;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.semanticColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StudioIcon(Icons.menu_book_rounded, size: 50),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: context.semanticColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.semanticColors.violetSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      context.l10n.moduleDetailsCoefficient(
                        AcademicFormatters.formatScore(module.coefficient),
                      ),
                      style: TextStyle(
                        color: context.semanticColors.violet,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    module.code,
                    style: TextStyle(
                      color: context.semanticColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AverageCard extends StatelessWidget {
  const _AverageCard({required this.average});

  final double? average;

  @override
  Widget build(BuildContext context) {
    return StudioBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.moduleDetailsAverageTitle,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                average == null
                    ? '--'
                    : AcademicFormatters.formatScore(average!),
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ 20',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatisticsGrid extends StatelessWidget {
  const _StatisticsGrid({required this.statistics});

  final ModuleStatistics statistics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MetricCard(
              width: width,
              label: context.l10n.moduleDetailsBestScore,
              value: _formatOptionalScore(statistics.bestScore),
              icon: Icons.emoji_events_outlined,
              color: context.semanticColors.violet,
            ),
            _MetricCard(
              width: width,
              label: context.l10n.moduleDetailsLastScore,
              value: _formatOptionalScore(statistics.lastScore),
              icon: Icons.grade_outlined,
              color: context.semanticColors.blue,
            ),
            _MetricCard(
              width: width,
              label: context.l10n.commonAssessmentsLabel,
              value: statistics.assessmentsCount.toString(),
              icon: Icons.assignment_outlined,
              color: context.semanticColors.navy,
            ),
          ],
        );
      },
    );
  }

  String _formatOptionalScore(double? score) =>
      score == null ? '--' : '${AcademicFormatters.formatScore(score)} / 20';
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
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

class _AssessmentHistoryChart extends StatelessWidget {
  const _AssessmentHistoryChart({required this.assessments});

  final List<ModuleAssessment> assessments;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 248,
      padding: const EdgeInsets.fromLTRB(12, 16, 18, 12),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (assessments.length - 1).toDouble(),
          minY: 0,
          maxY: 20,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 5,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: context.semanticColors.border, strokeWidth: 1),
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
                reservedSize: 30,
                getTitlesWidget: (value, _) => Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: context.semanticColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: _labelInterval(assessments.length),
                reservedSize: 32,
                getTitlesWidget: (value, _) {
                  final index = value.round();
                  if ((value - index).abs() > 0.01 ||
                      index < 0 ||
                      index >= assessments.length) {
                    return const SizedBox.shrink();
                  }
                  final date = assessments[index].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: context.semanticColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var index = 0; index < assessments.length; index++)
                  FlSpot(
                    index.toDouble(),
                    assessments[index].score.clamp(0, 20),
                  ),
              ],
              isCurved: false,
              barWidth: 3.2,
              isStrokeCapRound: true,
              color: context.semanticColors.blue,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: context.semanticColors.blue.withValues(alpha: 0.08),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => Studio.ink,
              getTooltipItems: (spots) => spots.map((spot) {
                final index = spot.x.round().clamp(0, assessments.length - 1);
                final assessment = assessments[index];
                return LineTooltipItem(
                  '${AcademicFormatters.formatScore(assessment.score)} / 20\n${assessment.title}',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  double _labelInterval(int count) =>
      count > 7 ? (count / 5).ceilToDouble() : 1;
}

class _SingleAssessmentCard extends StatelessWidget {
  const _SingleAssessmentCard({required this.assessment});

  final ModuleAssessment assessment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.show_chart_rounded, color: context.semanticColors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AcademicFormatters.formatShortDate(assessment.date),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.semanticColors.textSecondary),
            ),
          ),
          Text(
            '${AcademicFormatters.formatScore(assessment.score)} / 20',
            style: TextStyle(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAssessmentsCard extends StatelessWidget {
  const _EmptyAssessmentsCard({required this.onAddAssessment});

  final VoidCallback onAddAssessment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assignment_add,
            color: context.semanticColors.blue,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.moduleDetailsEmptyAssessmentsTitle,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.moduleDetailsEmptyAssessmentsSubtitle,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.semanticColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAddAssessment,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.assessmentAddButton),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryMessage extends StatelessWidget {
  const _EmptyHistoryMessage();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text(
        context.l10n.moduleDetailsEmptyHistory,
        style: TextStyle(color: context.semanticColors.textMuted),
      ),
    );
  }
}

class _AssessmentListTile extends StatelessWidget {
  const _AssessmentListTile({
    required this.assessment,
    required this.onEdit,
    required this.onDelete,
  });

  final ModuleAssessment assessment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.semanticColors.infoSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.assignment_outlined,
              color: context.semanticColors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assessment.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.semanticColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AcademicFormatters.formatShortDate(assessment.date),
                  style: TextStyle(
                    color: context.semanticColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${AcademicFormatters.formatScore(assessment.score)} / 20',
            style: TextStyle(
              color: context.semanticColors.blue,
              fontWeight: FontWeight.w800,
            ),
          ),
          PopupMenuButton<_AssessmentAction>(
            tooltip: context.l10n.assessmentActionsTooltip,
            enabled: onEdit != null && onDelete != null,
            onSelected: (action) {
              switch (action) {
                case _AssessmentAction.edit:
                  onEdit?.call();
                case _AssessmentAction.delete:
                  onDelete?.call();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _AssessmentAction.edit,
                child: Text(context.l10n.commonEdit),
              ),
              PopupMenuItem(
                value: _AssessmentAction.delete,
                child: Text(context.l10n.commonDelete),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _AssessmentAction { edit, delete }

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.message, required this.onRetry});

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
              context.l10n.moduleLoadErrorTitle,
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

class _AssessmentFormDialog extends StatefulWidget {
  const _AssessmentFormDialog({this.assessment});

  final ModuleAssessment? assessment;

  @override
  State<_AssessmentFormDialog> createState() => _AssessmentFormDialogState();
}

class _AssessmentFormDialogState extends State<_AssessmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _scoreController;
  late final TextEditingController _durationController;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final assessment = widget.assessment;
    _titleController = TextEditingController(text: assessment?.title ?? '');
    _scoreController = TextEditingController(
      text: assessment == null
          ? ''
          : AcademicFormatters.formatScore(assessment.score),
    );
    _durationController = TextEditingController(
      text: (assessment?.studyDuration ?? 0).toString(),
    );
    _date = assessment?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scoreController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 100),
      lastDate: DateTime(_date.year + 100),
      helpText: context.l10n.assessmentDateLabel,
      cancelText: context.l10n.commonCancel,
      confirmText: context.l10n.commonConfirm,
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final minutes = int.parse(_durationController.text.trim());

    Navigator.of(context).pop(
      ModuleAssessmentInput(
        title: _titleController.text.trim(),
        score: double.parse(_scoreController.text.trim().replaceAll(',', '.')),
        date: _date,
        studyDuration: minutes == widget.assessment?.studyDuration
            ? null
            : minutes,
        notes: widget.assessment?.notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.assessment == null
            ? context.l10n.assessmentAddButton
            : context.l10n.assessmentEditTitle,
        style: TextStyle(
          color: context.semanticColors.navy,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: context.l10n.assessmentTitleShortLabel,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? context.l10n.assessmentTitleRequiredShort
                    : value.trim().length > 200
                    ? context.l10n.assessmentTitleTooLong
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _scoreController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.assessmentScoreOutOf20Label,
                  suffixText: '/ 20',
                ),
                validator: (value) {
                  final score = double.tryParse(
                    value?.trim().replaceAll(',', '.') ?? '',
                  );
                  if (score == null ||
                      !score.isFinite ||
                      score < 0 ||
                      score > 20) {
                    return context.l10n.assessmentScoreRangeFull;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.l10n.assessmentStudyMinutesLabel,
                ),
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? '');
                  return minutes == null || minutes < 0
                      ? context.l10n.assessmentNonNegativeInteger
                      : null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.calendar_today_outlined,
                  color: context.semanticColors.blue,
                ),
                title: Text(context.l10n.commonDate),
                subtitle: Text(AcademicFormatters.formatShortDate(_date)),
                onTap: _pickDate,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            widget.assessment == null
                ? context.l10n.commonAdd
                : context.l10n.commonSave,
          ),
        ),
      ],
    );
  }
}
