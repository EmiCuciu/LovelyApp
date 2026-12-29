import 'package:flutter/material.dart';

/// Design tokens from APP_DESIGN.md.
abstract final class Tokens {
  static const background = Color(0xFFFFF9F5);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF8A3450);
  static const primarySoft = Color(0xFFF4D8DD);
  static const accent = Color(0xFFB47720);
  static const textPrimary = Color(0xFF2D2528);
  static const textSecondary = Color(0xFF685A60);
  static const success = Color(0xFF32705B);
  static const error = Color(0xFFA43232);
  static const line = Color(0xFFEADDE0);

  static const darkBackground = Color(0xFF211B1E);
  static const darkSurface = Color(0xFF30272B);
  static const darkPrimary = Color(0xFFE7A9BA);
  static const darkText = Color(0xFFF7EEF0);
  static const darkMuted = Color(0xFFC9B7BC);
  static const darkLine = Color(0xFF493B41);
  static const darkError = Color(0xFFFFB4AB);
  static const errorSoft = Color(0xFFF9DEDC);
  static const darkErrorSoft = Color(0xFF5C2B2B);

  static const fontBody = 'Manrope';
  static const fontDisplay = 'Lora';
}

enum AccentColor {
  rose(Tokens.primary, Tokens.primarySoft, Tokens.darkPrimary, 0xFF4A3039),
  ocean(Color(0xFF1F5A85), Color(0xFFD6E6F5), Color(0xFF9CCBF0), 0xFF22384A),
  forest(Color(0xFF2F6B45), Color(0xFFD7EBDD), Color(0xFF9DD3AE), 0xFF253D2E),
  violet(Color(0xFF5E3F8F), Color(0xFFE6DCF5), Color(0xFFC9B2EE), 0xFF372C4C);

  const AccentColor(this.light, this.lightSoft, this.dark, this._darkSoft);

  final Color light;
  final Color lightSoft;
  final Color dark;
  final int _darkSoft;

  Color get darkSoft => Color(_darkSoft);
}

class AppTheme {
  static ThemeData light([AccentColor accent = AccentColor.rose]) =>
      _build(Brightness.light, accent);
  static ThemeData dark([AccentColor accent = AccentColor.rose]) =>
      _build(Brightness.dark, accent);

  static ThemeData _build(Brightness brightness, AccentColor accent) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: dark ? accent.dark : accent.light,
      onPrimary: dark ? Tokens.darkBackground : Colors.white,
      primaryContainer: dark ? accent.darkSoft : accent.lightSoft,
      onPrimaryContainer: dark ? Tokens.darkText : Tokens.textPrimary,
      secondary: Tokens.accent,
      onSecondary: Colors.white,
      secondaryContainer: dark
          ? const Color(0xFF463923)
          : const Color(0xFFF7E8CC),
      onSecondaryContainer: dark ? Tokens.darkText : Tokens.textPrimary,
      tertiary: dark ? accent.dark : accent.light,
      onTertiary: Colors.white,
      surface: dark ? Tokens.darkSurface : Tokens.surface,
      onSurface: dark ? Tokens.darkText : Tokens.textPrimary,
      surfaceContainerHighest: dark
          ? const Color(0xFF382D32)
          : const Color(0xFFF8F1EE),
      onSurfaceVariant: dark ? Tokens.darkMuted : Tokens.textSecondary,
      outline: dark ? Tokens.darkLine : Tokens.line,
      error: dark ? Tokens.darkError : Tokens.error,
      onError: dark ? Tokens.darkBackground : Colors.white,
      errorContainer: dark ? Tokens.darkErrorSoft : Tokens.errorSoft,
      onErrorContainer: dark ? Tokens.darkText : Tokens.textPrimary,
    );

    final bodyFont = TextStyle(
      fontFamily: Tokens.fontBody,
      color: scheme.onSurface,
    );
    final displayFont = TextStyle(
      fontFamily: Tokens.fontDisplay,
      color: scheme.onSurface,
    );

    WidgetStateProperty<BorderSide?> focusSide(
      Color color, [
      BorderSide? resting,
    ]) => WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? BorderSide(color: color, width: 3)
          : resting,
    );

    return ThemeData(
      useMaterial3: true,
      focusColor: scheme.primary.withValues(alpha: 0.28),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(side: focusSide(scheme.primary)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(side: focusSide(scheme.primary)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        focusColor: scheme.onSurface.withValues(alpha: 0.32),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? Tokens.darkBackground : Tokens.background,
      textTheme: TextTheme(
        displayMedium: displayFont.copyWith(
          fontSize: 36,
          fontWeight: FontWeight.w600,
        ),
        headlineMedium: displayFont.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: displayFont.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: bodyFont.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: bodyFont.copyWith(fontSize: 16),
        bodyMedium: bodyFont.copyWith(fontSize: 14),
        bodySmall: bodyFont.copyWith(
          fontSize: 12,
          color: scheme.onSurfaceVariant,
        ),
        labelLarge: bodyFont.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: displayFont.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outline),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ).copyWith(side: focusSide(scheme.onSurface)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: scheme.onSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ).copyWith(
              side: focusSide(
                scheme.primary,
                BorderSide(color: scheme.outline),
              ),
            ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.all(
          bodyFont.copyWith(fontSize: 11),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.primaryContainer,
        labelStyle: bodyFont.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? BorderSide(color: scheme.onSurface, width: 2)
              : BorderSide(
                  color: states.contains(WidgetState.selected)
                      ? Colors.transparent
                      : scheme.outline,
                ),
        ),
      ),
    );
  }
}
