import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/ai_insights_controller.dart';
import '../l10n/l10n.dart';
import '../models/api/ai_models.dart';
import '../models/api/recommendation_model.dart';
import '../models/module_models.dart';
import '../services/ai_insights_repository.dart';
import '../services/modules_repository.dart';
import '../services/recommendations_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_loading_skeleton.dart';
import '../widgets/studio_surface.dart';

class AiInsightsScreen extends StatefulWidget {
  const AiInsightsScreen({
    super.key,
    required this.repository,
    required this.modulesRepository,
    this.recommendationsRepository,
    this.onOpenRecommendations,
    this.currentNavIndex = 4,
    this.onNavIndexChanged,
  });

  final AiInsightsRepository repository;
  final ModulesRepository modulesRepository;
  final RecommendationsRepository? recommendationsRepository;
  final VoidCallback? onOpenRecommendations;
  final int currentNavIndex;
  final ValueChanged<int>? onNavIndexChanged;

  @override
  State<AiInsightsScreen> createState() => _AiInsightsScreenState();
}

class _AiInsightsScreenState extends State<AiInsightsScreen> {
  late final AiInsightsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AiInsightsController(
      aiInsightsRepository: widget.repository,
      moduleCatalogRepository: widget.modulesRepository,
      recommendationsRepository: widget.recommendationsRepository,
    )..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          context.l10n.studentInsightsTitle,
          style: TextStyle(color: c.navy, fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: widget.onNavIndexChanged == null
          ? null
          : AppBottomNav(
              currentIndex: widget.currentNavIndex,
              onDestinationSelected: widget.onNavIndexChanged!,
            ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = context.l10n;
    final c = context.semanticColors;
    final controller = _controller;
    final snapshot = controller.snapshot;
    if (controller.isLoading && snapshot == null) {
      return AppLoadingSkeleton(label: l10n.commonLoading);
    }
    if (snapshot == null || controller.errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _Notice(l10n.studentInsightsLoadError, retry: controller.load),
        ),
      );
    }

    final insights = snapshot.insights;
    final observations = {
      for (final row in insights.moduleObservations) row.moduleId: row,
    };
    final catalog = {
      for (final module in controller.modules)
        if (int.tryParse(module.id) != null) int.parse(module.id): module,
    };
    final hasCatalog = controller.moduleErrorMessage == null;
    final noGrades =
        insights.clusters.reason == 'no_grades' ||
        (hasCatalog &&
            catalog.isNotEmpty &&
            catalog.values.every((module) => module.assessmentsCount == 0));
    final noModules = hasCatalog && catalog.isEmpty && observations.isEmpty;
    // The global observations cover all user modules; K-Means covers only
    // modules eligible for grouping. Don't confuse the two scopes.
    final noSessions = observations.isNotEmpty
        ? observations.values.every(
            (row) => (row.studySessionCount ?? row.totalStudyMinutes) == 0,
          )
        : hasCatalog &&
              catalog.isNotEmpty &&
              catalog.values.every((module) => module.studySessionsCount == 0);

    return RefreshIndicator(
      onRefresh: controller.load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 830),
          child: ListView(
            key: const ValueKey('student-insights-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (controller.isLoading) const LinearProgressIndicator(),
              _Section(
                title: l10n.studentInsightsPriorities,
                icon: Icons.flag_outlined,
                tone: c.blue,
                child: _Priorities(
                  result: snapshot.decisionTree,
                  observations: observations,
                  catalog: catalog,
                  noGrades: noGrades,
                  noModules: noModules,
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: l10n.studentInsightsPerformance,
                icon: Icons.show_chart_rounded,
                tone: c.violet,
                child: _Performance(
                  controller: controller,
                  predictions: insights.regressionPredictions,
                  observations: observations,
                  catalog: catalog,
                  noGrades: noGrades,
                  noModules: noModules,
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: l10n.studentInsightsProfile,
                icon: Icons.dashboard_customize_outlined,
                tone: c.success,
                child: _Profile(
                  result: snapshot.clusters,
                  noGrades: noGrades,
                  noSessions: noSessions,
                  noModules: noModules,
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: l10n.studentInsightsAdvice,
                icon: Icons.lightbulb_outline_rounded,
                tone: c.blue,
                child: _Advice(
                  emptyMessage: noModules
                      ? l10n.modulesEmptyTitle
                      : noGrades
                      ? l10n.studentInsightsNoGrades
                      : hasCatalog
                      ? l10n.noPriorityTitle
                      : l10n.studentInsightsNoAdvice,
                  recommendations: controller.recommendations,
                  failed: controller.recommendationsFailed,
                  retry: controller.load,
                  onMore: widget.onOpenRecommendations,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Priorities extends StatelessWidget {
  const _Priorities({
    required this.result,
    required this.observations,
    required this.catalog,
    required this.noGrades,
    required this.noModules,
  });

  final DecisionTreeModel result;
  final Map<int, ModuleObservationModel> observations;
  final Map<int, AcademicModule> catalog;
  final bool noGrades;
  final bool noModules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.semanticColors;
    final rows = result.available
        ? result.classifications
              .where((row) => _priorityRank(row.predictedPriority) < 3)
              .toList()
        : <ModuleClassificationModel>[];
    if (rows.isEmpty) {
      return _Notice(
        noModules
            ? l10n.studentInsightsNoModules
            : noGrades
            ? l10n.studentInsightsNoGrades
            : l10n.studentInsightsNeedMoreGrades,
      );
    }
    rows.sort(
      (a, b) =>
          _priorityRank(a.predictedPriority)
              .compareTo(_priorityRank(b.predictedPriority)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BodyText(l10n.studentInsightsPriorityNote),
        for (final row in rows)
          _ResultTile(
            title: row.moduleName,
            badge: switch (row.predictedPriority) {
              'HIGH' => (l10n.studentInsightsPriorityHigh, c.danger),
              'MEDIUM' => (l10n.studentInsightsPriorityMedium, c.warning),
              _ => (l10n.studentInsightsPriorityLow, c.success),
            },
            children: [
              if ((observations[row.moduleId]?.averageScore ??
                      catalog[row.moduleId]?.average)
                  case final double average)
                _BodyText(
                  l10n.studentInsightsCurrentAverage(_grade(context, average)),
                ),
              _BodyText(switch (row.predictedPriority) {
                'HIGH' => l10n.studentInsightsHighExplanation,
                'MEDIUM' => l10n.studentInsightsMediumExplanation,
                _ => l10n.studentInsightsLowExplanation,
              }),
              _BodyText(switch (row.predictedPriority) {
                'HIGH' => l10n.studentInsightsHighAdvice,
                'MEDIUM' => l10n.studentInsightsMediumAdvice,
                _ => l10n.studentInsightsLowAdvice,
              }),
            ],
          ),
      ],
    );
  }
}

int _priorityRank(String priority) => switch (priority) {
  'HIGH' => 0,
  'MEDIUM' => 1,
  'LOW' => 2,
  _ => 3,
};

class _Performance extends StatelessWidget {
  const _Performance({
    required this.controller,
    required this.predictions,
    required this.observations,
    required this.catalog,
    required this.noGrades,
    required this.noModules,
  });

  final AiInsightsController controller;
  final List<ScorePredictionModel> predictions;
  final Map<int, ModuleObservationModel> observations;
  final Map<int, AcademicModule> catalog;
  final bool noGrades;
  final bool noModules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.semanticColors;
    final names = <int, String>{
      for (final row in observations.values) row.moduleId: row.moduleName,
      for (final entry in catalog.entries) entry.key: entry.value.name,
    };
    if (names.isEmpty) {
      return _Notice(
        noModules
            ? l10n.studentInsightsNoModules
            : l10n.studentInsightsLoadError,
        retry: noModules ? null : controller.load,
      );
    }
    final byModule = {
      for (final prediction in predictions) prediction.moduleId: prediction,
    };
    final candidates = names.keys.where(
      (id) => byModule[id]?.predictionAvailable == true,
    );
    final id = names.containsKey(controller.selectedModuleId)
        ? controller.selectedModuleId!
        : candidates.firstOrNull ?? names.keys.first;
    final row = observations[id];
    final loading =
        controller.selectedModuleId == id && controller.isLoadingPrediction;
    final failed =
        controller.selectedModuleId == id &&
        controller.predictionErrorMessage != null;
    final prediction = controller.modulePrediction?.moduleId == id
        ? controller.modulePrediction
        : byModule[id];
    final score = prediction?.predictionAvailable == true
        ? prediction?.predictedScore
        : null;
    final count = catalog[id]?.assessmentsCount ?? row?.recentScores.length;
    final trend = row?.trend;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey(id),
          initialValue: id,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.aiSelectModuleHint,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final entry in names.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: controller.selectModule,
        ),
        const SizedBox(height: 12),
        if (loading)
          const LinearProgressIndicator()
        else if (failed)
          _Notice(
            l10n.studentInsightsPredictionError,
            retry: controller.retryModulePrediction,
          )
        else if (score != null)
          _ResultTile(
            title: l10n.studentInsightsNextGrade,
            children: [
              Text(
                _grade(context, score),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: c.violet, fontWeight: FontWeight.w800),
              ),
              _BodyText(l10n.studentInsightsEstimate),
              _BodyText(l10n.aiEstimateBasis),
            ],
          )
        else
          _Notice(
            noGrades || count == 0
                ? l10n.studentInsightsNoGrades
                : (count ?? 0) < 2
                ? l10n.studentInsightsNeedMoreGrades
                : l10n.studentInsightsPredictionUnavailable,
          ),
        if (trend != null) ...[
          const SizedBox(height: 12),
          _BodyText(_trend(context, trend)),
        ],
        if (row != null && row.recentScores.length >= 2) ...[
          const SizedBox(height: 12),
          _RecentScores(scores: row.recentScores),
        ],
      ],
    );
  }
}

class _RecentScores extends StatelessWidget {
  const _RecentScores({required this.scores});

  final List<double> scores;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.semanticColors;
    final label = l10n.studentInsightsRecentGrades;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        Semantics(
          label:
              '$label : ${scores.map((score) => _grade(context, score)).join(", ")}',
          image: true,
          child: SizedBox(
            height: 100,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (scores.length - 1).toDouble(),
                minY: 0,
                maxY: 20,
                titlesData: const FlTitlesData(show: false),
                gridData: const FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < scores.length; i++)
                        FlSpot(i.toDouble(), scores[i]),
                    ],
                    color: c.violet,
                    barWidth: 3,
                    belowBarData: BarAreaData(
                      show: true,
                      color: c.violet.withValues(alpha: .12),
                    ),
                  ),
                ],
              ),
              duration: Studio.motion(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({
    required this.result,
    required this.noGrades,
    required this.noSessions,
    required this.noModules,
  });

  final KMeansModel result;
  final bool noGrades;
  final bool noSessions;
  final bool noModules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final assignments = <int, List<String>>{};
    for (final module in result.modules) {
      assignments
          .putIfAbsent(module.clusterId, () => [])
          .add(module.moduleName);
    }
    final groups = result.available
        ? result.profiles
              .where((profile) => assignments.containsKey(profile.clusterId))
              .toList()
        : <ClusterProfileModel>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.isEmpty)
          _Notice(
            noModules
                ? l10n.studentInsightsNoModules
                : noGrades
                ? l10n.studentInsightsNoGrades
                : result.reason == 'insufficient_variety'
                ? l10n.studentInsightsSimilarModules
                : l10n.studentInsightsNeedMoreModules,
          )
        else ...[
          _BodyText(l10n.studentInsightsProfileNote),
          for (final profile in groups)
            _GroupTile(
              profile: profile,
              modules: assignments[profile.clusterId]!,
            ),
        ],
        if (noSessions) ...[
          const SizedBox(height: 10),
          _Notice(l10n.studentInsightsNoSessions),
        ],
      ],
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.profile, required this.modules});

  final ClusterProfileModel profile;
  final List<String> modules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final performance =
        profile.performance ??
        (profile.averageScore < 12
            ? 'needs_review'
            : profile.averageScore >= 14
            ? 'solid'
            : 'consolidate');
    final (title, advice) = switch (performance) {
      'needs_review' => (
        l10n.studentInsightsGroupReview,
        l10n.studentInsightsHighAdvice,
      ),
      'solid' => (
        l10n.studentInsightsGroupSolid,
        l10n.studentInsightsLowAdvice,
      ),
      _ => (
        l10n.studentInsightsGroupConsolidate,
        l10n.studentInsightsMediumAdvice,
      ),
    };
    final study = switch (profile.studyPattern) {
      'lower' => l10n.studentInsightsGroupLowerStudy,
      'higher' => l10n.studentInsightsGroupHigherStudy,
      'unrecorded' => l10n.studentInsightsGroupNoStudy,
      'comparable' => l10n.studentInsightsGroupComparableStudy,
      'intermediate' => l10n.studentInsightsGroupIntermediateStudy,
      _ => null,
    };
    final patternTitle = switch (profile.studyPattern) {
      'lower' => l10n.studentInsightsGroupLowerLabel,
      'higher' => l10n.studentInsightsGroupHigherLabel,
      'unrecorded' => l10n.studentInsightsGroupNoStudyLabel,
      _ => null,
    };
    return _ResultTile(
      title: patternTitle == null ? title : '$title · $patternTitle',
      children: [
        _BodyText(
          l10n.studentInsightsGroupAverage(
            _grade(context, profile.averageScore),
          ),
        ),
        if (study != null) _BodyText(study),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final name in modules)
              _Badge(name, context.semanticColors.blue),
          ],
        ),
        _BodyText(advice),
      ],
    );
  }
}

class _Advice extends StatelessWidget {
  const _Advice({
    required this.emptyMessage,
    required this.recommendations,
    required this.failed,
    required this.retry,
    this.onMore,
  });

  final String emptyMessage;
  final List<RecommendationModel> recommendations;
  final bool failed;
  final Future<void> Function() retry;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (failed) return _Notice(l10n.studentInsightsAdviceError, retry: retry);
    if (recommendations.isEmpty) return _Notice(emptyMessage);
    final sorted = [...recommendations]
      ..sort((a, b) => a.priority.index.compareTo(b.priority.index));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BodyText(l10n.recommendationsRulesBadge),
        for (final item in sorted.take(3))
          _ResultTile(
            title: item.moduleName,
            children: [
              _BodyText(
                l10n.localeName == 'fr'
                    ? item.message
                    : switch (item.category) {
                        RecommendationCategory.performance =>
                          l10n.recommendationActionPerformance,
                        RecommendationCategory.decline =>
                          l10n.recommendationActionDecline,
                        RecommendationCategory.progress =>
                          l10n.recommendationActionProgress,
                        RecommendationCategory.insufficientData =>
                          item.average == null
                              ? l10n.recommendationActionNoGrades
                              : l10n.recommendationActionOneGrade,
                      },
              ),
            ],
          ),
        if (onMore != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: onMore,
              child: Text(l10n.recommendationsTitle),
            ),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.tone,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Studio.inset),
      decoration: Studio.panel(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StudioIcon(icon, tone: tone),
              const SizedBox(width: 11),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.semanticColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.title, required this.children, this.badge});

  final String title;
  final List<Widget> children;
  final (String, Color)? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 5,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: c.navy, fontWeight: FontWeight.w800),
              ),
              if (badge case (final label, final tone)) _Badge(label, tone),
            ],
          ),
          for (final child in children)
            Padding(padding: const EdgeInsets.only(top: 6), child: child),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.tone);

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: tone, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message, {this.retry});

  final String message;
  final Future<void> Function()? retry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            retry == null ? Icons.info_outline : Icons.cloud_off_outlined,
            size: 18,
            color: context.semanticColors.blue,
          ),
          const SizedBox(width: 8),
          Expanded(child: _BodyText(message)),
          if (retry != null)
            IconButton(
              tooltip: context.l10n.commonRetry,
              onPressed: retry,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    );
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.semanticColors.textSecondary, height: 1.35),
    );
  }
}

String _grade(BuildContext context, double value) {
  final number = NumberFormat('0.00', context.l10n.localeName).format(value);
  return '$number / 20';
}

String _trend(BuildContext context, double difference) {
  final l10n = context.l10n;
  final amount = NumberFormat('0.##', l10n.localeName).format(difference.abs());
  if (difference.abs() < .005) return l10n.studentInsightsTrendStable;
  return difference > 0
      ? l10n.studentInsightsTrendUp(amount)
      : l10n.studentInsightsTrendDown(amount);
}
