import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'studio_surface.dart';

import '../theme/app_theme.dart';

String studyCopy(BuildContext context, String fr, String en, String ar) =>
    switch (Localizations.localeOf(context).languageCode) {
      'ar' => ar,
      'en' => en,
      _ => fr,
    };

/// Brand and form framing shared by sign-in and registration.
class StudyAuthFrame extends StatelessWidget {
  const StudyAuthFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final Widget form;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final type = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final wide = viewport.maxWidth >= 940 && scale < 1.35;
            final tight = viewport.maxWidth < 380 || viewport.maxHeight < 560;
            final inset = tight ? 16.0 : 22.0;
            final panel = DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: colors.border),
                boxShadow: AppTheme.shadowFor(context),
              ),
              child: Padding(
                padding: EdgeInsets.all(tight ? 18 : 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showBack) ...[
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton.outlined(
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: Navigator.of(context).canPop()
                              ? () {
                                  Navigator.of(context).maybePop();
                                }
                              : null,
                          icon: const BackButtonIcon(),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Semantics(
                      header: true,
                      child: Text(title, style: type.headlineMedium),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        style: type.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    SizedBox(height: tight ? 20 : 28),
                    form,
                  ],
                ),
              ),
            );
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(inset),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, viewport.maxHeight - 2 * inset),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wide ? 1056 : 480),
                    child: wide
                        ? Row(
                            children: [
                              const Expanded(child: _StudyBrandPanel()),
                              const SizedBox(width: 28),
                              Expanded(child: panel),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              StudioBanner(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: tight ? 20 : 32,
                                ),
                                child: const _StudioLockup(onBanner: true),
                              ),
                              const SizedBox(height: 14),
                              panel,
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StudioLockup extends StatelessWidget {
  const _StudioLockup({this.onTint = false, this.onBanner = false});
  final bool onBanner;

  final bool onTint;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: onBanner
                  ? Studio.paper.withValues(alpha: .16)
                  : onTint
                  ? colors.surface
                  : scheme.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.school_rounded,
              color: onBanner
                  ? Studio.paper
                  : onTint
                  ? scheme.primary
                  : scheme.onPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'AI Learning Dashboard',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: onBanner ? Studio.paper : colors.textPrimary,
              fontSize: onBanner ? 19 : null,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _StudyBrandPanel extends StatelessWidget {
  const _StudyBrandPanel();

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final type = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.infoSoft, colors.surface],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StudioLockup(onTint: true),
          const SizedBox(height: 48),
          Text(
            studyCopy(
              context,
              'Vos études,\navec du recul.',
              'See your studies\nin perspective.',
              'دراستك\nبصورة أوضح.',
            ),
            style: type.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            studyCopy(
              context,
              'Retrouvez vos notes, vos modules et votre temps de révision au même endroit.',
              'See your grades, modules and study time in one place.',
              'تابع درجاتك ووحداتك ووقت المراجعة في مكان واحد.',
            ),
            style: type.bodyLarge?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 36),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _BrandTag(
                icon: Icons.school_outlined,
                label: studyCopy(context, 'Modules', 'Modules', 'الوحدات'),
              ),
              _BrandTag(
                icon: Icons.stacked_line_chart_rounded,
                label: studyCopy(context, 'Progression', 'Progress', 'التقدّم'),
              ),
              _BrandTag(
                icon: Icons.auto_awesome_outlined,
                label: studyCopy(
                  context,
                  'Assistant IA',
                  'AI assistant',
                  'المساعد الذكي',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandTag extends StatelessWidget {
  const _BrandTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.blue),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class StudyAuthError extends StatelessWidget {
  const StudyAuthError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.dangerSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colors.danger),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StudyPasswordToggle extends StatelessWidget {
  const StudyPasswordToggle({
    super.key,
    required this.obscured,
    required this.onPressed,
  });

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured
          ? studyCopy(
              context,
              'Afficher le mot de passe',
              'Show password',
              'إظهار كلمة المرور',
            )
          : studyCopy(
              context,
              'Masquer le mot de passe',
              'Hide password',
              'إخفاء كلمة المرور',
            ),
      onPressed: onPressed,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }
}

class StudyAuthSubmit extends StatelessWidget {
  const StudyAuthSubmit({
    super.key,
    required this.label,
    required this.pending,
    required this.onPressed,
  });

  final String label;
  final bool pending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: pending ? null : onPressed,
      child: pending
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: label,
              ),
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}
