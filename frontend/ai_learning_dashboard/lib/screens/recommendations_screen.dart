import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/recommendations_controller.dart';
import '../l10n/l10n.dart';
import '../models/api/recommendation_model.dart';
import '../models/dashboard_models.dart';
import '../models/module_models.dart';
import '../models/recommendation_models.dart';
import '../screens/module_details_screen.dart';
import '../services/module_details_repository.dart';
import '../services/modules_repository.dart';
import '../services/recommendations_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/date_range_filter.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({
    super.key,
    required this.repository,
    required this.modulesRepository,
    required this.moduleDetailsRepository,
    this.currentNavIndex = 4,
    this.showBottomNavigationBar = true,
    this.onNavIndexChanged,
  });

  final RecommendationsRepository repository;
  final ModulesRepository modulesRepository;
  final ModuleDetailsRepository moduleDetailsRepository;
  final int currentNavIndex;
  final bool showBottomNavigationBar;
  final ValueChanged<int>? onNavIndexChanged;

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  late final RecommendationsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RecommendationsController(
      repository: widget.repository,
      modulesRepository: widget.modulesRepository,
    )..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openModuleDetails(RecommendationModel recommendation) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ModuleDetailsScreen(
          moduleId: recommendation.id.toString(),
          repository: widget.moduleDetailsRepository,
        ),
      ),
    );
    if (mounted) await _controller.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.semanticColors.background,
      appBar: AppBar(
        actions: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => DateRangeFilter(
              range: _controller.dateRange,
              onChanged: _controller.selectDateRange,
            ),
          ),
        ],
        title: Text(
          context.l10n.recommendationsTitle,
          style: TextStyle(
            color: context.semanticColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      bottomNavigationBar:
          !widget.showBottomNavigationBar || widget.onNavIndexChanged == null
          ? null
          : AppBottomNav(
              currentIndex: widget.currentNavIndex,
              onDestinationSelected: widget.onNavIndexChanged!,
            ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return switch (_controller.status) {
            RecommendationsStatus.loading => Center(
              child: CircularProgressIndicator(
                color: context.semanticColors.blue,
              ),
            ),
            RecommendationsStatus.error => _RecommendationsErrorView(
              message:
                  _controller.errorMessage ??
                  context.l10n.commonUnexpectedError,
              onRetry: () => _controller.load(reloadModules: true),
            ),
            RecommendationsStatus.loaded || RecommendationsStatus.empty =>
              _controller.snapshot == null
                  ? _RecommendationsErrorView(
                      message: context.l10n.statisticsNoResponse,
                      onRetry: () => _controller.load(reloadModules: true),
                    )
                  : _RecommendationsContent(
                      snapshot: _controller.snapshot!,
                      dateRange: _controller.dateRange,
                      modules: _controller.modules,
                      selectedModuleId: _controller.selectedModuleId,
                      modulesErrorMessage: _controller.modulesErrorMessage,
                      onRefresh: () => _controller.load(reloadModules: true),
                      onModuleChanged: _controller.selectModule,
                      onRetryModules: () =>
                          _controller.load(reloadModules: true),
                      onViewModule: _openModuleDetails,
                    ),
          };
        },
      ),
    );
  }
}

class _RecommendationsContent extends StatelessWidget {
  const _RecommendationsContent({
    required this.snapshot,
    required this.dateRange,
    required this.modules,
    required this.selectedModuleId,
    required this.modulesErrorMessage,
    required this.onRefresh,
    required this.onModuleChanged,
    required this.onRetryModules,
    required this.onViewModule,
  });

  final RecommendationsSnapshot snapshot;
  final DateTimeRange? dateRange;
  final List<AcademicModule> modules;
  final String? selectedModuleId;
  final String? modulesErrorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<String?> onModuleChanged;
  final VoidCallback onRetryModules;
  final ValueChanged<RecommendationModel> onViewModule;

  @override
  Widget build(BuildContext context) {
    final summary = snapshot.summary;
    return RefreshIndicator(
      color: context.semanticColors.blue,
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              const _ExplanationCard(),
              if (dateRange case final range?) ...[
                const SizedBox(height: 12),
                Text(dateRangeLabel(context, range)),
              ],
              const SizedBox(height: 14),
              _ModuleFilter(
                modules: modules,
                selectedModuleId: selectedModuleId,
                onChanged: onModuleChanged,
              ),
              if (modulesErrorMessage != null) ...[
                const SizedBox(height: 8),
                _ModulesLoadError(
                  message: modulesErrorMessage!,
                  onRetry: onRetryModules,
                ),
              ],
              const SizedBox(height: 14),
              _RecommendationsSummaryCard(summary: summary),
              const SizedBox(height: 20),
              if (snapshot.isEmpty)
                _EmptyRecommendationsState(
                  hasModules: selectedModuleId != null || modules.isNotEmpty
                      ? true
                      : modulesErrorMessage == null
                      ? false
                      : null,
                )
              else
                for (final recommendation in snapshot.recommendations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _RecommendationCard(
                      recommendation: recommendation,
                      onViewModule: () => onViewModule(recommendation),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.semanticColors.blue.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: context.semanticColors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.semanticColors.blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.l10n.recommendationsRulesBadge,
                    style: TextStyle(
                      color: context.semanticColors.blue,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  context.l10n.recommendationsExplanation,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.semanticColors.navy,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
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

class _ModuleFilter extends StatelessWidget {
  const _ModuleFilter({
    required this.modules,
    required this.selectedModuleId,
    required this.onChanged,
  });

  final List<AcademicModule> modules;
  final String? selectedModuleId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.commonFilterByModule,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: context.semanticColors.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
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

class _RecommendationsSummaryCard extends StatelessWidget {
  const _RecommendationsSummaryCard({required this.summary});

  final RecommendationSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.recommendationsCount(summary.totalRecommendations),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PriorityCount(
                label: context.l10n.recommendationsPriorityHighShort,
                count: summary.highPriorityCount,
                color: context.semanticColors.danger,
                background: context.semanticColors.dangerSoft,
              ),
              _PriorityCount(
                label: context.l10n.recommendationsPriorityMediumShort,
                count: summary.mediumPriorityCount,
                color: context.semanticColors.warning,
                background: context.semanticColors.warningSoft,
              ),
              _PriorityCount(
                label: context.l10n.recommendationsPriorityLowShort,
                count: summary.lowPriorityCount,
                color: context.semanticColors.success,
                background: context.semanticColors.successSoft,
              ),
              _PriorityCount(
                label: context.l10n.recommendationsPriorityInfoShort,
                count: summary.infoCount,
                color: context.semanticColors.blue,
                background: context.semanticColors.infoSoft,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriorityCount extends StatelessWidget {
  const _PriorityCount({
    required this.label,
    required this.count,
    required this.color,
    required this.background,
  });

  final String label;
  final int count;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label · $count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

({String title, String message, List<String> reasons}) _recommendationCopy(
  BuildContext context,
  RecommendationModel recommendation,
) {
  final l10n = context.l10n;
  if (l10n.localeName == 'fr') {
    return (
      title: recommendation.title,
      message: recommendation.message,
      reasons: recommendation.reasons,
    );
  }
  final (title, message) = switch (recommendation.category) {
    RecommendationCategory.performance => (
      l10n.recommendationTitlePerformance,
      l10n.recommendationActionPerformance,
    ),
    RecommendationCategory.decline => (
      l10n.recommendationTitleDecline,
      l10n.recommendationActionDecline,
    ),
    RecommendationCategory.progress => (
      l10n.recommendationTitleProgress,
      l10n.recommendationActionProgress,
    ),
    RecommendationCategory.insufficientData =>
      recommendation.average == null
          ? (
              l10n.recommendationTitleNoGrades,
              l10n.recommendationActionNoGrades,
            )
          : (
              l10n.recommendationTitleOneGrade,
              l10n.recommendationActionOneGrade,
            ),
  };
  final numbers = NumberFormat('0.00', l10n.localeName);
  final score = recommendation.average == null
      ? ''
      : numbers.format(recommendation.average);
  final decline = recommendation.trend == null
      ? ''
      : numbers.format(recommendation.trend!.abs());
  final reasons = [
    for (final code in recommendation.reasonCodes)
      switch (code) {
        'NO_GRADES' => l10n.recommendationReasonNoGrades,
        'ONE_GRADE' => l10n.recommendationReasonOneGrade,
        'BELOW_TEN' ||
        'BELOW_TWELVE' => l10n.recommendationReasonBelowTwelve(score),
        'DECLINE' => l10n.recommendationReasonDecline(decline),
        'PROGRESS' => l10n.recommendationReasonProgress(score),
        _ => '',
      },
  ].where((reason) => reason.isNotEmpty).toList();
  return (title: title, message: message, reasons: reasons);
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.onViewModule,
  });

  final RecommendationModel recommendation;
  final VoidCallback onViewModule;

  @override
  Widget build(BuildContext context) {
    final style = _PriorityStyle.fromPriority(context, recommendation.priority);
    final copy = _recommendationCopy(context, recommendation);
    final metrics = <Widget>[
      if (recommendation.average case final average?)
        _RecommendationMetric(
          icon: Icons.grade_outlined,
          label: context.l10n.recommendationsAverageMetric(
            AcademicFormatters.formatScore(average),
          ),
        ),
      if (recommendation.trend case final trend?)
        _RecommendationMetric(
          icon: Icons.trending_up_rounded,
          label: context.l10n.recommendationsTrendMetric(
            AcademicFormatters.formatDelta(trend),
          ),
        ),
    ];

    return Container(
      decoration: Studio.panel(context, accent: style.color),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: style.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RecommendationHeader(
                        module: recommendation.moduleName,
                        style: style,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            copy.title,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: context.semanticColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          _CategoryBadge(
                            label: _categoryLabel(
                              context,
                              recommendation.category,
                            ),
                          ),
                        ],
                      ),
                      if (metrics.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, runSpacing: 8, children: metrics),
                      ],
                      if (copy.reasons.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _ReasonsBlock(reasons: copy.reasons),
                      ],
                      const SizedBox(height: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: style.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: _RecommendationTextBlock(
                            title: context.l10n.recommendationsActionTitle,
                            text: copy.message,
                            icon: Icons.tips_and_updates_outlined,
                            color: style.color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.l10n.recommendationsGeneratedAt(
                          AcademicFormatters.formatShortDate(
                            recommendation.generatedAt.toLocal(),
                          ),
                        ),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.semanticColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton.icon(
                          onPressed: onViewModule,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(context.l10n.recommendationsViewModule),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationHeader extends StatelessWidget {
  const _RecommendationHeader({required this.module, required this.style});

  final String module;
  final _PriorityStyle style;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(module, style: Theme.of(context).textTheme.titleMedium),
    );
    final badge = _PriorityBadge(style: style);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final width = MediaQuery.sizeOf(context).width.clamp(0.0, 960.0);
    if ((width - 72) / scale < 300) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 6), badge],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        const SizedBox(width: 12),
        badge,
      ],
    );
  }
}

class _RecommendationMetric extends StatelessWidget {
  const _RecommendationMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: context.semanticColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.semanticColors.blue),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: context.semanticColors.navy,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasonsBlock extends StatelessWidget {
  const _ReasonsBlock({required this.reasons});

  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.recommendationsReasonsTitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.semanticColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        for (final reason in reasons)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: TextStyle(color: context.semanticColors.blue),
                ),
                Expanded(
                  child: Text(
                    reason,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.semanticColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: context.semanticColors.violetSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.semanticColors.violet,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PriorityStyle {
  const _PriorityStyle({
    required this.label,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData icon;

  static _PriorityStyle fromPriority(
    BuildContext context,
    RecommendationPriority priority,
  ) {
    final l10n = context.l10n;
    return switch (priority) {
      RecommendationPriority.high => _PriorityStyle(
        label: l10n.recommendationsPriorityHigh,
        color: context.semanticColors.danger,
        background: context.semanticColors.dangerSoft,
        icon: Icons.priority_high_rounded,
      ),
      RecommendationPriority.medium => _PriorityStyle(
        label: l10n.recommendationsPriorityMedium,
        color: context.semanticColors.warning,
        background: context.semanticColors.warningSoft,
        icon: Icons.warning_amber_rounded,
      ),
      RecommendationPriority.low => _PriorityStyle(
        label: l10n.recommendationsPriorityLow,
        color: context.semanticColors.success,
        background: context.semanticColors.successSoft,
        icon: Icons.check_circle_outline_rounded,
      ),
      RecommendationPriority.info => _PriorityStyle(
        label: l10n.recommendationsPriorityInfo,
        color: context.semanticColors.blue,
        background: context.semanticColors.infoSoft,
        icon: Icons.info_outline_rounded,
      ),
    };
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.style});

  final _PriorityStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 17, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              color: style.color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationTextBlock extends StatelessWidget {
  const _RecommendationTextBlock({
    required this.title,
    required this.text,
    required this.icon,
    required this.color,
  });

  final String title;
  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: context.semanticColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _categoryLabel(BuildContext context, RecommendationCategory category) {
  return switch (category) {
    RecommendationCategory.performance =>
      context.l10n.recommendationsCategoryPerformance,
    RecommendationCategory.decline =>
      context.l10n.recommendationsCategoryDecline,
    RecommendationCategory.progress =>
      context.l10n.recommendationsCategoryProgress,
    RecommendationCategory.insufficientData =>
      context.l10n.recommendationsCategoryInsufficientData,
  };
}

class _EmptyRecommendationsState extends StatelessWidget {
  const _EmptyRecommendationsState({required this.hasModules});

  final bool? hasModules;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: context.semanticColors.infoSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lightbulb_outline_rounded,
              color: context.semanticColors.blue,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            switch (hasModules) {
              true => context.l10n.noPriorityTitle,
              false => context.l10n.modulesEmptyTitle,
              null => context.l10n.recommendationsEmptySelectionTitle,
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            switch (hasModules) {
              true => context.l10n.noPriorityBody,
              false => context.l10n.modulesEmptySubtitle,
              null => context.l10n.recommendationsEmptySelectionBody,
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.semanticColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModulesLoadError extends StatelessWidget {
  const _ModulesLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.semanticColors.warningSoft,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text(context.localizedError(message))),
            TextButton(
              onPressed: onRetry,
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendationsErrorView extends StatelessWidget {
  const _RecommendationsErrorView({
    required this.message,
    required this.onRetry,
  });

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
              context.l10n.recommendationsLoadErrorTitle,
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
