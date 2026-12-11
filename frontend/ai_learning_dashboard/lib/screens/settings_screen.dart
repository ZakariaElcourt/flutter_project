import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../controllers/app_preferences_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/config/api_config.dart';
import '../l10n/l10n.dart';
import '../models/api/student_profile_model.dart';
import '../models/api/user_preferences_model.dart';
import '../services/settings_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar_picker_field.dart';

String _settingsCopy(BuildContext context, String fr, String en, String ar) =>
    switch (Localizations.localeOf(context).languageCode) {
      'ar' => ar,
      'en' => en,
      _ => fr,
    };

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.controller,
    this.repository,
    this.onLogout,
    this.onPreferencesSaved,
    this.displayPreferences,
  });

  final SettingsController? controller;
  final AppPreferencesController? displayPreferences;
  final SettingsRepository? repository;
  final VoidCallback? onLogout;
  final void Function(UserPreferencesModel)? onPreferencesSaved;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        SettingsController(
          repository: widget.repository ?? defaultSettingsRepository,
          onPreferencesSaved: widget.onPreferencesSaved,
        );
    if (_ownsController) _controller.load();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _openProfileForm() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _ProfileFormDialog(
        profile: _controller.profile,
        onSave: _controller.saveProfile,
        errorMessage: () => _controller.profileMutationError,
      ),
    );
    if (saved == true && mounted) {
      _showMessage(context.l10n.settingsProfileSaved);
    }
  }

  Future<void> _openPreferencesForm() async {
    final profileId = _controller.profile?.id;
    if (profileId == null) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _PreferencesFormDialog(
        preferences: _controller.preferences,
        onSave: _controller.savePreferences,
        errorMessage: () => _controller.preferencesMutationError,
      ),
    );
    if (saved == true && mounted) {
      _showMessage(context.l10n.settingsPreferencesSaved);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final l10n = context.l10n;
        return Scaffold(
          backgroundColor: context.semanticColors.background,
          appBar: AppBar(
            title: Text(
              l10n.settingsTitle,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              if (widget.onLogout != null)
                IconButton(
                  tooltip: l10n.commonLogout,
                  onPressed: widget.onLogout,
                  icon: const Icon(Icons.logout_rounded),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: context.semanticColors.blue,
            onRefresh: _controller.load,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                  children: [
                    const _SettingsIntroCard(),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final profile = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SectionTitle(title: l10n.settingsProfileSection),
                            const SizedBox(height: 10),
                            _buildProfileSection(),
                          ],
                        );
                        final preferences = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SectionTitle(
                              title: l10n.settingsPreferencesSection,
                            ),
                            const SizedBox(height: 10),
                            _buildPreferencesSection(),
                            if (widget.displayPreferences
                                case final display?) ...[
                              const SizedBox(height: 16),
                              _AppearanceCard(controller: display),
                            ],
                          ],
                        );
                        final isRoomy =
                            constraints.maxWidth >= 900 &&
                            MediaQuery.textScalerOf(context).scale(16) < 21;
                        if (!isRoomy) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              profile,
                              const SizedBox(height: 24),
                              preferences,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: profile),
                            const SizedBox(width: 20),
                            Expanded(child: preferences),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileSection() {
    final l10n = context.l10n;
    if (_controller.isLoadingProfile) {
      return _LoadingCard(label: l10n.settingsLoadingProfile);
    }
    if (_controller.profileLoadError != null) {
      return _ErrorCard(
        message: _controller.profileLoadError!,
        onRetry: _controller.load,
      );
    }

    final profile = _controller.profile;
    if (profile == null) {
      return _EmptySectionCard(
        icon: Icons.person_add_alt_1_rounded,
        title: l10n.settingsNoProfileTitle,
        description: l10n.settingsNoProfileDesc,
        actionLabel: l10n.settingsCreateProfile,
        onAction: _openProfileForm,
      );
    }

    return _ProfileCard(
      profile: profile,
      isSaving: _controller.isSavingProfile,
      onEdit: _openProfileForm,
    );
  }

  Widget _buildPreferencesSection() {
    final l10n = context.l10n;
    if (_controller.isLoadingProfile) {
      return _LoadingCard(label: l10n.settingsLoadingPreferences);
    }
    if (_controller.profileLoadError != null) {
      return _InfoCard(message: l10n.settingsNoPreferencesWithoutProfile);
    }
    if (_controller.profile == null) {
      return _InfoCard(message: l10n.settingsNoPreferencesWithoutProfile);
    }
    if (_controller.isLoadingPreferences ||
        !_controller.preferencesLoaded &&
            _controller.preferencesLoadError == null) {
      return _LoadingCard(label: l10n.settingsLoadingPreferences);
    }
    if (_controller.preferencesLoadError != null) {
      return _ErrorCard(
        message: _controller.preferencesLoadError!,
        onRetry: _controller.retryPreferences,
      );
    }

    final preferences = _controller.preferences;
    if (preferences == null) {
      return _EmptySectionCard(
        icon: Icons.tune_rounded,
        title: l10n.settingsNoPreferencesTitle,
        description: l10n.settingsNoPreferencesDesc,
        actionLabel: l10n.settingsConfigurePreferences,
        onAction: _openPreferencesForm,
      );
    }

    return _PreferencesCard(
      preferences: preferences,
      isSaving: _controller.isSavingPreferences,
      onEdit: _openPreferencesForm,
    );
  }
}

class _SettingsIntroCard extends StatelessWidget {
  const _SettingsIntroCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final type = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.infoSoft, colors.surface],
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
        ),
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.manage_accounts_outlined, color: colors.blue),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _settingsCopy(
                      context,
                      'Votre espace',
                      'Your workspace',
                      'مساحتك',
                    ),
                    style: type.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.l10n.settingsProfileIntro,
                    style: type.bodyMedium?.copyWith(
                      color: colors.textSecondary,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.semanticColors.dangerSoft,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.commonLoadError,
              style: TextStyle(
                color: context.semanticColors.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(context.localizedError(message)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.l10n.commonRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(color: context.semanticColors.textSecondary),
        ),
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 36, color: context.semanticColors.blue),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.semanticColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.semanticColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.isSaving,
    required this.onEdit,
  });

  final StudentProfileModel profile;
  final bool isSaving;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final details = <(String, String?)>[
      (context.l10n.settingsProfileEmail, profile.email),
      (context.l10n.settingsStudentCode, profile.studentCode),
      (context.l10n.settingsProgram, profile.filiere),
      (context.l10n.settingsAcademicYear, profile.academicYear),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ProfileAvatar(avatarUrl: profile.avatarUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    profile.fullName,
                    style: TextStyle(
                      color: context.semanticColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.settingsEditProfile,
                  onPressed: isSaving ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const Divider(height: 24),
            for (final (label, value) in details)
              if (value != null && value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DetailLine(label: label, value: value),
                ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.avatarUrl});

  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_outline_rounded,
      color: context.semanticColors.blue,
    );
    final hasAvatar = avatarUrl != null && avatarUrl!.trim().isNotEmpty;

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasAvatar
          ? Image.network(
              ApiConfig.resolveMediaUrl(avatarUrl!),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(child: fallback),
            )
          : Center(child: fallback),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.controller});

  final AppPreferencesController controller;

  String _label(BuildContext context, String fr, String en, String ar) =>
      switch (Localizations.localeOf(context).languageCode) {
        'ar' => ar,
        'en' => en,
        _ => fr,
      };

  Future<void> _save(BuildContext context, Future<bool> operation) async {
    if (await operation || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _label(
            context,
            'Réglage appliqué, mais non mémorisé sur cet appareil.',
            'Setting applied, but not saved on this device.',
            'تم تطبيق الإعداد، لكن لم يتم حفظه على هذا الجهاز.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = _label;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label(
                  context,
                  'Apparence et accessibilité',
                  'Appearance and accessibility',
                  'المظهر وإمكانية الوصول',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AccentChoice>(
                initialValue: controller.accent,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: label(
                    context,
                    "Couleur d’accent",
                    'Accent colour',
                    'اللون المميز',
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: AccentChoice.blue,
                    child: Text(label(context, 'Bleu', 'Blue', 'أزرق')),
                  ),
                  DropdownMenuItem(
                    value: AccentChoice.violet,
                    child: Text(label(context, 'Violet', 'Purple', 'بنفسجي')),
                  ),
                  DropdownMenuItem(
                    value: AccentChoice.teal,
                    child: Text(label(context, 'Turquoise', 'Teal', 'فيروزي')),
                  ),
                ],
                onChanged: (accent) {
                  if (accent != null) {
                    _save(context, controller.setAccent(accent));
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AppFontSize>(
                initialValue: controller.fontSize,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: label(
                    context,
                    'Taille du texte',
                    'Text size',
                    'حجم النص',
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: AppFontSize.system,
                    child: Text(label(context, 'Système', 'System', 'النظام')),
                  ),
                  DropdownMenuItem(
                    value: AppFontSize.large,
                    child: Text(label(context, 'Grande', 'Large', 'كبير')),
                  ),
                  DropdownMenuItem(
                    value: AppFontSize.extraLarge,
                    child: Text(
                      label(context, 'Très grande', 'Extra large', 'كبير جداً'),
                    ),
                  ),
                ],
                onChanged: (size) {
                  if (size != null) {
                    _save(context, controller.setFontSize(size));
                  }
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  label(
                    context,
                    'Contraste renforcé',
                    'High contrast',
                    'تباين عالٍ',
                  ),
                ),
                value: controller.highContrast,
                onChanged: (value) =>
                    _save(context, controller.setHighContrast(value)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.preferences,
    required this.isSaving,
    required this.onEdit,
  });

  final UserPreferencesModel preferences;
  final bool isSaving;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            _DetailLine(
              label: context.l10n.settingsThemeLabel,
              value: _themeLabel(context, preferences.theme),
            ),
            const SizedBox(height: 12),
            _DetailLine(
              label: context.l10n.settingsNotificationsLabel,
              value: preferences.notificationsEnabled
                  ? context.l10n.settingsNotificationsEnabled
                  : context.l10n.settingsNotificationsDisabled,
            ),
            const SizedBox(height: 12),
            _DetailLine(
              label: context.l10n.settingsLanguageLabel,
              value: _languageLabel(context, preferences.language),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : onEdit,
                icon: const Icon(Icons.tune_rounded),
                label: Text(context.l10n.commonEdit),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final type = Theme.of(context).textTheme;
    final caption = Text(
      label,
      style: type.bodyMedium?.copyWith(color: colors.textMuted),
    );
    final content = Text(
      value,
      style: type.bodyMedium?.copyWith(
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 255 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [caption, const SizedBox(height: 2), content],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: (constraints.maxWidth * .40).clamp(105, 150).toDouble(),
              child: caption,
            ),
            const SizedBox(width: 8),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}

class _ProfileFormDialog extends StatefulWidget {
  const _ProfileFormDialog({
    required this.profile,
    required this.onSave,
    required this.errorMessage,
  });

  final StudentProfileModel? profile;
  final Future<bool> Function(
    StudentProfileInput input, {
    Uint8List? avatarBytes,
    String? avatarFileName,
  })
  onSave;
  final String? Function() errorMessage;

  @override
  State<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<_ProfileFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _studentCodeController;
  late final TextEditingController _filiereController;
  late final TextEditingController _academicYearController;
  Uint8List? _avatarBytes;
  String? _avatarFileName;
  bool _removeAvatar = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _fullNameController = TextEditingController(text: profile?.fullName ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _studentCodeController = TextEditingController(
      text: profile?.studentCode ?? '',
    );
    _filiereController = TextEditingController(text: profile?.filiere ?? '');
    _academicYearController = TextEditingController(
      text: profile?.academicYear ?? '',
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _studentCodeController.dispose();
    _filiereController.dispose();
    _academicYearController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final saved = await widget.onSave(
      StudentProfileInput(
        fullName: _fullNameController.text,
        email: _emailController.text,
        studentCode: _studentCodeController.text,
        filiere: _filiereController.text,
        academicYear: _academicYearController.text,
        avatarUrl: _removeAvatar ? '' : widget.profile?.avatarUrl,
      ),
      avatarBytes: _avatarBytes,
      avatarFileName: _avatarFileName,
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage =
            widget.errorMessage() ?? context.l10n.settingsSaveProfileError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.profile != null;
    return AlertDialog(
      title: Text(
        editing
            ? context.l10n.settingsEditProfile
            : context.l10n.settingsCreateProfile,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _profileField(
                  context,
                  controller: _fullNameController,
                  label: context.l10n.authFullNameLabel,
                  requiredField: true,
                ),
                _profileField(
                  context,
                  controller: _emailController,
                  label: context.l10n.settingsEmailInput,
                  requiredField: true,
                  email: true,
                ),
                _profileField(
                  context,
                  controller: _studentCodeController,
                  label: context.l10n.settingsStudentCodeInput,
                ),
                _profileField(
                  context,
                  controller: _filiereController,
                  label: context.l10n.settingsProgramInput,
                ),
                _profileField(
                  context,
                  controller: _academicYearController,
                  label: context.l10n.settingsAcademicYearInput,
                ),
                AvatarPickerField(
                  imageUrl:
                      !_removeAvatar &&
                          widget.profile?.avatarUrl != null &&
                          widget.profile!.avatarUrl!.trim().isNotEmpty
                      ? ApiConfig.resolveMediaUrl(widget.profile!.avatarUrl!)
                      : null,
                  previewBytes: _avatarBytes,
                  isSaving: _isSubmitting,
                  chooseLabel: context.l10n.settingsChooseAvatar,
                  removeLabel: context.l10n.commonDelete,
                  hint: context.l10n.settingsAvatarHint,
                  tooLargeMessage: context.l10n.settingsAvatarTooLarge,
                  invalidFormatMessage: context.l10n.settingsAvatarInvalid,
                  pickErrorMessage: context.l10n.settingsAvatarPickError,
                  onSelected: (selection) => setState(() {
                    _avatarBytes = selection.bytes;
                    _avatarFileName = selection.filename;
                    _removeAvatar = false;
                  }),
                  onRemove: () => setState(() {
                    _avatarBytes = null;
                    _avatarFileName = null;
                    _removeAvatar = true;
                  }),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    context.localizedError(_errorMessage),
                    style: TextStyle(color: context.semanticColors.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(
            _isSubmitting ? context.l10n.commonSaving : context.l10n.commonSave,
          ),
        ),
      ],
    );
  }
}

Widget _profileField(
  BuildContext context, {
  required TextEditingController controller,
  required String label,
  bool requiredField = false,
  bool email = false,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      textCapitalization: email
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (requiredField && text.isEmpty) {
          return context.l10n.settingsRequiredField;
        }
        if (text.length > 255) return context.l10n.settingsFieldTooLong;
        if (email &&
            text.isNotEmpty &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
          return context.l10n.settingsEmailInvalid;
        }
        return null;
      },
    ),
  );
}

class _PreferencesFormDialog extends StatefulWidget {
  const _PreferencesFormDialog({
    required this.preferences,
    required this.onSave,
    required this.errorMessage,
  });

  final UserPreferencesModel? preferences;
  final Future<bool> Function(UserPreferencesInput) onSave;
  final String? Function() errorMessage;

  @override
  State<_PreferencesFormDialog> createState() => _PreferencesFormDialogState();
}

class _PreferencesFormDialogState extends State<_PreferencesFormDialog> {
  late String _theme;
  late String _language;
  late bool _notificationsEnabled;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _theme = widget.preferences?.theme ?? 'system';
    _language = widget.preferences?.language ?? 'fr';
    _notificationsEnabled = widget.preferences?.notificationsEnabled ?? true;
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final saved = await widget.onSave(
      UserPreferencesInput(
        theme: _theme,
        notificationsEnabled: _notificationsEnabled,
        language: _language,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage =
            widget.errorMessage() ?? context.l10n.settingsSavePreferencesError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.preferences == null;
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
        creating
            ? l10n.settingsConfigurePreferences
            : l10n.settingsEditPreferences,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _theme,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.settingsThemeLabel),
              items: [
                DropdownMenuItem(
                  value: 'system',
                  child: Text(l10n.settingsThemeSystem),
                ),
                DropdownMenuItem(
                  value: 'light',
                  child: Text(l10n.settingsThemeLight),
                ),
                DropdownMenuItem(
                  value: 'dark',
                  child: Text(l10n.settingsThemeDark),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) setState(() => _theme = value);
                    },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.settingsNotificationsLabel),
              value: _notificationsEnabled,
              onChanged: _isSubmitting
                  ? null
                  : (value) => setState(() => _notificationsEnabled = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _language,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.settingsLanguageLabel,
              ),
              items: const [
                DropdownMenuItem(value: 'fr', child: Text('Français')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'ar', child: Text('العربية')),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) setState(() => _language = value);
                    },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                context.localizedError(_errorMessage),
                style: TextStyle(color: context.semanticColors.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

String _themeLabel(BuildContext context, String theme) {
  final l10n = context.l10n;
  return switch (theme) {
    'system' => l10n.settingsThemeSystem,
    'light' => l10n.settingsThemeLight,
    'dark' => l10n.settingsThemeDark,
    _ => theme,
  };
}

String _languageLabel(BuildContext context, String language) {
  final l10n = context.l10n;
  return switch (language) {
    'fr' => l10n.settingsLanguageFr,
    'en' => l10n.settingsLanguageEn,
    'ar' => l10n.settingsLanguageAr,
    _ => language,
  };
}
