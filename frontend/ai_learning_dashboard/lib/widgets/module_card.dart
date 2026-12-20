import 'package:flutter/material.dart';

import 'studio_surface.dart';

import '../l10n/l10n.dart';
import '../models/api/statistics_model.dart';
import '../models/dashboard_models.dart';
import '../models/module_models.dart';
import '../theme/app_theme.dart';

enum _ModuleMenuAction { edit, delete }

/// Carte réutilisable présentant soit :
/// - un module à surveiller sur le Dashboard ([ModuleCard])
/// - un module du catalogue « Mes modules » ([ModuleCard.academic])
class ModuleCard extends StatelessWidget {
  const ModuleCard({super.key, required ModuleAlert module, this.onTap})
    : _alertModule = module,
      _academicModule = null,
      _statisticsModule = null,
      _onViewDetails = onTap,
      _onEdit = null,
      _onDelete = null;

  const ModuleCard.academic({
    super.key,
    required AcademicModule academicModule,
    VoidCallback? onViewDetails,
    this._onEdit,
    this._onDelete,
  }) : _academicModule = academicModule, // ignore: prefer_initializing_formals
       _alertModule = null,
       _statisticsModule = null,
       _onViewDetails = onViewDetails,
       onTap = onViewDetails;

  const ModuleCard.statistics({
    super.key,
    required ModuleStatisticsModel module,
  }) : _alertModule = null,
       _academicModule = null,
       _statisticsModule = module,
       onTap = null,
       _onViewDetails = null,
       _onEdit = null,
       _onDelete = null;

  final ModuleAlert? _alertModule;
  final AcademicModule? _academicModule;
  final ModuleStatisticsModel? _statisticsModule;
  final VoidCallback? onTap;
  final VoidCallback? _onViewDetails;
  final VoidCallback? _onEdit;
  final VoidCallback? _onDelete;

  @override
  Widget build(BuildContext context) {
    if (_academicModule != null) {
      return _AcademicModuleCardBody(
        module: _academicModule,
        onViewDetails: _onViewDetails,
        onEdit: _onEdit,
        onDelete: _onDelete,
      );
    }
    if (_statisticsModule != null) {
      return _DashboardStatisticsModuleCardBody(module: _statisticsModule);
    }
    return _AlertModuleCardBody(module: _alertModule!, onTap: onTap);
  }
}

class _DashboardStatisticsModuleCardBody extends StatelessWidget {
  const _DashboardStatisticsModuleCardBody({required this.module});

  final ModuleStatisticsModel module;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final average = module.average;
    final progress = average == null ? 0.0 : (average / 20).clamp(0.0, 1.0);
    final scoreColor = average == null
        ? colors.textMuted
        : average >= 14
        ? colors.success
        : average >= 12
        ? colors.blue
        : colors.danger;
    final assessmentLabel = context.l10n.modulesAssessmentCount(
      module.assessmentCount,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.infoSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: colors.blue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  module.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                module.code,
                style: textTheme.labelMedium?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                context.l10n.modulesCoeff(
                  AcademicFormatters.formatScore(module.coefficient),
                ),
                style: textTheme.labelSmall?.copyWith(
                  color: colors.violet,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                assessmentLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  context.l10n.modulesCurrentAverage,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  average == null
                      ? '--'
                      : '${AcademicFormatters.formatScore(average)} / 20',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scoreColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: colors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
            ),
          ),
          if (average != null && average < 12)
            _WeakModuleNotice(name: module.name),
          if (module.evolution != null) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.modulesEvolution(
                AcademicFormatters.formatDelta(module.evolution!),
              ),
              style: textTheme.labelSmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeakModuleNotice extends StatelessWidget {
  const _WeakModuleNotice({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final reason = context.l10n.weakModuleReason;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        reason,
        semanticsLabel: '$name. $reason',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.semanticColors.navy,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AlertModuleCardBody extends StatelessWidget {
  const _AlertModuleCardBody({required this.module, this.onTap});

  final ModuleAlert module;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final style = _PriorityVisualStyle.fromLevel(module.priority, colors);
    final progress = (module.average / 20.0).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: style.backgroundColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            style.icon,
                            size: 14,
                            color: style.foregroundColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            module.priority.labelFr,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: style.foregroundColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      module.code,
                      style: textTheme.labelMedium?.copyWith(
                        color: context.semanticColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        module.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.semanticColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: AcademicFormatters.formatScore(
                              module.average,
                            ),
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: style.foregroundColor,
                            ),
                          ),
                          TextSpan(
                            text: ' / 20',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.semanticColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: context.semanticColors.background,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      style.foregroundColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  module.reason,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: context.semanticColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                if (module.nextDeadlineLabel != null ||
                    module.targetAverage > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (module.nextDeadlineLabel != null)
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: context.semanticColors.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  module.nextDeadlineLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: context.semanticColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        context.l10n.modulesTarget(
                          AcademicFormatters.formatScore(module.targetAverage),
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: context.semanticColors.blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AcademicModuleCardBody extends StatelessWidget {
  const _AcademicModuleCardBody({
    required this.module,
    this.onViewDetails,
    this.onEdit,
    this.onDelete,
  });

  final AcademicModule module;
  final VoidCallback? onViewDetails;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final average = module.average;
    final assessmentCount = module.assessmentsCount;
    final progress = average == null ? null : (average / 20.0).clamp(0.0, 1.0);
    final scoreColor = average == null ? null : _scoreColor(context, average);

    final attention = average != null && average < 12;
    final tone = scoreColor ?? context.semanticColors.blue;
    return Container(
      decoration: Studio.panel(context, accent: attention ? tone : null),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StudioIcon(
                  attention
                      ? Icons.priority_high_rounded
                      : Icons.menu_book_rounded,
                  tone: tone,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        module.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.semanticColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.semanticColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              context.l10n.modulesCoeff(
                                AcademicFormatters.formatScore(
                                  module.coefficient,
                                ),
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: context.semanticColors.textSecondary,
                              ),
                            ),
                          ),
                          if (module.code != null)
                            Text(
                              module.code!,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.semanticColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (assessmentCount != null)
                            Text(
                              context.l10n.modulesAssessmentCount(
                                assessmentCount,
                              ),
                              style: textTheme.bodySmall?.copyWith(
                                color: context.semanticColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<_ModuleMenuAction>(
                  tooltip: context.l10n.modulesOptions,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: context.semanticColors.textMuted,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (action) {
                    switch (action) {
                      case _ModuleMenuAction.edit:
                        onEdit?.call();
                      case _ModuleMenuAction.delete:
                        onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _ModuleMenuAction.edit,
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: context.semanticColors.navy,
                          ),
                          const SizedBox(width: 10),
                          Text(context.l10n.commonEdit),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _ModuleMenuAction.delete,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: context.semanticColors.danger,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            context.l10n.commonDelete,
                            style: TextStyle(
                              color: context.semanticColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (average != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.l10n.modulesCurrentAverage,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.semanticColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: AcademicFormatters.formatScore(average),
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scoreColor,
                            ),
                          ),
                          TextSpan(
                            text: ' / 20',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.semanticColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: context.l10n.modulesCurrentAverage,
                  minHeight: 6,
                  backgroundColor: context.semanticColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(scoreColor!),
                ),
              ),
              if (attention) _WeakModuleNotice(name: module.name),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onViewDetails,
                style: TextButton.styleFrom(
                  foregroundColor: context.semanticColors.blue,
                  backgroundColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: Text(
                  context.l10n.modulesDetails,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _scoreColor(BuildContext context, double average) {
    if (average >= 14) return context.semanticColors.success;
    if (average >= 12) return context.semanticColors.blue;
    return context.semanticColors.danger;
  }
}

class _PriorityVisualStyle {
  const _PriorityVisualStyle({
    required this.foregroundColor,
    required this.backgroundColor,
    required this.icon,
  });

  final Color foregroundColor;
  final Color backgroundColor;
  final IconData icon;

  static _PriorityVisualStyle fromLevel(
    PriorityLevel level,
    AppSemanticColors colors,
  ) {
    return switch (level) {
      PriorityLevel.high => _PriorityVisualStyle(
        foregroundColor: colors.danger,
        backgroundColor: colors.dangerSoft,
        icon: Icons.priority_high_rounded,
      ),
      PriorityLevel.medium => _PriorityVisualStyle(
        foregroundColor: colors.warning,
        backgroundColor: colors.warningSoft,
        icon: Icons.warning_amber_rounded,
      ),
      PriorityLevel.low => _PriorityVisualStyle(
        foregroundColor: colors.blue,
        backgroundColor: colors.infoSoft,
        icon: Icons.visibility_rounded,
      ),
    };
  }
}
