import 'package:flutter/material.dart';

/// Shared Midnight Blue visual system. Dark mode keeps the cinematic navy
/// reference while light mode uses clean icy-blue surfaces and the same
/// electric-blue identity.
class AppColors {
  const AppColors._();

  // Dark palette
  static const background = Color(0xFF071226);
  static const backgroundDeep = Color(0xFF050B18);
  static const navy = Color(0xFF0A1D57);
  static const surface = Color(0xFF0C1931);
  static const surfaceLow = Color(0xFF0E1E3A);
  static const surfaceMid = Color(0xFF10264A);
  static const surfaceHigh = Color(0xFF14315D);

  // Brand accents
  static const electricBlue = Color(0xFF2168ED);
  static const brightBlue = Color(0xFF3984FF);
  static const softBlue = Color(0xFF6192E9);
  static const paleBlue = Color(0xFFCADAFB);

  static const textPrimary = Color(0xFFF3F7FF);
  static const textSecondary = Color(0xFFA9BAD9);
  static const outline = Color(0xFF29466F);

  // Light palette
  static const lightBackground = Color(0xFFF5F8FF);
  static const lightBackgroundBlue = Color(0xFFEAF2FF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFF7FAFF);
  static const lightSurfaceMid = Color(0xFFEFF5FF);
  static const lightSurfaceHigh = Color(0xFFE2ECFF);
  static const lightText = Color(0xFF10213A);
  static const lightTextSecondary = Color(0xFF52647D);
  static const lightOutline = Color(0xFFC5D4EA);

  static const success = Color(0xFF20A779);
  static const warning = Color(0xFFE58A16);
  static const danger = Color(0xFFE44861);
}

class AppFonts {
  const AppFonts._();

  /// Android normally resolves Sinhala to Noto Sans Sinhala while Windows
  /// resolves it to Nirmala UI / Iskoola Pota. No font files are bundled.
  static const fallback = <String>[
    'Noto Sans Sinhala',
    'Nirmala UI',
    'Iskoola Pota',
    'Noto Sans',
    'Roboto',
    'Arial',
  ];
}

class AppTheme {
  const AppTheme._();

  static ThemeData midnight() {
    final seed = ColorScheme.fromSeed(
      seedColor: AppColors.electricBlue,
      brightness: Brightness.dark,
    );
    final scheme = seed.copyWith(
      primary: AppColors.electricBlue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.navy,
      onPrimaryContainer: AppColors.paleBlue,
      secondary: AppColors.softBlue,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFF112D61),
      onSecondaryContainer: AppColors.paleBlue,
      tertiary: AppColors.brightBlue,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFF12346D),
      onTertiaryContainer: AppColors.paleBlue,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.backgroundDeep,
      surfaceContainerLow: AppColors.surfaceLow,
      surfaceContainer: AppColors.surfaceMid,
      surfaceContainerHigh: AppColors.surfaceHigh,
      surfaceContainerHighest: const Color(0xFF193967),
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.outline,
      outlineVariant: const Color(0xFF203A61),
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _buildTheme(scheme, dark: true);
  }

  static ThemeData light() {
    final seed = ColorScheme.fromSeed(
      seedColor: AppColors.electricBlue,
      brightness: Brightness.light,
    );
    final scheme = seed.copyWith(
      primary: const Color(0xFF1659D8),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDCE8FF),
      onPrimaryContainer: const Color(0xFF082E75),
      secondary: const Color(0xFF3A6FC7),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE1EBFF),
      onSecondaryContainer: const Color(0xFF153B73),
      tertiary: AppColors.brightBlue,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFDCEAFF),
      onTertiaryContainer: const Color(0xFF0C3C8F),
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AppColors.lightSurfaceLow,
      surfaceContainer: AppColors.lightSurfaceMid,
      surfaceContainerHigh: AppColors.lightSurfaceHigh,
      surfaceContainerHighest: const Color(0xFFD6E4FA),
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline: AppColors.lightOutline,
      outlineVariant: const Color(0xFFD8E2F0),
      shadow: const Color(0x330A2A5A),
      scrim: Colors.black,
    );
    return _buildTheme(scheme, dark: false);
  }

  static ThemeData _buildTheme(ColorScheme scheme, {required bool dark}) {
    final background = dark ? AppColors.background : AppColors.lightBackground;
    final textPrimary = dark ? AppColors.textPrimary : AppColors.lightText;
    final textSecondary = dark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final base = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
    );

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: background,
      textTheme: _smartTextTheme(base.textTheme, textPrimary, textSecondary),
      primaryTextTheme: _smartTextTheme(base.primaryTextTheme, textPrimary, textSecondary),
      splashColor: AppColors.brightBlue.withValues(alpha: dark ? 0.10 : 0.08),
      highlightColor: AppColors.brightBlue.withValues(alpha: 0.05),
      dividerColor: scheme.outlineVariant.withValues(alpha: 0.75),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: (dark ? AppColors.background : AppColors.lightBackground)
            .withValues(alpha: 0.94),
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: dark ? AppColors.paleBlue : scheme.primary),
        actionsIconTheme: IconThemeData(color: dark ? AppColors.paleBlue : scheme.primary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
          fontFamilyFallback: AppFonts.fallback,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow.withValues(alpha: dark ? 0.95 : 1),
        labelStyle: TextStyle(
          color: textSecondary,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: AppFonts.fallback,
        ),
        hintStyle: TextStyle(
          color: textSecondary.withValues(alpha: 0.70),
          fontFamilyFallback: AppFonts.fallback,
        ),
        prefixIconColor: scheme.secondary,
        suffixIconColor: scheme.secondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.7),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        elevation: 0,
        backgroundColor: scheme.surface.withValues(alpha: dark ? 0.97 : 0.98),
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.24 : 0.14),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? scheme.primary : textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected) ? scheme.primary : textSecondary,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w700,
            fontFamilyFallback: AppFonts.fallback,
          ),
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.22 : 0.12),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? scheme.primary : textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected) ? textPrimary : textSecondary,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w700,
            fontFamilyFallback: AppFonts.fallback,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontFamilyFallback: AppFonts.fallback),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontFamilyFallback: AppFonts.fallback),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontFamilyFallback: AppFonts.fallback),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow.withValues(alpha: dark ? 0.97 : 1),
        surfaceTintColor: Colors.transparent,
        elevation: dark ? 0 : 1,
        shadowColor: scheme.shadow.withValues(alpha: 0.12),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.85)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surface,
        modalBarrierColor: Colors.black.withValues(alpha: dark ? 0.70 : 0.38),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppColors.surfaceHigh : const Color(0xFF17345F),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: AppFonts.fallback,
        ),
        actionTextColor: AppColors.paleBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary.withValues(alpha: 0.76)
              : scheme.surfaceContainerHighest,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : Colors.transparent,
        ),
        side: BorderSide(color: scheme.outline, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : textSecondary,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
        refreshBackgroundColor: scheme.surfaceContainerHigh,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(iconColor: scheme.secondary, textColor: textPrimary),
      badgeTheme: BadgeThemeData(backgroundColor: scheme.primary, textColor: Colors.white),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? AppColors.surfaceHigh : const Color(0xFF17345F),
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: const TextStyle(color: Colors.white, fontFamilyFallback: AppFonts.fallback),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.25),
        selectionHandleColor: scheme.primary,
      ),
    );
  }

  static TextTheme _smartTextTheme(TextTheme base, Color primary, Color secondary) {
    TextStyle? style(TextStyle? source, FontWeight weight, {double? letterSpacing, Color? color}) =>
        source?.copyWith(
          color: color ?? primary,
          fontWeight: weight,
          letterSpacing: letterSpacing,
          height: 1.28,
          fontFamilyFallback: AppFonts.fallback,
        );

    return base.copyWith(
      displayLarge: style(base.displayLarge, FontWeight.w900, letterSpacing: -0.8),
      displayMedium: style(base.displayMedium, FontWeight.w900, letterSpacing: -0.6),
      displaySmall: style(base.displaySmall, FontWeight.w900, letterSpacing: -0.45),
      headlineLarge: style(base.headlineLarge, FontWeight.w900, letterSpacing: -0.4),
      headlineMedium: style(base.headlineMedium, FontWeight.w900, letterSpacing: -0.3),
      headlineSmall: style(base.headlineSmall, FontWeight.w900, letterSpacing: -0.2),
      titleLarge: style(base.titleLarge, FontWeight.w900, letterSpacing: -0.15),
      titleMedium: style(base.titleMedium, FontWeight.w800),
      titleSmall: style(base.titleSmall, FontWeight.w800),
      bodyLarge: style(base.bodyLarge, FontWeight.w600),
      bodyMedium: style(base.bodyMedium, FontWeight.w600),
      bodySmall: style(base.bodySmall, FontWeight.w600, color: secondary),
      labelLarge: style(base.labelLarge, FontWeight.w900),
      labelMedium: style(base.labelMedium, FontWeight.w800),
      labelSmall: style(base.labelSmall, FontWeight.w800, color: secondary),
    );
  }
}

class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!dark) {
      return ColoredBox(
        color: AppColors.lightBackground,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF8FBFF),
                    AppColors.lightBackgroundBlue,
                    Color(0xFFF5F8FF),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            IgnorePointer(
              child: Stack(
                children: const [
                  Positioned(
                    top: -220,
                    left: -170,
                    child: _GlowOrb(size: 470, color: AppColors.brightBlue, opacity: 0.10),
                  ),
                  Positioned(
                    bottom: -260,
                    right: -190,
                    child: _GlowOrb(size: 520, color: AppColors.softBlue, opacity: 0.08),
                  ),
                ],
              ),
            ),
            child,
          ],
        ),
      );
    }

    return ColoredBox(
      color: AppColors.backgroundDeep,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.background, Color(0xFF081737), AppColors.backgroundDeep],
                stops: [0.0, 0.52, 1.0],
              ),
            ),
          ),
          const IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: -190,
                  left: -150,
                  child: _GlowOrb(size: 470, color: AppColors.electricBlue, opacity: 0.24),
                ),
                Positioned(
                  bottom: -250,
                  right: -170,
                  child: _GlowOrb(size: 520, color: AppColors.navy, opacity: 0.32),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color, required this.opacity});
  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
