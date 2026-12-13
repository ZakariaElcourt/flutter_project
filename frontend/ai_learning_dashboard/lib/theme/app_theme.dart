import 'package:flutter/material.dart';

import '../services/display_preferences_storage.dart';

/// Palette statique claire (conservée pour compatibilité pendant la migration).
abstract final class AppColors {
  static const Color navy = Color(0xFF17203B);
  static const Color blue = Color(0xFF4547CF);
  static const Color violet = Color(0xFF7C3AED);
  static const Color background = Color(0xFFF5F7FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF596981);

  static const Color success = Color(0xFF087755);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFA05308);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFC02C40);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color infoSoft = Color(0xFFEDEEFF);
  static const Color violetSoft = Color(0xFFF5F3FF);
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.navy,
    required this.blue,
    required this.violet,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.infoSoft,
    required this.violetSoft,
    required this.shadowColor,
  });

  final Color navy;
  final Color blue;
  final Color violet;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color infoSoft;
  final Color violetSoft;
  final Color shadowColor;

  static const AppSemanticColors light = AppSemanticColors(
    navy: AppColors.navy,
    blue: AppColors.blue,
    violet: AppColors.violet,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceElevated: Color(0xFFF1F5F9),
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    success: AppColors.success,
    successSoft: AppColors.successSoft,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoft,
    danger: AppColors.danger,
    dangerSoft: AppColors.dangerSoft,
    infoSoft: AppColors.infoSoft,
    violetSoft: AppColors.violetSoft,
    shadowColor: Color(0x09172554),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    navy: Color(0xFFE2E8F0),
    blue: Color(0xFFA5B4FC),
    violet: Color(0xFFA78BFA),
    background: Color(0xFF0E1322),
    surface: Color(0xFF171E30),
    surfaceElevated: Color(0xFF202B42),
    border: Color(0xFF34425B),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    success: Color(0xFF34D399),
    successSoft: Color(0xFF064E3B),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF451A03),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF450A0A),
    infoSoft: Color(0xFF25234B),
    violetSoft: Color(0xFF2E1065),
    shadowColor: Color(0x33000000),
  );

  @override
  AppSemanticColors copyWith({
    Color? navy,
    Color? blue,
    Color? violet,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? infoSoft,
    Color? violetSoft,
    Color? shadowColor,
  }) {
    return AppSemanticColors(
      navy: navy ?? this.navy,
      blue: blue ?? this.blue,
      violet: violet ?? this.violet,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      infoSoft: infoSoft ?? this.infoSoft,
      violetSoft: violetSoft ?? this.violetSoft,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      navy: Color.lerp(navy, other.navy, t) ?? navy,
      blue: Color.lerp(blue, other.blue, t) ?? blue,
      violet: Color.lerp(violet, other.violet, t) ?? violet,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated:
          Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      success: Color.lerp(success, other.success, t) ?? success,
      successSoft: Color.lerp(successSoft, other.successSoft, t) ?? successSoft,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t) ?? warningSoft,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t) ?? dangerSoft,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t) ?? infoSoft,
      violetSoft: Color.lerp(violetSoft, other.violetSoft, t) ?? violetSoft,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t) ?? shadowColor,
    );
  }
}

extension AppSemanticColorsContext on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}

/// Construit les [ThemeData] clair et sombre Material 3 de l'application.
abstract final class AppTheme {
  static ThemeData get lightTheme => light();

  static ThemeData get darkTheme => dark();

  static ThemeData light({
    AccentChoice accent = AccentChoice.blue,
    bool highContrast = false,
  }) => _buildTheme(
    brightness: Brightness.light,
    accent: accent,
    highContrast: highContrast,
  );

  static ThemeData dark({
    AccentChoice accent = AccentChoice.blue,
    bool highContrast = false,
  }) => _buildTheme(
    brightness: Brightness.dark,
    accent: accent,
    highContrast: highContrast,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AccentChoice accent,
    required bool highContrast,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = isDark ? AppSemanticColors.dark : AppSemanticColors.light;
    final primary = switch ((accent, isDark, highContrast)) {
      (AccentChoice.blue, true, true) => const Color(0xFFBFDBFE),
      (AccentChoice.blue, false, true) => const Color(0xFF1E3A8A),
      (AccentChoice.blue, _, false) => base.blue,
      (AccentChoice.violet, true, true) => const Color(0xFFDDD6FE),
      (AccentChoice.violet, false, true) => const Color(0xFF4C1D95),
      (AccentChoice.violet, true, false) => const Color(0xFFC4B5FD),
      (AccentChoice.violet, false, false) => const Color(0xFF6D28D9),
      (AccentChoice.teal, true, true) => const Color(0xFF99F6E4),
      (AccentChoice.teal, false, true) => const Color(0xFF134E4A),
      (AccentChoice.teal, true, false) => const Color(0xFF5EEAD4),
      (AccentChoice.teal, false, false) => const Color(0xFF0F766E),
    };
    final tint = switch ((accent, isDark)) {
      (AccentChoice.blue, _) => base.infoSoft,
      (AccentChoice.violet, true) => const Color(0xFF31205B),
      (AccentChoice.violet, false) => const Color(0xFFF3E8FF),
      (AccentChoice.teal, true) => const Color(0xFF123C3A),
      (AccentChoice.teal, false) => const Color(0xFFCCFBF1),
    };
    final semantic = base.copyWith(
      blue: primary,
      infoSoft: tint,
      textMuted: highContrast ? base.textPrimary : null,
      textSecondary: highContrast ? base.textPrimary : null,
      border: highContrast
          ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569))
          : null,
    );
    final colorScheme = ColorScheme.fromSeed(
      seedColor: semantic.blue,
      primary: semantic.blue,
      onPrimary: isDark ? const Color(0xFF0E1322) : Colors.white,
      secondary: semantic.violet,
      contrastLevel: highContrast ? 1.0 : 0.0,
      surface: semantic.surface,
      error: semantic.danger,
      brightness: brightness,
    );

    final typography = Typography.material2021();
    final systemType = isDark ? typography.white : typography.black;
    final textTheme = systemType
        .copyWith(
          headlineLarge: systemType.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.12,
          ),
          headlineMedium: systemType.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
          headlineSmall: systemType.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
          titleLarge: systemType.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          titleMedium: systemType.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -.25,
          ),
          bodyLarge: systemType.bodyLarge?.copyWith(height: 1.45),
          bodyMedium: systemType.bodyMedium?.copyWith(height: 1.45),
          labelLarge: systemType.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        )
        .apply(bodyColor: semantic.textPrimary, displayColor: semantic.navy);
    final fieldShape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Studio.fieldRadius),
      borderSide: BorderSide(color: semantic.border),
    );
    final actionStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: semantic.background,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      elevatedButtonTheme: ElevatedButtonThemeData(style: actionStyle),
      filledButtonTheme: FilledButtonThemeData(style: actionStyle),
      popupMenuTheme: PopupMenuThemeData(
        color: semantic.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: Studio.shape(semantic.border),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: semantic.border),
        backgroundColor: semantic.surface,
        selectedColor: semantic.infoSoft,
        checkmarkColor: semantic.blue,
        labelStyle: textTheme.labelLarge?.copyWith(color: semantic.navy),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: semantic.blue,
        linearTrackColor: semantic.surfaceElevated,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(8),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: semantic.surface,
        indicatorColor: semantic.infoSoft,
        selectedIconTheme: IconThemeData(color: semantic.blue),
        unselectedIconTheme: IconThemeData(color: semantic.textMuted),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: semantic.blue,
          fontWeight: FontWeight.w700,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: actionStyle.copyWith(
          side: WidgetStatePropertyAll(BorderSide(color: semantic.border)),
          backgroundColor: WidgetStatePropertyAll(semantic.surface),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: actionStyle),
      dividerTheme: DividerThemeData(color: semantic.border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark
            ? semantic.surfaceElevated
            : semantic.textPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? semantic.textPrimary : Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: [semantic],
      cardTheme: CardThemeData(
        color: semantic.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: semantic.border, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: semantic.background,
        foregroundColor: semantic.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 21,
          letterSpacing: -.45,
          fontWeight: FontWeight.w800,
        ),
        actionsIconTheme: IconThemeData(color: semantic.blue, size: 23),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
        backgroundColor: semantic.surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor: semantic.surface,
        indicatorColor: semantic.infoSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            letterSpacing: -.25,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? semantic.blue : semantic.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? semantic.blue : semantic.textMuted,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark || accent != AccentChoice.blue
            ? semantic.blue
            : semantic.navy,
        foregroundColor: isDark ? colorScheme.onPrimary : Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color.alphaBlend(
          semantic.blue.withValues(alpha: .035),
          semantic.surface,
        ),
        errorMaxLines: 4,
        floatingLabelStyle: TextStyle(
          color: semantic.blue,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: semantic.textSecondary,
        suffixIconColor: semantic.textSecondary,
        border: fieldShape,
        enabledBorder: fieldShape,
        focusedBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: semantic.blue, width: 1.7),
        ),
        errorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: semantic.danger),
        ),
        focusedErrorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: semantic.danger, width: 1.7),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
      ),
    );
  }

  /// Ombre discrète standard pour les cartes du tableau de bord.
  static List<BoxShadow> shadowFor(BuildContext context) => [
    BoxShadow(
      color: context.semanticColors.shadowColor,
      blurRadius: 16,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> get subtleShadow => [
    BoxShadow(
      color: AppColors.navy.withValues(alpha: 0.05),
      blurRadius: 16,
      offset: const Offset(0, 3),
    ),
  ];
}

abstract final class Studio {
  static const fieldRadius = 14.0;
  static const radius = 20.0;
  static const inset = 16.0;
  static const ink = Color(0xFF171E48);
  static const paper = Colors.white;

  static RoundedRectangleBorder shape(Color border) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: BorderSide(color: border),
  );

  static BoxDecoration panel(BuildContext context, {Color? accent}) {
    final c = context.semanticColors;
    return BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accent == null
            ? c.border
            : Color.alphaBlend(accent.withValues(alpha: .35), c.border),
      ),
      boxShadow: AppTheme.shadowFor(context),
    );
  }

  static Duration motion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 220);
}
