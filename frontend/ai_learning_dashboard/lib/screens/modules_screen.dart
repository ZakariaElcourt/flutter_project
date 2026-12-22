import 'package:flutter/material.dart';

import '../controllers/modules_controller.dart';
import '../l10n/l10n.dart';
import '../models/dashboard_models.dart';
import '../models/module_models.dart';
import '../screens/module_details_screen.dart';
import '../services/module_details_repository.dart';
import '../services/modules_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/module_card.dart';

/// Écran « Mes modules » permettant de rechercher, consulter, ajouter,
/// modifier et supprimer des modules académiques.
class ModulesScreen extends StatefulWidget {
  const ModulesScreen({
    super.key,
    this.controller,
    this.repository,
    this.moduleDetailsRepository,
    this.currentNavIndex = 1,
    this.onNavIndexChanged,
    this.showBottomNavigationBar = true,
    this.refreshToken = 0,
  });

  final ModulesController? controller;
  final ModulesRepository? repository;
  final ModuleDetailsRepository? moduleDetailsRepository;
  final int currentNavIndex;
  final ValueChanged<int>? onNavIndexChanged;
  final bool showBottomNavigationBar;
  final int refreshToken;

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen> {
  _ModuleSort _sort = _ModuleSort.defaultOrder;

  List<AcademicModule> get _sortedModules {
    final modules = [..._controller.filteredModules];
    if (_sort == _ModuleSort.defaultOrder) return modules;
    modules.sort((a, b) {
      final order = switch (_sort) {
        _ModuleSort.defaultOrder || _ModuleSort.name => 0,
        _ModuleSort.average => (b.average ?? -1).compareTo(a.average ?? -1),
        _ModuleSort.coefficient => b.coefficient.compareTo(a.coefficient),
      };
      return order != 0
          ? order
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return modules;
  }

  late final ModulesController _controller;
  late final bool _ownsController;
  late final TextEditingController _searchController;
  late int _selectedNavIndex;

  @override
  void initState() {
    super.initState();
    _selectedNavIndex = widget.currentNavIndex;
    _searchController = TextEditingController();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        ModulesController(
          repository: widget.repository ?? defaultModulesRepository,
        );

    if (_ownsController) {
      _controller.loadModules();
    }
  }

  @override
  void didUpdateWidget(covariant ModulesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) {
      _controller.loadModules();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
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

    setState(() => _selectedNavIndex = index);

    if (index != 1) {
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
      setState(() => _selectedNavIndex = 1);
    }
  }

  Future<void> _openModuleForm({AcademicModule? existingModule}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ModuleFormBottomSheet(
        controller: _controller,
        existingModule: existingModule,
      ),
    );

    if (saved == true && mounted) {
      final message = existingModule == null
          ? context.l10n.modulesAddedSuccess
          : context.l10n.modulesUpdatedSuccess;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _confirmAndDelete(AcademicModule module) async {
    final details = _controller.repository.fetchModule(module.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => FutureBuilder<AcademicModule>(
        future: details,
        builder: (context, snapshot) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            context.l10n.modulesDeleteQuestion,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: context.semanticColors.navy,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.modulesDeleteConfirmMessage(module.name)),
              if (snapshot.data?.revisionCounts case final counts?)
                Text(
                  context.l10n.revisionDeleteCounts(
                    counts['exams']!,
                    counts['decks']!,
                    counts['attempts']!,
                  ),
                )
              else
                Text(context.l10n.revisionCascade),
              const SizedBox(height: 12),
              if (snapshot.hasError)
                Text(context.l10n.modulesDeleteImpactUnavailable)
              else if (snapshot.data case final current?)
                if (current.assessmentsCount != null &&
                    current.studySessionsCount != null)
                  Text(
                    context.l10n.modulesDeleteImpact(
                      current.assessmentsCount!,
                      current.studySessionsCount!,
                    ),
                  )
                else
                  Text(context.l10n.modulesDeleteImpactUnavailable)
              else
                const LinearProgressIndicator(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: snapshot.hasData
                  ? () => Navigator.of(context).pop(true)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: context.semanticColors.danger,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(context.l10n.commonDelete),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final deleted = await _controller.deleteModule(module.id);
      if (deleted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.modulesDeletedMessage(module.name)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.localizedError(
                _controller.errorMessage,
                fallback: context.l10n.modulesDeleteError,
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openModuleDetails(AcademicModule module) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ModuleDetailsSheetContent(
        module: module,
        controller: _controller,
        onEdit: (details) {
          Navigator.of(context).pop();
          _openModuleForm(existingModule: details);
        },
        onOpenFullDetails: widget.moduleDetailsRepository == null
            ? null
            : (details) async {
                Navigator.of(context).pop();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (context) => ModuleDetailsScreen(
                      moduleId: details.id,
                      repository: widget.moduleDetailsRepository!,
                    ),
                  ),
                );
                if (mounted) await _controller.loadModules();
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: context.semanticColors.background,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 700
                    ? 28.0
                    : 18.0;
                final isWide =
                    constraints.maxWidth >= 720 &&
                    MediaQuery.textScalerOf(context).scale(16) < 24;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            16,
                            horizontalPadding,
                            12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _ModulesHeader(
                                modulesCount: _controller.allModules.length,
                                onAddModule: () => _openModuleForm(),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _ModuleSearchBar(
                                      controller: _searchController,
                                      query: _controller.searchQuery,
                                      onChanged: _controller.updateSearchQuery,
                                      onClear: () {
                                        _searchController.clear();
                                        _controller.updateSearchQuery('');
                                      },
                                    ),
                                  ),
                                  if (_controller.allModules.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    _ModuleSortMenu(
                                      value: _sort,
                                      onChanged: (sort) =>
                                          setState(() => _sort = sort),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: switch (_controller.status) {
                            ModulesStatus.loading =>
                              const _ModulesLoadingView(),
                            ModulesStatus.error => _ModulesErrorView(
                              message:
                                  _controller.errorMessage ??
                                  context.l10n.modulesLoadError,
                              onRetry: _controller.loadModules,
                            ),
                            ModulesStatus.empty => _ModulesEmptyView(
                              onAddModule: () => _openModuleForm(),
                              onRefresh: _controller.loadModules,
                            ),
                            ModulesStatus.loaded => _ModulesListView(
                              modules: _sortedModules,
                              searchQuery: _controller.searchQuery,
                              horizontalPadding: horizontalPadding,
                              isWide: isWide,
                              onRefresh: _controller.loadModules,
                              onClearSearch: () {
                                _searchController.clear();
                                _controller.updateSearchQuery('');
                              },
                              onViewDetails: _openModuleDetails,
                              onEdit: (module) =>
                                  _openModuleForm(existingModule: module),
                              onDelete: _confirmAndDelete,
                            ),
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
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

class _ModulesHeader extends StatelessWidget {
  const _ModulesHeader({required this.modulesCount, required this.onAddModule});

  final int modulesCount;
  final VoidCallback onAddModule;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(16) > 19;
            final title = Text(
              context.l10n.modulesTitle,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: context.semanticColors.navy,
                letterSpacing: -0.4,
              ),
            );
            final action = FilledButton.icon(
              onPressed: onAddModule,
              icon: const Icon(Icons.add_rounded, size: 19),
              label: Text(context.l10n.modulesAdd),
            );
            if (largeText || constraints.maxWidth < 305) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 8), action],
              );
            }
            return Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 10),
                action,
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.modulesSubtitle(modulesCount),
          style: textTheme.bodyMedium?.copyWith(
            color: context.semanticColors.textMuted,
          ),
        ),
      ],
    );
  }
}

enum _ModuleSort { defaultOrder, name, average, coefficient }

class _ModuleSortMenu extends StatelessWidget {
  const _ModuleSortMenu({required this.value, required this.onChanged});

  final _ModuleSort value;
  final ValueChanged<_ModuleSort> onChanged;

  @override
  Widget build(BuildContext context) {
    final (
      label,
      initial,
      name,
      score,
      coefficient,
    ) = switch (Localizations.localeOf(context).languageCode) {
      'fr' => (
        'Trier les modules',
        'Ordre initial',
        'Nom (A–Z)',
        'Meilleure moyenne',
        'Coefficient décroissant',
      ),
      'ar' => (
        'فرز الوحدات',
        'الترتيب الأصلي',
        'الاسم',
        'أعلى معدل',
        'المعامل تنازليًا',
      ),
      _ => (
        'Sort modules',
        'Original order',
        'Name (A–Z)',
        'Highest average',
        'Highest coefficient',
      ),
    };
    return PopupMenuButton<_ModuleSort>(
      key: const ValueKey('module-sort'),
      tooltip: label,
      initialValue: value,
      onSelected: onChanged,
      icon: Icon(
        Icons.sort_rounded,
        color: value == _ModuleSort.defaultOrder
            ? context.semanticColors.textSecondary
            : context.semanticColors.blue,
      ),
      itemBuilder: (context) => [
        for (final (sort, title) in [
          (_ModuleSort.defaultOrder, initial),
          (_ModuleSort.name, name),
          (_ModuleSort.average, score),
          (_ModuleSort.coefficient, coefficient),
        ])
          CheckedPopupMenuItem(
            value: sort,
            checked: value == sort,
            child: Text(title),
          ),
      ],
    );
  }
}

class _ModuleSearchBar extends StatelessWidget {
  const _ModuleSearchBar({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.shadowFor(context),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: context.l10n.modulesSearchHint,
          hintStyle: TextStyle(
            color: context.semanticColors.textMuted,
            fontSize: 14,
          ),
          fillColor: context.semanticColors.surface,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: context.semanticColors.textMuted,
          ),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  tooltip: context.l10n.modulesClearSearch,
                  onPressed: onClear,
                  icon: Icon(
                    Icons.close_rounded,
                    color: context.semanticColors.textMuted,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _ModulesListView extends StatelessWidget {
  const _ModulesListView({
    required this.modules,
    required this.searchQuery,
    required this.horizontalPadding,
    required this.isWide,
    required this.onRefresh,
    required this.onClearSearch,
    required this.onViewDetails,
    required this.onEdit,
    required this.onDelete,
  });

  final List<AcademicModule> modules;
  final String searchQuery;
  final double horizontalPadding;
  final bool isWide;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearSearch;
  final ValueChanged<AcademicModule> onViewDetails;
  final ValueChanged<AcademicModule> onEdit;
  final ValueChanged<AcademicModule> onDelete;

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.semanticColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.semanticColors.border),
              boxShadow: AppTheme.shadowFor(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.semanticColors.infoSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.search_off_rounded,
                    color: context.semanticColors.blue,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  context.l10n.modulesNoResultTitle(searchQuery),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.semanticColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.modulesNoResultSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.semanticColors.textSecondary),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.clear_rounded),
                  label: Text(context.l10n.modulesClearSearch),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: context.semanticColors.blue,
      onRefresh: onRefresh,
      child: isWide
          ? LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth =
                    (constraints.maxWidth - horizontalPadding * 2 - 14) / 2;
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    6,
                    horizontalPadding,
                    86,
                  ),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      for (final module in modules)
                        SizedBox(
                          width: cardWidth,
                          child: ModuleCard.academic(
                            academicModule: module,
                            onViewDetails: () => onViewDetails(module),
                            onEdit: () => onEdit(module),
                            onDelete: () => onDelete(module),
                          ),
                        ),
                    ],
                  ),
                );
              },
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                6,
                horizontalPadding,
                86,
              ),
              itemCount: modules.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final module = modules[index];
                return ModuleCard.academic(
                  academicModule: module,
                  onViewDetails: () => onViewDetails(module),
                  onEdit: () => onEdit(module),
                  onDelete: () => onDelete(module),
                );
              },
            ),
    );
  }
}

class _ModulesLoadingView extends StatelessWidget {
  const _ModulesLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        context.l10n.modulesLoading,
                        style: TextStyle(
                          color: context.semanticColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ModuleSkeletonCard(),
            ],
          );
        }
        return const _ModuleSkeletonCard();
      },
    );
  }
}

class _ModuleSkeletonCard extends StatelessWidget {
  const _ModuleSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 152,
      decoration: BoxDecoration(
        color: context.semanticColors.border.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }
}

class _ModulesEmptyView extends StatelessWidget {
  const _ModulesEmptyView({required this.onAddModule, required this.onRefresh});

  final VoidCallback onAddModule;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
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
                  color: context.semanticColors.infoSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: context.semanticColors.blue,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.modulesEmptyTitle,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.modulesEmptyDescription,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAddModule,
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
                label: Text(context.l10n.modulesAdd),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.l10n.commonRefresh),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModulesErrorView extends StatelessWidget {
  const _ModulesErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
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
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.commonLoadError,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.localizedError(message),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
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

class _ModuleFormBottomSheet extends StatefulWidget {
  const _ModuleFormBottomSheet({required this.controller, this.existingModule});

  final ModulesController controller;
  final AcademicModule? existingModule;

  @override
  State<_ModuleFormBottomSheet> createState() => _ModuleFormBottomSheetState();
}

class _ModuleFormBottomSheetState extends State<_ModuleFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _coefficientController;

  bool get _isEditing => widget.existingModule != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingModule?.name ?? '',
    );
    _codeController = TextEditingController(
      text: widget.existingModule?.code ?? '',
    );
    _coefficientController = TextEditingController(
      text: widget.existingModule != null
          ? widget.existingModule!.coefficient.toStringAsFixed(1)
          : '2.0',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _coefficientController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final code = _codeController.text.trim();
    final coefficient = double.parse(
      _coefficientController.text.trim().replaceAll(',', '.'),
    );

    final bool success;
    if (_isEditing) {
      success = await widget.controller.updateModule(
        widget.existingModule!.id,
        UpdateModuleRequest(name: name, code: code, coefficient: coefficient),
      );
    } else {
      success = await widget.controller.createModule(
        CreateModuleRequest(name: name, code: code, coefficient: coefficient),
      );
    }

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
                _isEditing ? context.l10n.modulesEdit : context.l10n.modulesAdd,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.semanticColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? context.l10n.modulesEditSubtitle
                    : context.l10n.modulesCreateSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: context.l10n.modulesNameLabel,
                  hintText: 'Ex. Intelligence Artificielle',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.l10n.modulesNameRequired;
                  }
                  if (value.trim().length > 150) {
                    return context.l10n.modulesNameTooLong;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: context.l10n.modulesCodeLabel,
                  hintText: 'Ex. IA-405',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.l10n.modulesCodeRequired;
                  }
                  if (value.trim().length > 50) {
                    return context.l10n.modulesCodeTooLong;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _coefficientController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.modulesCoefficientLabel,
                  hintText: 'Ex. 2.5',
                ),
                validator: (value) {
                  final normalized = value?.trim().replaceAll(',', '.') ?? '';
                  final parsed = double.tryParse(normalized);
                  if (parsed == null || parsed <= 0) {
                    return context.l10n.modulesCoefficientInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final mutating = widget.controller.isMutating;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.controller.errorMessage != null) ...[
                        Text(
                          context.localizedError(
                            widget.controller.errorMessage,
                          ),
                          style: TextStyle(
                            color: context.semanticColors.danger,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: mutating
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    context.semanticColors.textSecondary,
                                side: BorderSide(
                                  color: context.semanticColors.border,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                context.l10n.commonCancel,
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: mutating ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: mutating
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimary,
                                      ),
                                    )
                                  : Text(
                                      context.l10n.commonSave,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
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

class _ModuleDetailsBottomSheet extends StatelessWidget {
  const _ModuleDetailsBottomSheet({
    required this.module,
    required this.onEdit,
    this.onOpenFullDetails,
  });

  final AcademicModule module;
  final VoidCallback onEdit;
  final VoidCallback? onOpenFullDetails;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: context.semanticColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: SingleChildScrollView(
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
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    module.name,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.semanticColors.navy,
                    ),
                  ),
                ),
                if (module.code != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.semanticColors.infoSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      module.code!,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: context.semanticColors.blue,
                      ),
                    ),
                  ),
              ],
            ),
            if (module.description != null &&
                module.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                module.description!,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _DetailMetricChip(
                  label: context.l10n.modulesCoefficientLabel,
                  value: AcademicFormatters.formatScore(module.coefficient),
                  color: context.semanticColors.violet,
                ),
                if (module.average != null)
                  _DetailMetricChip(
                    label: context.l10n.modulesAverageLabel,
                    value:
                        '${AcademicFormatters.formatScore(module.average!)} / 20',
                    color: context.semanticColors.blue,
                  ),
                if (module.assessmentsCount != null)
                  _DetailMetricChip(
                    label: context.l10n.commonAssessmentsLabel,
                    value: '${module.assessmentsCount}',
                    color: context.semanticColors.navy,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (onOpenFullDetails != null) ...[
              OutlinedButton.icon(
                onPressed: onOpenFullDetails,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(context.l10n.modulesViewFullDetails),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              onPressed: onEdit,
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: Text(
                context.l10n.modulesEditThis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleDetailsSheetContent extends StatefulWidget {
  const _ModuleDetailsSheetContent({
    required this.module,
    required this.controller,
    required this.onEdit,
    this.onOpenFullDetails,
  });

  final AcademicModule module;
  final ModulesController controller;
  final ValueChanged<AcademicModule> onEdit;
  final ValueChanged<AcademicModule>? onOpenFullDetails;

  @override
  State<_ModuleDetailsSheetContent> createState() =>
      _ModuleDetailsSheetContentState();
}

class _ModuleDetailsSheetContentState
    extends State<_ModuleDetailsSheetContent> {
  late Future<AcademicModule> _moduleFuture;

  @override
  void initState() {
    super.initState();
    _loadModule();
  }

  void _loadModule() {
    _moduleFuture = widget.controller.fetchModule(widget.module.id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AcademicModule>(
      future: _moduleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: 220,
            child: Center(
              child: CircularProgressIndicator(
                color: context.semanticColors.blue,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ModulesRepositoryException
              ? error.message
              : context.l10n.modulesLoadDetailsError('$error');
          return Container(
            decoration: BoxDecoration(
              color: context.semanticColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.localizedError(message),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.semanticColors.danger),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => setState(_loadModule),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.l10n.commonRetry),
                ),
              ],
            ),
          );
        }

        final module = snapshot.requireData;
        return _ModuleDetailsBottomSheet(
          module: module,
          onEdit: () => widget.onEdit(module),
          onOpenFullDetails: widget.onOpenFullDetails == null
              ? null
              : () => widget.onOpenFullDetails!(module),
        );
      },
    );
  }
}

class _DetailMetricChip extends StatelessWidget {
  const _DetailMetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 105,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: context.semanticColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.semanticColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: context.semanticColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
