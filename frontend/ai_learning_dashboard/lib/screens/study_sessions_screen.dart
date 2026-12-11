import 'package:flutter/material.dart';

import '../controllers/study_sessions_controller.dart';
import '../l10n/l10n.dart';
import '../models/api/study_session_model.dart';
import '../models/module_models.dart';
import '../services/modules_repository.dart';
import '../services/study_sessions_repository.dart';
import '../services/study_reminder_service.dart';
import 'study_reminders_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_loading_skeleton.dart';

class StudySessionsScreen extends StatefulWidget {
  const StudySessionsScreen({
    super.key,
    this.controller,
    this.repository,
    this.modulesRepository,
    this.notificationsEnabled = true,
  });

  final StudySessionsController? controller;
  final StudySessionsRepository? repository;
  final ModulesRepository? modulesRepository;
  final bool notificationsEnabled;

  @override
  State<StudySessionsScreen> createState() => _StudySessionsScreenState();
}

class _StudySessionsScreenState extends State<StudySessionsScreen> {
  _SessionPeriod _period = _SessionPeriod.all;

  late final StudySessionsController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        StudySessionsController(
          repository: widget.repository ?? defaultStudySessionsRepository,
          modulesRepository:
              widget.modulesRepository ?? defaultModulesRepository,
        );
    if (_ownsController) _controller.load();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _openForm({StudySessionModel? session}) async {
    if (_controller.modules.isEmpty) {
      _showMessage(context.l10n.sessionsNeedModuleFirst, isError: true);
      return;
    }

    final initialModuleId =
        session?.moduleId.toString() ??
        (_controller.modules.any(
              (module) => module.id == _controller.selectedModuleId,
            )
            ? _controller.selectedModuleId
            : _controller.modules.first.id);
    final input = await showDialog<StudySessionInput>(
      context: context,
      builder: (context) => _StudySessionFormDialog(
        modules: _controller.modules,
        initialModuleId: initialModuleId!,
        session: session,
      ),
    );
    if (input == null || !mounted) return;

    final success = session == null
        ? await _controller.createStudySession(input)
        : await _controller.updateStudySession(session.id, input);
    if (!mounted) return;
    _showMutationResult(
      success,
      session == null
          ? context.l10n.sessionsAdded
          : context.l10n.sessionsUpdated,
    );
  }

  Future<void> _confirmDelete(StudySessionModel session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.sessionsDeleteConfirmTitle),
        content: Text(context.l10n.sessionsDeleteConfirmBody(session.title)),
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

    final success = await _controller.deleteStudySession(session.id);
    if (mounted) _showMutationResult(success, context.l10n.sessionsDeleted);
  }

  void _showMutationResult(bool success, String successMessage) {
    if (!success) {
      _showMessage(
        context.localizedError(
          _controller.errorMessage,
          fallback: context.l10n.sessionsOperationFailed,
        ),
        isError: true,
      );
      return;
    }
    if (_controller.status == StudySessionsStatus.error) {
      _showMessage(
        context.l10n.sessionsRefreshAfterOperationFailed,
        isError: true,
      );
      return;
    }
    _showMessage(successMessage);
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? context.semanticColors.danger
              : context.semanticColors.navy,
          behavior: SnackBarBehavior.floating,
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
          appBar: AppBar(
            title: Text(
              context.l10n.sessionsTitle,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              if (StudyReminderService.isSupported)
                IconButton(
                  tooltip: context.l10n.remindersTitle,
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StudyRemindersScreen(
                        notificationsEnabled: widget.notificationsEnabled,
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: context.l10n.sessionsRefreshTooltip,
                onPressed: _controller.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: switch (_controller.status) {
            StudySessionsStatus.loading => AppLoadingSkeleton(
              label: context.l10n.commonLoading,
            ),
            StudySessionsStatus.error => _LoadErrorView(
              message:
                  _controller.errorMessage ?? context.l10n.sessionsLoadError,
              onRetry: _controller.load,
            ),
            StudySessionsStatus.loaded ||
            StudySessionsStatus.empty => _StudySessionsContent(
              controller: _controller,
              period: _period,
              onPeriodChanged: (period) => setState(() => _period = period),
              onAdd: () => _openForm(),
              onEdit: (session) => _openForm(session: session),
              onDelete: _confirmDelete,
            ),
          },
          floatingActionButton:
              _controller.status == StudySessionsStatus.error ||
                  _controller.status == StudySessionsStatus.loading
              ? null
              : FloatingActionButton.extended(
                  heroTag: 'study-sessions-fab',
                  onPressed: _controller.isMutating ? null : _openForm,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.l10n.sessionsAddAction),
                ),
        );
      },
    );
  }
}

enum _SessionPeriod { all, week, month }

String _periodLabel(BuildContext context, _SessionPeriod period) {
  final labels = switch (Localizations.localeOf(context).languageCode) {
    'fr' => ['Toutes les dates', '7 derniers jours', '30 derniers jours'],
    'ar' => ['كل التواريخ', 'آخر ٧ أيام', 'آخر ٣٠ يومًا'],
    _ => ['All dates', 'Last 7 days', 'Last 30 days'],
  };
  return labels[period.index];
}

class _StudySessionsContent extends StatelessWidget {
  const _StudySessionsContent({
    required this.controller,
    required this.period,
    required this.onPeriodChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final StudySessionsController controller;
  final _SessionPeriod period;
  final ValueChanged<_SessionPeriod> onPeriodChanged;
  final VoidCallback onAdd;
  final ValueChanged<StudySessionModel> onEdit;
  final ValueChanged<StudySessionModel> onDelete;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final range = switch (period) {
      _SessionPeriod.all => null,
      _SessionPeriod.week => DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      _SessionPeriod.month => DateTimeRange(
        start: today.subtract(const Duration(days: 29)),
        end: today,
      ),
    };
    final moduleId = controller.selectedModuleId;
    final sessions = controller.sessions.where((session) {
      if (moduleId != null && session.moduleId.toString() != moduleId) {
        return false;
      }
      if (range == null) return true;
      final date = DateUtils.dateOnly(session.sessionDate);
      return !date.isBefore(DateUtils.dateOnly(range.start)) &&
          !date.isAfter(DateUtils.dateOnly(range.end));
    }).toList();
    final minutes = sessions.fold(
      0,
      (sum, session) => sum + session.durationMinutes,
    );
    final activeDays = sessions
        .map((s) => DateUtils.dateOnly(s.sessionDate))
        .toSet()
        .length;
    final moduleNames = {
      for (final module in controller.modules) module.id: module.name,
    };
    final filter = _ModuleFilter(
      modules: controller.modules,
      selectedModuleId: controller.selectedModuleId,
      onChanged: controller.setModuleFilter,
    );
    final history = Semantics(
      header: true,
      child: Text(switch (Localizations.localeOf(context).languageCode) {
        'fr' => 'Historique des séances',
        'ar' => 'سجل جلسات الدراسة',
        _ => 'Study history',
      }, style: Theme.of(context).textTheme.titleLarge),
    );
    return RefreshIndicator(
      color: context.semanticColors.blue,
      onRefresh: controller.refresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= 720 &&
                  MediaQuery.textScalerOf(context).scale(16) < 24;
              final padding = wide ? 28.0 : 18.0;
              final cards = [
                for (final session in sessions)
                  _StudySessionCard(
                    session: session,
                    moduleName:
                        moduleNames[session.moduleId.toString()] ??
                        'Module ${session.moduleId}',
                    onEdit: () => onEdit(session),
                    onDelete: () => onDelete(session),
                    isBusy: controller.isMutating,
                  ),
              ];
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(padding, 12, padding, 100),
                children: [
                  _StudySummaryCard(
                    sessionCount: sessions.length,
                    totalMinutes: minutes,
                    activeDays: activeDays,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: filter),
                      PopupMenuButton<_SessionPeriod>(
                        key: const ValueKey('sessions-period'),
                        initialValue: period,
                        tooltip: context.l10n.dateRangeChoose,
                        icon: const Icon(Icons.date_range_outlined),
                        onSelected: onPeriodChanged,
                        itemBuilder: (context) => [
                          for (final value in _SessionPeriod.values)
                            CheckedPopupMenuItem(
                              value: value,
                              checked: period == value,
                              child: Text(_periodLabel(context, value)),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (range != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _periodLabel(context, period),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.semanticColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  if (sessions.isEmpty)
                    _EmptySessionsView(
                      hasModules: controller.modules.isNotEmpty,
                      hasFilter:
                          controller.selectedModuleId != null || range != null,
                      onAdd: onAdd,
                    )
                  else ...[
                    history,
                    const SizedBox(height: 10),
                    if (wide)
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final card in cards)
                            SizedBox(
                              width:
                                  (constraints.maxWidth - padding * 2 - 12) / 2,
                              child: card,
                            ),
                        ],
                      )
                    else
                      for (final card in cards)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: card,
                        ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StudySummaryCard extends StatelessWidget {
  const _StudySummaryCard({
    required this.sessionCount,
    required this.totalMinutes,
    required this.activeDays,
  });

  final int sessionCount;
  final int totalMinutes;
  final int activeDays;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final days = switch (Localizations.localeOf(context).languageCode) {
      'fr' => '$activeDays jour(s) étudié(s)',
      'ar' => '$activeDays أيام دراسة',
      _ => '$activeDays active study days',
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.infoSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(Icons.timer_outlined, color: colors.blue),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.sessionsTotalTimeLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.sessionsMinutesValue(totalMinutes),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(context.l10n.sessionsCount(sessionCount)),
                      if (activeDays > 0)
                        Text(
                          days,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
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
    return InputDecorator(
      decoration: InputDecoration(
        labelText: context.l10n.commonFilterByModule,
        prefixIcon: const Icon(Icons.filter_list_rounded),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: selectedModuleId,
          isExpanded: true,
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(context.l10n.commonAllModules),
            ),
            ...modules.map(
              (module) => DropdownMenuItem<String?>(
                value: module.id,
                child: Text(module.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _EmptySessionsView extends StatelessWidget {
  const _EmptySessionsView({
    required this.hasModules,
    required this.hasFilter,
    required this.onAdd,
  });

  final bool hasModules;
  final bool hasFilter;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final title = hasFilter
        ? context.l10n.sessionsEmptyFilteredTitle
        : context.l10n.sessionsEmptyTitle;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.event_note_rounded,
              size: 44,
              color: context.semanticColors.blue,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasModules
                  ? context.l10n.sessionsEmptyAddHint
                  : context.l10n.sessionsEmptyNeedModule,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.semanticColors.textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(context.l10n.sessionsAddAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudySessionCard extends StatelessWidget {
  const _StudySessionCard({
    required this.session,
    required this.moduleName,
    required this.onEdit,
    required this.onDelete,
    required this.isBusy,
  });

  final StudySessionModel session;
  final String moduleName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    session.title,
                    style: TextStyle(
                      color: context.semanticColors.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.sessionsEditTooltip(session.title),
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: context.l10n.sessionsDeleteTooltip(session.title),
                  onPressed: isBusy ? null : onDelete,
                  color: context.semanticColors.danger,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Text(
              moduleName,
              style: TextStyle(
                color: context.semanticColors.blue,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _SessionMeta(
                  icon: Icons.calendar_today_outlined,
                  label: _formatDate(session.sessionDate),
                ),
                _SessionMeta(
                  icon: Icons.schedule_rounded,
                  label: '${session.durationMinutes} min',
                ),
              ],
            ),
            if (session.description?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(
                session.description!,
                style: TextStyle(color: context.semanticColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SessionMeta extends StatelessWidget {
  const _SessionMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: context.semanticColors.textMuted),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: context.semanticColors.textSecondary),
        ),
      ],
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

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
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.commonLoadError,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontSize: 18,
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

class _StudySessionFormDialog extends StatefulWidget {
  const _StudySessionFormDialog({
    required this.modules,
    required this.initialModuleId,
    this.session,
  });

  final List<AcademicModule> modules;
  final String initialModuleId;
  final StudySessionModel? session;

  @override
  State<_StudySessionFormDialog> createState() =>
      _StudySessionFormDialogState();
}

class _StudySessionFormDialogState extends State<_StudySessionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _descriptionController;
  late String? _selectedModuleId;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    _titleController = TextEditingController(text: session?.title ?? '');
    _durationController = TextEditingController(
      text: session?.durationMinutes.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: session?.description ?? '',
    );
    _selectedModuleId = session?.moduleId.toString() ?? widget.initialModuleId;
    _selectedDate = session?.sessionDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final moduleId = int.tryParse(_selectedModuleId ?? '');
    if (moduleId == null || moduleId <= 0) return;

    Navigator.of(context).pop(
      StudySessionInput(
        moduleId: moduleId,
        title: _titleController.text.trim(),
        sessionDate: _selectedDate,
        durationMinutes: int.parse(_durationController.text.trim()),
        description: _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.session != null;
    final isLinked = widget.session?.assessmentId != null;
    return AlertDialog(
      title: Text(
        isEditing ? context.l10n.sessionsEdit : context.l10n.sessionsAdd,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: context.l10n.sessionsTitleLabel,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? context.l10n.sessionsTitleRequired
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedModuleId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.l10n.commonModuleLabel,
                  ),
                  items: widget.modules
                      .map(
                        (module) => DropdownMenuItem(
                          value: module.id,
                          child: Text(
                            module.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isLinked
                      ? null
                      : (value) => setState(() => _selectedModuleId = value),
                  validator: (value) =>
                      value == null ? context.l10n.sessionsSelectModule : null,
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: isLinked ? null : _chooseDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(_formatDate(_selectedDate)),
                  ),
                ),
                if (isLinked) ...[
                  const SizedBox(height: 8),
                  Text(context.l10n.sessionsLinkedFields),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _durationController,
                  decoration: InputDecoration(
                    labelText: context.l10n.sessionsDurationLabel,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final duration = int.tryParse(value?.trim() ?? '');
                    if (duration == null || duration <= 0) {
                      return context.l10n.sessionsDurationInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: context.l10n.sessionsDescriptionLabel,
                  ),
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ],
            ),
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
            isEditing ? context.l10n.commonSave : context.l10n.commonAdd,
          ),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
