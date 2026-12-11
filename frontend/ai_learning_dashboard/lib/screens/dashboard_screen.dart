import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../controllers/dashboard_controller.dart';
import '../l10n/l10n.dart';
import '../models/dashboard_models.dart';
import '../models/api/assessment_model.dart';
import '../models/api/dashboard_model.dart';
import '../models/api/module_model.dart';
import '../models/api/statistics_model.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/module_card.dart';
import '../widgets/progress_chart.dart';
import '../widgets/stat_card.dart';

/// Écran principal Dashboard de l'application AI Learning Dashboard.
///
/// L'écran délègue la logique métier et l'accès aux données au contrôleur.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.controller,
    this.repository,
    this.currentNavIndex = 0,
    this.onNavIndexChanged,
    this.showBottomNavigationBar = true,
  });

  final DashboardController? controller;
  final DashboardRepository? repository;
  final int currentNavIndex;
  final ValueChanged<int>? onNavIndexChanged;
  final bool showBottomNavigationBar;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardController _controller;
  late final bool _ownsController;
  late int _selectedNavIndex;
  bool _isOpeningAddAssessment = false;

  @override
  void initState() {
    super.initState();
    _selectedNavIndex = widget.currentNavIndex;
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        DashboardController(
          repository: widget.repository ?? defaultDashboardRepository,
        );

    if (_ownsController) {
      _controller.loadDashboard();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleNavSelection(int index) {
    if (widget.onNavIndexChanged != null) {
      widget.onNavIndexChanged!(index);
      return;
    }

    setState(() {
      _selectedNavIndex = index;
    });

    if (index != 0) {
      final l10n = context.l10n;
      final labels = [
        l10n.navHome,
        l10n.navModules,
        l10n.navSessions,
        l10n.navStatistics,
        l10n.navAi,
        l10n.navProfile,
      ];
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.commonNavigationReady(labels[index])),
            behavior: SnackBarBehavior.floating,
          ),
        );
      setState(() {
        _selectedNavIndex = 0;
      });
    }
  }

  Future<void> _openAddAssessmentSheet() async {
    if (_isOpeningAddAssessment) return;
    _isOpeningAddAssessment = true;

    try {
      final modules = await _controller.loadModules();
      if (!mounted) return;
      if (modules.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.dashboardNoModulesFirst),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final created = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _AddAssessmentBottomSheet(
          modules: modules,
          controller: _controller,
        ),
      );

      if (created == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.dashboardAssessmentAdded),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.localizedError(error.message)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.dashboardLoadModulesError('$error')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isOpeningAddAssessment = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final data = _controller.data;
        final canAddAssessment =
            _controller.status == DashboardStatus.loaded ||
            _controller.status == DashboardStatus.empty;

        return Scaffold(
          backgroundColor: context.semanticColors.background,
          body: SafeArea(
            child: switch (_controller.status) {
              DashboardStatus.loading => const _DashboardLoadingView(),
              DashboardStatus.error => _DashboardErrorView(
                message: context.localizedError(
                  _controller.errorMessage,
                  fallback: context.l10n.dashboardLoadError,
                ),
                onRetry: _controller.refreshDashboard,
              ),
              DashboardStatus.empty => _DashboardEmptyView(
                onRefresh: _controller.refreshDashboard,
                onAddAssessment: _openAddAssessmentSheet,
              ),
              DashboardStatus.loaded => _DashboardLoadedView(
                data: data!,
                onRefresh: _controller.refreshDashboard,
              ),
            },
          ),
          floatingActionButton: canAddAssessment
              ? FloatingActionButton.extended(
                  onPressed: _openAddAssessmentSheet,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    context.l10n.assessmentAddButton,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              : null,
          bottomNavigationBar: widget.showBottomNavigationBar
              ? AppBottomNav(
                  currentIndex: widget.onNavIndexChanged == null
                      ? _selectedNavIndex
                      : widget.currentNavIndex,
                  onDestinationSelected: _handleNavSelection,
                )
              : null,
        );
      },
    );
  }
}

class _DashboardLoadedView extends StatelessWidget {
  const _DashboardLoadedView({required this.data, required this.onRefresh});

  final DashboardModel data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 700 ? 28.0 : 18.0;
        final isWide = constraints.maxWidth >= 640;

        return RefreshIndicator(
          color: context.semanticColors.blue,
          onRefresh: onRefresh,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  16,
                  horizontalPadding,
                  104,
                ),
                children: [
                  _DashboardHeader(onRefresh: onRefresh),
                  const SizedBox(height: 20),
                  _OverallAverageHeroCard(data: data),
                  const SizedBox(height: 18),
                  _StatsSection(data: data, isWide: isWide),
                  const SizedBox(height: 22),
                  ProgressChart(
                    points: data.gradeEvolution
                        .map(
                          (assessment) => GradePoint(
                            label: AcademicFormatters.formatShortDate(
                              assessment.assessmentDate,
                            ),
                            score: assessment.score,
                            date: assessment.assessmentDate,
                            moduleName: assessment.moduleName,
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 26),
                  _SectionHeader(
                    title: context.l10n.statisticsAveragesByModule,
                    count: data.modules.length,
                    subtitle: context.l10n.dashboardModulesAverageSubtitle,
                  ),
                  const SizedBox(height: 12),
                  _WatchedModulesSection(modules: data.modules, isWide: isWide),
                  const SizedBox(height: 26),
                  _SectionHeader(
                    title: context.l10n.dashboardLatestAssessments,
                    count: data.recentAssessments.length,
                    subtitle: context.l10n.dashboardLatestAssessmentsSubtitle,
                  ),
                  const SizedBox(height: 12),
                  _RecentAssessmentsSection(
                    assessments: data.recentAssessments,
                  ),
                  const SizedBox(height: 26),
                  _SectionHeader(
                    title: context.l10n.dashboardRecentSessions,
                    subtitle: context.l10n.dashboardRecentSessionsSubtitle,
                    count: data.recentStudySessions.length,
                  ),
                  const SizedBox(height: 12),
                  if (data.recentStudySessions.isEmpty)
                    Text(context.l10n.sessionsEmptyTitle)
                  else
                    for (final session in data.recentStudySessions)
                      ListTile(
                        leading: const Icon(Icons.timer_outlined),
                        title: Text(session.title),
                        subtitle: Text(
                          context.l10n.dashboardSessionMetadata(
                            session.moduleName,
                            MaterialLocalizations.of(context)
                                .formatShortDate(session.date),
                          ),
                        ),
                        trailing: Text(
                          context.l10n.sessionsMinutesValue(
                            session.durationMinutes,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const _StudentAvatar(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.dashboardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l10n.dashboardSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.semanticColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: context.semanticColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.semanticColors.border),
          ),
          child: IconButton(
            tooltip: context.l10n.commonRefresh,
            onPressed: onRefresh,
            icon: Icon(
              Icons.refresh_rounded,
              color: context.semanticColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}

class _StudentAvatar extends StatelessWidget {
  const _StudentAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [context.semanticColors.blue, context.semanticColors.violet],
        ),
      ),
      child: CircleAvatar(
        radius: 24,
        backgroundColor: context.semanticColors.navy,
        child: const Text(
          'AI',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _OverallAverageHeroCard extends StatelessWidget {
  const _OverallAverageHeroCard({required this.data});

  final DashboardModel data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final average = data.overallAverage;
    final progress = average == null ? null : (average / 20.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.semanticColors.navy,
            context.semanticColors.blue,
            context.semanticColors.violet,
          ],
          stops: [0.0, 0.62, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: context.semanticColors.blue.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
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
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  context.l10n.dashboardWeightedAverage,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            context.l10n.dashboardOverallAverage,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                average == null ? '—' : AcademicFormatters.formatScore(average),
                style: textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              if (average != null) ...[
                const SizedBox(width: 6),
                Text(
                  '/ 20',
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.22),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.dashboardAverageFromCoefficients,
              style: textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                fontWeight: FontWeight.w500,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.dashboardAddAssessmentForAverage,
              style: textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.data, required this.isWide});

  final DashboardModel data;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final modulesCard = StatCard(
      title: l10n.dashboardModulesCountTitle,
      value: '${data.totalModules}',
      subtitle: l10n.dashboardModulesCountSubtitle,
      icon: Icons.layers_rounded,
      accentColor: context.semanticColors.blue,
    );

    final assessmentsCard = StatCard(
      title: l10n.dashboardAssessmentsCountTitle,
      value: '${data.totalAssessments}',
      subtitle: l10n.dashboardAssessmentsCountSubtitle,
      icon: Icons.fact_check_rounded,
      accentColor: context.semanticColors.violet,
    );

    final studyCard = StatCard(
      title: l10n.dashboardTotalStudyTime,
      value: data.totalStudyTime,
      subtitle: l10n.dashboardTotalMinutes(data.totalStudyMinutes),
      icon: Icons.timer_rounded,
      accentColor: context.semanticColors.navy,
      isHorizontal: !isWide,
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: modulesCard),
          const SizedBox(width: 14),
          Expanded(child: assessmentsCard),
          const SizedBox(width: 14),
          Expanded(child: studyCard),
        ],
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: modulesCard),
            const SizedBox(width: 12),
            Expanded(child: assessmentsCard),
          ],
        ),
        const SizedBox(height: 12),
        studyCard,
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.subtitle,
  });

  final String title;
  final int count;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.semanticColors.navy,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.semanticColors.infoSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.semanticColors.blue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WatchedModulesSection extends StatelessWidget {
  const _WatchedModulesSection({required this.modules, required this.isWide});

  final List<ModuleStatisticsModel> modules;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) {
      return _InlineEmptyCard(
        icon: Icons.menu_book_rounded,
        color: context.semanticColors.blue,
        message: context.l10n.dashboardNoModuleYet,
      );
    }

    if (!isWide) {
      return Column(
        children: [
          for (var i = 0; i < modules.length; i++) ...[
            ModuleCard.statistics(module: modules[i]),
            if (i < modules.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: modules
          .map(
            (module) => SizedBox(
              width: 440,
              child: ModuleCard.statistics(module: module),
            ),
          )
          .toList(),
    );
  }
}

class _RecentAssessmentsSection extends StatelessWidget {
  const _RecentAssessmentsSection({required this.assessments});

  final List<AssessmentModel> assessments;

  @override
  Widget build(BuildContext context) {
    if (assessments.isEmpty) {
      return _InlineEmptyCard(
        icon: Icons.assignment_outlined,
        color: context.semanticColors.blue,
        message: context.l10n.dashboardNoAssessmentYet,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.semanticColors.border),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: Column(
        children: [
          for (var i = 0; i < assessments.length; i++) ...[
            _AssessmentTile(assessment: assessments[i]),
            if (i < assessments.length - 1)
              Divider(
                height: 1,
                indent: 68,
                color: context.semanticColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _AssessmentTile extends StatelessWidget {
  const _AssessmentTile({required this.assessment});

  final AssessmentModel assessment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scoreColor = _scoreColor(context, assessment.score);
    final scoreSoftColor = _scoreSoftColor(context, assessment.score);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.semanticColors.infoSoft,
              borderRadius: BorderRadius.circular(14),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.semanticColors.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${assessment.moduleName ?? context.l10n.commonModuleWithId(assessment.moduleId)} • '
                  '${AcademicFormatters.formatShortDate(assessment.assessmentDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: context.semanticColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: scoreSoftColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${AcademicFormatters.formatScore(assessment.score)} / 20',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: scoreColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _scoreColor(BuildContext context, double score) {
    if (score >= 14) return context.semanticColors.success;
    if (score >= 10) return context.semanticColors.blue;
    return context.semanticColors.danger;
  }

  Color _scoreSoftColor(BuildContext context, double score) {
    if (score >= 14) return context.semanticColors.successSoft;
    if (score >= 10) return context.semanticColors.infoSoft;
    return context.semanticColors.dangerSoft;
  }
}

class _InlineEmptyCard extends StatelessWidget {
  const _InlineEmptyCard({
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.semanticColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.semanticColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
      children: [
        Row(
          children: [
            _SkeletonBox(width: 52, height: 52, radius: 26),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBox(width: 160, height: 22, radius: 8),
                  SizedBox(height: 8),
                  _SkeletonBox(width: 210, height: 14, radius: 6),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.semanticColors.blue,
              ),
            ),
            SizedBox(width: 10),
            Text(
              context.l10n.dashboardLoading,
              style: TextStyle(
                color: context.semanticColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        SizedBox(height: 18),
        _SkeletonBox(width: double.infinity, height: 180, radius: 24),
        SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _SkeletonBox(
                width: double.infinity,
                height: 126,
                radius: 20,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _SkeletonBox(
                width: double.infinity,
                height: 126,
                radius: 20,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        _SkeletonBox(width: double.infinity, height: 78, radius: 20),
        SizedBox(height: 22),
        _SkeletonBox(width: double.infinity, height: 260, radius: 22),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.radius,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.semanticColors.border.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _DashboardEmptyView extends StatelessWidget {
  const _DashboardEmptyView({
    required this.onRefresh,
    required this.onAddAssessment,
  });

  final VoidCallback onRefresh;
  final VoidCallback onAddAssessment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      child: Column(
        children: [
          _DashboardHeader(onRefresh: onRefresh),
          const SizedBox(height: 56),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: context.semanticColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: context.semanticColors.border),
              boxShadow: AppTheme.shadowFor(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.semanticColors.infoSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.analytics_outlined,
                    color: context.semanticColors.blue,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  context.l10n.dashboardEmptyStateTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.semanticColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.dashboardEmptyStateBody,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.semanticColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: onAddAssessment,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.semanticColors.blue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.l10n.assessmentAddButton),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.l10n.commonRefresh),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardErrorView extends StatelessWidget {
  const _DashboardErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: context.semanticColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.semanticColors.border),
            boxShadow: AppTheme.shadowFor(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.semanticColors.dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_rounded,
                  color: context.semanticColors.danger,
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                context.l10n.commonLoadError,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: context.semanticColors.navy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.l10n.commonRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddAssessmentBottomSheet extends StatefulWidget {
  const _AddAssessmentBottomSheet({
    required this.modules,
    required this.controller,
  });

  final List<ModuleModel> modules;
  final DashboardController controller;

  @override
  State<_AddAssessmentBottomSheet> createState() =>
      _AddAssessmentBottomSheetState();
}

class _AddAssessmentBottomSheetState extends State<_AddAssessmentBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _scoreController = TextEditingController();
  final _studyDurationController = TextEditingController(text: '0');

  late ModuleModel _selectedModule;
  late DateTime _assessmentDate;

  @override
  void initState() {
    super.initState();
    _selectedModule = widget.modules.first;
    _assessmentDate = DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scoreController.dispose();
    _studyDurationController.dispose();
    super.dispose();
  }

  Future<void> _pickAssessmentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _assessmentDate,
      firstDate: DateTime(_assessmentDate.year - 5),
      lastDate: DateTime(_assessmentDate.year + 2),
      helpText: context.l10n.assessmentDateLabel,
      cancelText: context.l10n.commonCancel,
      confirmText: context.l10n.commonConfirm,
    );
    if (picked != null && mounted) {
      setState(() => _assessmentDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedScore = double.parse(
      _scoreController.text.trim().replaceAll(',', '.'),
    );
    final studyDuration = int.parse(_studyDurationController.text.trim());

    final success = await widget.controller.addAssessment(
      DashboardAssessmentInput(
        title: _titleController.text.trim(),
        moduleId: _selectedModule.id,
        score: parsedScore,
        assessmentDate: _assessmentDate,
        studyDuration: studyDuration,
      ),
    );

    if (success && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 22),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.semanticColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.assessmentAddButton,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.assessmentFormSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: context.l10n.assessmentTitleLabel,
                  hintText: 'Ex. Partiel Algorithmes',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.l10n.assessmentTitleRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<ModuleModel>(
                initialValue: _selectedModule,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.l10n.commonModuleLabel,
                ),
                items: widget.modules
                    .map(
                      (module) => DropdownMenuItem(
                        value: module,
                        child: Text(
                          '${module.code} — ${module.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedModule = value);
                  }
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _scoreController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.l10n.assessmentScoreLabel,
                        hintText: '15,5',
                      ),
                      validator: (value) {
                        final normalized =
                            value?.trim().replaceAll(',', '.') ?? '';
                        final parsed = double.tryParse(normalized);
                        if (parsed == null || parsed < 0 || parsed > 20) {
                          return context.l10n.assessmentScoreRange;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _studyDurationController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.l10n.assessmentStudyMinutesLabel,
                        hintText: '90',
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return context.l10n.assessmentNonNegativeInteger;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.calendar_today_outlined,
                    color: context.semanticColors.blue,
                  ),
                  title: Text(context.l10n.assessmentDateLabel),
                  subtitle: Text(
                    AcademicFormatters.formatShortDate(_assessmentDate),
                  ),
                  trailing: const Icon(Icons.expand_more_rounded),
                  onTap: _pickAssessmentDate,
                ),
              ),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final submitting = widget.controller.isSubmitting;
                  final errorMessage = widget.controller.errorMessage;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (errorMessage != null) ...[
                        Text(
                          context.localizedError(errorMessage),
                          style: TextStyle(
                            color: context.semanticColors.danger,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      FilledButton.icon(
                        onPressed: submitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: context.semanticColors.navy,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          submitting
                              ? context.l10n.commonSaving
                              : context.l10n.assessmentSaveButton,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
