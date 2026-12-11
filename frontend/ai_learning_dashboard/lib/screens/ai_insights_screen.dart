import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/ai_insights_controller.dart';
import '../l10n/l10n.dart';
import '../models/ai_insights_models.dart';
import '../models/api/ai_models.dart';
import '../models/module_models.dart';
import '../services/ai_insights_repository.dart';
import '../services/modules_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_loading_skeleton.dart';
import '../widgets/app_bottom_nav.dart';

class AiInsightsScreen extends StatefulWidget {
  const AiInsightsScreen({
    super.key,
    required this.repository,
    required this.modulesRepository,
    this.onOpenRecommendations,
    this.currentNavIndex = 4,
    this.onNavIndexChanged,
  });

  final AiInsightsRepository repository;
  final ModulesRepository modulesRepository;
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
    )..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: context.semanticColors.background,
          appBar: AppBar(
            title: Text(
              context.l10n.aiTitle,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: _controller.isTraining
                    ? null
                    : _controller.trainModels,
                icon: _controller.isTraining
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.model_training_outlined),
                label: Text(
                  _controller.isTraining
                      ? context.l10n.aiTrainingInProgress
                      : context.l10n.aiTrainButton,
                ),
              ),
              if (widget.onOpenRecommendations != null)
                IconButton(
                  tooltip: context.l10n.aiRecommendationsTooltip,
                  onPressed: widget.onOpenRecommendations,
                  icon: const Icon(Icons.tips_and_updates_outlined),
                ),
            ],
          ),
          bottomNavigationBar: widget.onNavIndexChanged == null
              ? null
              : AppBottomNav(
                  currentIndex: widget.currentNavIndex,
                  onDestinationSelected: widget.onNavIndexChanged!,
                ),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_controller.isLoading && _controller.snapshot == null) {
      return AppLoadingSkeleton(label: context.l10n.commonLoading);
    }

    if (_controller.errorMessage != null && _controller.snapshot == null) {
      return _LoadErrorView(
        message: _controller.errorMessage!,
        trainingResult: _controller.trainingResult,
        onRetry: _controller.load,
      );
    }

    final snapshot = _controller.snapshot;
    if (snapshot == null) {
      return _LoadErrorView(
        message: context.l10n.aiNoResponse,
        trainingResult: _controller.trainingResult,
        onRetry: _controller.load,
      );
    }

    if (_controller.errorMessage != null) {
      return _LoadErrorView(
        message: _controller.errorMessage!,
        trainingResult: _controller.trainingResult,
        onRetry: _controller.load,
      );
    }

    return _InsightsContent(
      snapshot: snapshot,
      modules: _controller.modules,
      moduleErrorMessage: _controller.moduleErrorMessage,
      trainingResult: _controller.trainingResult,
      trainingErrorMessage: _controller.trainingErrorMessage,
      isLoading: _controller.isLoading,
      selectedModuleId: _controller.selectedModuleId,
      modulePrediction: _controller.modulePrediction,
      isLoadingPrediction: _controller.isLoadingPrediction,
      predictionErrorMessage: _controller.predictionErrorMessage,
      onRefresh: _controller.load,
      onSelectModule: _controller.selectModule,
      onRetryPrediction: _controller.retryModulePrediction,
    );
  }
}

class _InsightsContent extends StatelessWidget {
  const _InsightsContent({
    required this.snapshot,
    required this.modules,
    required this.moduleErrorMessage,
    required this.trainingResult,
    required this.trainingErrorMessage,
    required this.isLoading,
    required this.selectedModuleId,
    required this.modulePrediction,
    required this.isLoadingPrediction,
    required this.predictionErrorMessage,
    required this.onRefresh,
    required this.onSelectModule,
    required this.onRetryPrediction,
  });

  final AiInsightsSnapshot snapshot;
  final List<AcademicModule> modules;
  final String? moduleErrorMessage;
  final AITrainingModel? trainingResult;
  final String? trainingErrorMessage;
  final bool isLoading;
  final int? selectedModuleId;
  final ScorePredictionModel? modulePrediction;
  final bool isLoadingPrediction;
  final String? predictionErrorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<int?> onSelectModule;
  final Future<void> Function() onRetryPrediction;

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
              _IntroCard(dataSource: snapshot.insights.dataSource),
              if (trainingErrorMessage != null) ...[
                const SizedBox(height: 12),
                _ErrorBanner(message: trainingErrorMessage!),
              ],
              if (moduleErrorMessage != null) ...[
                const SizedBox(height: 12),
                _ErrorBanner(
                  message: context.l10n.aiModulesLoadError(moduleErrorMessage!),
                ),
              ],
              if (isLoading) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              if (trainingResult != null) ...[
                const SizedBox(height: 16),
                _TrainingResultCard(result: trainingResult!),
              ],
              const SizedBox(height: 16),
              _ModelStatusCard(status: snapshot.status),
              const SizedBox(height: 16),
              _DecisionTreeCard(
                status: snapshot.status.decisionTree,
                result: snapshot.decisionTree,
              ),
              const SizedBox(height: 16),
              _RegressionCard(
                status: snapshot.status.linearRegression,
                predictions: snapshot.insights.regressionPredictions,
                modules: modules,
                selectedModuleId: selectedModuleId,
                selectedPrediction: modulePrediction,
                isLoadingPrediction: isLoadingPrediction,
                predictionErrorMessage: predictionErrorMessage,
                onSelectModule: onSelectModule,
                onRetryPrediction: onRetryPrediction,
              ),
              const SizedBox(height: 16),
              _KMeansCard(
                status: snapshot.status.kmeans,
                result: snapshot.clusters,
              ),
              if (snapshot.insights.limitations.isNotEmpty) ...[
                const SizedBox(height: 16),
                _LimitationsCard(limitations: snapshot.insights.limitations),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.dataSource});

  final String dataSource;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.aiServerResultsTitle,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.aiServerResultsSubtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            dataSource,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              context.l10n.aiIllustrativeDisclaimer,
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelStatusCard extends StatelessWidget {
  const _ModelStatusCard({required this.status});

  final AIStatusModel status;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: context.l10n.aiModelStatusTitle,
      subtitle: context.l10n.aiServerResultsSubtitle,
      icon: Icons.fact_check_outlined,
      child: Column(
        children: [
          _ModelStatusRow(model: status.decisionTree),
          const Divider(height: 20),
          _ModelStatusRow(model: status.linearRegression),
          const Divider(height: 20),
          _ModelStatusRow(model: status.kmeans),
        ],
      ),
    );
  }
}

class _ModelStatusRow extends StatelessWidget {
  const _ModelStatusRow({required this.model});

  final AIModelStatusModel model;

  @override
  Widget build(BuildContext context) {
    final available = model.trained && model.available;
    final sharedOulad = _usesOulad(model.metrics);
    final title = available
        ? context.l10n.aiTrainedAvailable
        : model.trained
        ? context.l10n.commonUnavailable
        : context.l10n.aiModelNotTrained;
    final color = available
        ? context.semanticColors.success
        : model.trained
        ? context.semanticColors.warning
        : context.semanticColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              model.modelName,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            _StatusPill(label: title, color: color),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          model.message,
          style: TextStyle(
            color: context.semanticColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 5),
        _MetadataLine(
          label: context.l10n.aiTrainingSamples,
          value: model.trainingSampleCount.toString(),
        ),
        if (model.lastTrainedAt != null)
          _MetadataLine(
            label: context.l10n.aiLastTraining,
            value: _formatDateTime(model.lastTrainedAt!),
          ),
        if (model.methodology != null && model.methodology!.isNotEmpty)
          _MetadataLine(
            label: context.l10n.aiMethodology,
            value: sharedOulad
                ? context.l10n.aiOuladExternalLimit
                : model.methodology!,
          ),
        if (model.metrics.isNotEmpty) ...[
          const SizedBox(height: 7),
          _MetricsList(metrics: model.metrics),
        ],
      ],
    );
  }
}

class _DecisionTreeCard extends StatelessWidget {
  const _DecisionTreeCard({required this.status, required this.result});

  final AIModelStatusModel status;
  final DecisionTreeModel result;

  @override
  Widget build(BuildContext context) {
    final canShowResults =
        status.available && status.trained && result.available;
    final sharedOulad = result.labelSource == 'oulad_first_two_grades';
    return _SectionCard(
      title: sharedOulad ? result.modelName : 'Decision Tree',
      subtitle: sharedOulad
          ? context.l10n.aiOuladTreeSubtitle
          : context.l10n.aiDecisionTreeSubtitle,
      icon: Icons.account_tree_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MetadataLine(
            label: context.l10n.aiModelLabel,
            value: result.modelName,
          ),
          _MetadataLine(
            label: context.l10n.aiSamplesUsed,
            value: result.trainingSampleCount.toString(),
          ),
          if (result.labelSource != null)
            _MetadataLine(
              label: context.l10n.aiLabelSource,
              value: sharedOulad ? 'OULAD' : result.labelSource!,
            ),
          const SizedBox(height: 8),
          if (!canShowResults)
            _UnavailableNotice(
              title: status.trained
                  ? context.l10n.aiModelUnavailable
                  : context.l10n.aiModelNotTrained,
              message: result.available ? status.message : result.explanation,
            )
          else if (result.classifications.isEmpty)
            _UnavailableNotice(
              title: context.l10n.aiInsufficientData,
              message: sharedOulad
                  ? context.l10n.aiOuladTreeNeedGrades
                  : result.explanation,
            )
          else ...[
            Text(
              sharedOulad
                  ? context.l10n.aiOuladTreeExplanation
                  : result.explanation,
              style: TextStyle(
                color: context.semanticColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            for (final classification in result.classifications)
              _ClassificationTile(
                classification: classification,
                sharedOulad: sharedOulad,
              ),
          ],
          if (result.featureImportances.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Subheading(title: context.l10n.aiFeatureImportances),
            const SizedBox(height: 6),
            for (final feature in result.featureImportances)
              _MetadataLine(
                label: feature.feature,
                value: _formatNumber(feature.importance),
              ),
          ],
          if (result.limitations.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (sharedOulad) ...[
              _BulletText(text: context.l10n.aiOuladExternalLimit),
              _BulletText(text: context.l10n.aiOuladFalseAlerts),
            ] else
              for (final limitation in result.limitations)
                _BulletText(text: limitation),
          ],
          const SizedBox(height: 8),
          _MetricsList(metrics: result.metrics),
        ],
      ),
    );
  }
}

class _ClassificationTile extends StatelessWidget {
  const _ClassificationTile({
    required this.classification,
    required this.sharedOulad,
  });

  final ModuleClassificationModel classification;
  final bool sharedOulad;

  @override
  Widget build(BuildContext context) {
    final reviewSuggested = classification.predictedPriority == 'HIGH';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  classification.moduleName,
                  style: TextStyle(
                    color: context.semanticColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusPill(
                label: sharedOulad
                    ? (reviewSuggested
                          ? context.l10n.aiOuladReviewSuggested
                          : context.l10n.aiOuladNoSignal)
                    : classification.predictedPriority,
                color: sharedOulad
                    ? (reviewSuggested
                          ? context.semanticColors.warning
                          : context.semanticColors.textMuted)
                    : context.semanticColors.blue,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            sharedOulad
                ? (reviewSuggested
                      ? context.l10n.aiOuladReviewHint
                      : context.l10n.aiOuladNoSignalHint)
                : classification.explanation,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          for (final contextLine in classification.rulesContext)
            _BulletText(text: contextLine),
        ],
      ),
    );
  }
}

class _RegressionCard extends StatelessWidget {
  const _RegressionCard({
    required this.status,
    required this.predictions,
    required this.modules,
    required this.selectedModuleId,
    required this.selectedPrediction,
    required this.isLoadingPrediction,
    required this.predictionErrorMessage,
    required this.onSelectModule,
    required this.onRetryPrediction,
  });

  final AIModelStatusModel status;
  final List<ScorePredictionModel> predictions;
  final List<AcademicModule> modules;
  final int? selectedModuleId;
  final ScorePredictionModel? selectedPrediction;
  final bool isLoadingPrediction;
  final String? predictionErrorMessage;
  final ValueChanged<int?> onSelectModule;
  final Future<void> Function() onRetryPrediction;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Linear Regression',
      subtitle: _usesOulad(status.metrics)
          ? context.l10n.aiOuladRegressionNotice
          : context.l10n.aiRegressionSubtitle,
      icon: Icons.show_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MetadataLine(
            label: context.l10n.aiModelLabel,
            value: status.modelName,
          ),
          _MetadataLine(
            label: context.l10n.aiTrainingSamples,
            value: status.trainingSampleCount.toString(),
          ),
          if (status.methodology != null)
            _MetadataLine(
              label: context.l10n.aiMethodology,
              value: _usesOulad(status.metrics)
                  ? context.l10n.aiOuladExternalLimit
                  : status.methodology!,
            ),
          if (status.lastTrainedAt != null)
            _MetadataLine(
              label: context.l10n.aiLastTraining,
              value: _formatDateTime(status.lastTrainedAt!),
            ),
          if (!status.available || !status.trained) ...[
            const SizedBox(height: 8),
            _UnavailableNotice(
              title: status.trained
                  ? context.l10n.aiModelUnavailable
                  : context.l10n.aiModelNotTrained,
              message: status.message,
            ),
          ],
          if (status.metrics.isNotEmpty) ...[
            const SizedBox(height: 8),
            _MetricsList(metrics: status.metrics),
          ],
          const SizedBox(height: 14),
          _Subheading(title: context.l10n.aiPredictForModule),
          const SizedBox(height: 7),
          _ModuleSelector(
            modules: modules,
            selectedModuleId: selectedModuleId,
            onChanged: onSelectModule,
          ),
          if (predictionErrorMessage != null) ...[
            const SizedBox(height: 8),
            _ErrorBanner(
              message: predictionErrorMessage!,
              onRetry: onRetryPrediction,
            ),
          ],
          if (isLoadingPrediction) ...[
            const SizedBox(height: 12),
            const Center(child: CircularProgressIndicator()),
          ] else if (selectedModuleId != null &&
              predictionErrorMessage == null &&
              selectedPrediction != null) ...[
            const SizedBox(height: 10),
            _PredictionResult(status: status, prediction: selectedPrediction!),
          ],
          if (predictions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Subheading(title: context.l10n.aiInsightsResponsesTitle),
            const SizedBox(height: 6),
            for (final prediction in predictions)
              _InsightsPredictionRow(
                prediction: prediction,
                modules: modules,
                status: status,
              ),
          ] else ...[
            const SizedBox(height: 10),
            _UnavailableNotice(
              title: context.l10n.aiNoPrediction,
              message: context.l10n.aiNoPredictionMessage,
            ),
          ],
        ],
      ),
    );
  }
}

class _ModuleSelector extends StatelessWidget {
  const _ModuleSelector({
    required this.modules,
    required this.selectedModuleId,
    required this.onChanged,
  });

  final List<AcademicModule> modules;
  final int? selectedModuleId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final validModules = modules
        .map((module) => (module: module, id: int.tryParse(module.id)))
        .where((entry) => entry.id != null)
        .toList(growable: false);

    return DropdownButtonFormField<int>(
      initialValue: selectedModuleId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: context.l10n.commonModuleLabel,
        prefixIcon: const Icon(Icons.menu_book_outlined),
      ),
      hint: Text(context.l10n.aiSelectModuleHint),
      items: [
        for (final entry in validModules)
          DropdownMenuItem<int>(
            value: entry.id,
            child: Text(entry.module.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: validModules.isEmpty ? null : onChanged,
    );
  }
}

class _PredictionResult extends StatelessWidget {
  const _PredictionResult({required this.status, required this.prediction});

  final AIModelStatusModel status;
  final ScorePredictionModel prediction;

  @override
  Widget build(BuildContext context) {
    if (!status.available || !status.trained) {
      return _UnavailableNotice(
        title: status.trained
            ? context.l10n.aiModelUnavailable
            : context.l10n.aiModelNotTrained,
        message: status.message,
      );
    }
    if (!prediction.predictionAvailable || prediction.predictedScore == null) {
      return _UnavailableNotice(
        title: context.l10n.aiInsufficientData,
        message: prediction.explanation,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.semanticColors.violetSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.aiRegressionSubtitle,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: context.semanticColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            '${_formatNumber(prediction.predictedScore!)} / 20',
            style: TextStyle(
              color: context.semanticColors.violet,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            prediction.explanation,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          _MetadataLine(
            label: context.l10n.aiSamplesUsed,
            value: prediction.trainingSampleCount.toString(),
          ),
          if (prediction.evaluationMetrics.isNotEmpty)
            _MetricsList(metrics: prediction.evaluationMetrics),
        ],
      ),
    );
  }
}

class _InsightsPredictionRow extends StatelessWidget {
  const _InsightsPredictionRow({
    required this.prediction,
    required this.modules,
    required this.status,
  });

  final ScorePredictionModel prediction;
  final List<AcademicModule> modules;
  final AIModelStatusModel status;

  @override
  Widget build(BuildContext context) {
    final module = modules.where((item) => item.id == '${prediction.moduleId}');
    final moduleName = module.isEmpty
        ? context.l10n.aiModuleId(prediction.moduleId)
        : module.first.name;
    final canShowScore =
        status.trained &&
        status.available &&
        prediction.predictionAvailable &&
        prediction.predictedScore != null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: context.semanticColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  moduleName,
                  style: TextStyle(
                    color: context.semanticColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (canShowScore)
                Text(
                  '${_formatNumber(prediction.predictedScore!)} / 20',
                  style: TextStyle(
                    color: context.semanticColors.violet,
                    fontWeight: FontWeight.w800,
                  ),
                )
              else
                _StatusPill(
                  label: status.available
                      ? context.l10n.aiInsufficientData
                      : context.l10n.aiModelNotTrained,
                  color: context.semanticColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            prediction.explanation,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _KMeansCard extends StatelessWidget {
  const _KMeansCard({required this.status, required this.result});

  final AIModelStatusModel status;
  final KMeansModel result;

  @override
  Widget build(BuildContext context) {
    final canShowResults =
        status.trained && status.available && result.available;
    return _SectionCard(
      title: 'K-Means',
      subtitle: context.l10n.aiKmeansSubtitle,
      icon: Icons.scatter_plot_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MetadataLine(
            label: context.l10n.aiModelLabel,
            value: result.modelName,
          ),
          _MetadataLine(
            label: context.l10n.aiTrainingSamples,
            value: result.trainingSampleCount.toString(),
          ),
          if (result.clusterCount != null)
            _MetadataLine(
              label: context.l10n.aiClusterCount,
              value: result.clusterCount.toString(),
            ),
          const SizedBox(height: 8),
          if (!canShowResults)
            _UnavailableNotice(
              title: status.trained
                  ? context.l10n.aiModelUnavailable
                  : context.l10n.aiModelNotTrained,
              message: result.available ? status.message : result.explanation,
            )
          else if (result.modules.isEmpty)
            _UnavailableNotice(
              title: context.l10n.aiInsufficientData,
              message: result.explanation,
            )
          else ...[
            Text(
              result.explanation,
              style: TextStyle(
                color: context.semanticColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            _Subheading(title: context.l10n.aiClusterAssignments),
            for (final item in result.modules)
              _MetadataLine(
                label: context.l10n.aiClusterAssignment(
                  item.moduleName,
                  item.clusterId,
                ),
                value: item.interpretation,
              ),
          ],
          if (result.profiles.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Subheading(title: context.l10n.aiClusterProfiles),
            for (final profile in result.profiles)
              _ClusterProfileTile(profile: profile),
          ],
          const SizedBox(height: 8),
          _MetricsList(metrics: result.metrics),
        ],
      ),
    );
  }
}

class _ClusterProfileTile extends StatelessWidget {
  const _ClusterProfileTile({required this.profile});

  final ClusterProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.aiClusterLabel(profile.clusterId),
            style: TextStyle(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            profile.interpretation,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          _MetadataLine(
            label: context.l10n.aiProfileAverage,
            value: '${_formatNumber(profile.averageScore)} / 20',
          ),
          _MetadataLine(
            label: context.l10n.aiTrend,
            value: _formatNumber(profile.trend),
          ),
          _MetadataLine(
            label: context.l10n.sessionsTotalTimeLabel,
            value: '${_formatNumber(profile.totalStudyMinutes)} min',
          ),
          _MetadataLine(
            label: context.l10n.aiAssessmentCount,
            value: _formatNumber(profile.assessmentCount),
          ),
          _MetadataLine(
            label: context.l10n.aiScoreStd,
            value: _formatNumber(profile.scoreStd),
          ),
        ],
      ),
    );
  }
}

class _TrainingResultCard extends StatelessWidget {
  const _TrainingResultCard({required this.result});

  final AITrainingModel result;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: context.l10n.aiTrainingResponseTitle,
      subtitle: 'POST /ai/train',
      icon: Icons.model_training_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result.dataSource,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          _TrainingModelResult(model: result.decisionTree),
          const Divider(height: 20),
          _TrainingModelResult(model: result.linearRegression),
          const Divider(height: 20),
          _TrainingModelResult(model: result.kmeans),
        ],
      ),
    );
  }
}

class _TrainingModelResult extends StatelessWidget {
  const _TrainingModelResult({required this.model});

  final AITrainingModelResult model;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                model.modelName,
                style: TextStyle(
                  color: context.semanticColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _StatusPill(
              label: model.trainedThisRun
                  ? context.l10n.aiTrainedThisRun
                  : context.l10n.aiNoNewTraining,
              color: model.trainedThisRun
                  ? context.semanticColors.success
                  : context.semanticColors.warning,
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          model.message,
          style: TextStyle(
            color: context.semanticColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        _MetadataLine(
          label: context.l10n.aiAvailableAfterRequest,
          value: model.available
              ? context.l10n.commonYes
              : context.l10n.commonNo,
        ),
        _MetadataLine(
          label: context.l10n.aiSamplesUsed,
          value: model.trainingSampleCount.toString(),
        ),
        if (model.lastTrainedAt != null)
          _MetadataLine(
            label: context.l10n.aiLastTraining,
            value: _formatDateTime(model.lastTrainedAt!),
          ),
        if (model.methodology != null)
          _MetadataLine(
            label: context.l10n.aiMethodology,
            value: model.methodology!,
          ),
        if (model.metrics.isNotEmpty) _MetricsList(metrics: model.metrics),
      ],
    );
  }
}

class _LimitationsCard extends StatelessWidget {
  const _LimitationsCard({required this.limitations});

  final List<String> limitations;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: context.l10n.aiLimitationsTitle,
      subtitle: 'GET /ai/insights',
      icon: Icons.info_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final limitation in limitations) _BulletText(text: limitation),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        border: Border.all(color: context.semanticColors.border),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.semanticColors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: context.semanticColors.blue),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.semanticColors.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: context.semanticColors.textMuted),
                    ),
                  ],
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

class _UnavailableNotice extends StatelessWidget {
  const _UnavailableNotice({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.semanticColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.semanticColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: TextStyle(
              color: context.semanticColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricsList extends StatelessWidget {
  const _MetricsList({required this.metrics});

  final Map<String, double> metrics;

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) {
      return Text(
        context.l10n.aiMetricsUnavailable,
        style: TextStyle(
          color: context.semanticColors.textMuted,
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final entry in metrics.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: context.semanticColors.violetSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _metricText(context, entry),
              style: TextStyle(
                color: context.semanticColors.violet,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

String _metricText(BuildContext context, MapEntry<String, double> metric) {
  final labels = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  final key = metric.key;
  final label = switch (key) {
    'oulad_held_out_students_mae' => labels.aiMetricOuladMae,
    'oulad_held_out_students_last_grade_mae' => labels.aiMetricOuladBaselineMae,
    'chronological_validation_mae' || 'mae' => labels.aiMetricMae,
    'chronological_validation_rmse' || 'rmse' => labels.aiMetricRmse,
    'oulad_balanced_accuracy' => labels.aiMetricOuladBalanced,
    'oulad_precision_fail' => labels.aiMetricOuladPrecision,
    'oulad_recall_fail' => labels.aiMetricOuladRecall,
    'oulad_balanced_accuracy_baseline' => labels.aiMetricBaselineBalanced,
    'oulad_precision_fail_baseline' => labels.aiMetricBaselinePrecision,
    'oulad_recall_fail_baseline' => labels.aiMetricBaselineRecall,
    'training_rule_label_agreement' => labels.aiMetricRuleAgreement,
    'accuracy' => labels.aiMetricAccuracy,
    'silhouette_score' => labels.aiMetricSilhouette,
    'inertia' => labels.aiMetricInertia,
    _ => key.replaceAll('_', ' '),
  };
  final decimal = NumberFormat('0.00', locale).format(metric.value);
  final String value;
  if (key.endsWith('mae') || key.endsWith('rmse')) {
    value = labels.aiMetricPointsOutOf20(decimal);
  } else if (key == 'accuracy' ||
      key == 'training_rule_label_agreement' ||
      key.startsWith('oulad_balanced_accuracy') ||
      key.startsWith('oulad_precision_fail') ||
      key.startsWith('oulad_recall_fail')) {
    value = NumberFormat.decimalPercentPattern(
      locale: locale,
      decimalDigits: 1,
    ).format(metric.value);
  } else {
    value = decimal;
  }
  return '$label: $value';
}

bool _usesOulad(Map<String, double> metrics) =>
    metrics.keys.any((key) => key.startsWith('oulad_'));

class _MetadataLine extends StatelessWidget {
  const _MetadataLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.semanticColors.textMuted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Subheading extends StatelessWidget {
  const _Subheading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: context.semanticColors.navy,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  const _BulletText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: TextStyle(color: context.semanticColors.blue)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: context.semanticColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.semanticColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: context.semanticColors.danger,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.semanticColors.textSecondary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
          if (onRetry != null)
            IconButton(
              tooltip: context.l10n.commonRetry,
              onPressed: onRetry,
              icon: Icon(Icons.refresh, color: context.semanticColors.danger),
            ),
        ],
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({
    required this.message,
    required this.trainingResult,
    required this.onRetry,
  });

  final String message;
  final AITrainingModel? trainingResult;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 80),
        Icon(
          Icons.cloud_off_outlined,
          color: context.semanticColors.danger,
          size: 40,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.aiLoadErrorTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.semanticColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.semanticColors.textSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.commonRetry),
          ),
        ),
        if (trainingResult != null) ...[
          const SizedBox(height: 18),
          _TrainingResultCard(result: trainingResult!),
        ],
      ],
    );
  }
}

String _formatNumber(double value) =>
    value.toStringAsFixed(2).replaceAll('.', ',');

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  final date =
      '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
  final time =
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
  return '$date $time';
}
