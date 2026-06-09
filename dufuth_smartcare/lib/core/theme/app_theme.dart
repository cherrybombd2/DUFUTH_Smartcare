import 'package:flutter/material.dart';

class AppTheme {
  static const Color brandBlue = Color(0xFF2C7DF7);
  static const Color brandBlueDark = Color(0xFF153B74);
  static const Color brandBlueSoft = Color(0xFFE8F3FF);
  static const Color textPrimary = Color(0xFF183153);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color surfaceSoft = Color(0xFFF7FAFF);
  static const Color surfacePage = Color(0xFFF4F8FF);
  static const Color surfaceCard = Colors.white;
  static const Color borderSoft = Color(0xFFD6E0EE);
  static const Color borderMuted = Color(0xFFDCE6F4);
  static const Color success = Color(0xFF067647);
  static const Color successSoft = Color(0xFFE8FBF4);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFEE4E2);
  static const Color infoSoft = Color(0xFFEAF3FF);

  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double radius16 = 16;
  static const double radius18 = 18;
  static const double radius20 = 20;
  static const double radius24 = 24;
  static const double radius28 = 28;
  static const double minTouchTarget = 48;

  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(20, 16, 20, 24);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets dialogPadding = EdgeInsets.fromLTRB(24, 24, 24, 20);

  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x12000000),
    blurRadius: 24,
    offset: Offset(0, 12),
  );

  static BorderRadius get cardRadius => BorderRadius.circular(radius20);
  static BorderRadius get panelRadius => BorderRadius.circular(radius28);

  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.15,
        color: textPrimary,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: textPrimary,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: textPrimary,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: textPrimary,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: textPrimary,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: textPrimary,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: textMuted,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    ).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );
  }

  static InputDecorationTheme buildFormDecorationTheme({
    Color fillColor = surfaceSoft,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      labelStyle: const TextStyle(
        color: textMuted,
        fontWeight: FontWeight.w500,
      ),
      helperStyle: const TextStyle(
        color: textMuted,
        fontSize: 12,
      ),
      floatingLabelStyle: const TextStyle(
        color: brandBlue,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: borderSoft),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: Color(0xFFE3EAF5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: brandBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: Color(0xFFD92D20), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius16),
        borderSide: const BorderSide(color: Color(0xFFD92D20), width: 1.4),
      ),
    );
  }

  static ThemeData build() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0B6E4F),
        primary: brandBlue,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );

    return base.copyWith(
      scaffoldBackgroundColor: surfacePage,
      textTheme: _textTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: buildFormDecorationTheme(),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 56),
          backgroundColor: brandBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius18),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, minTouchTarget),
          foregroundColor: brandBlueDark,
          side: const BorderSide(color: borderSoft),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, minTouchTarget),
          foregroundColor: brandBlue,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        elevation: 0,
        backgroundColor: Colors.white,
        indicatorColor: brandBlueSoft,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? brandBlueDark
                : textMuted,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius16),
        ),
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        side: const BorderSide(color: borderSoft),
        selectedColor: brandBlueSoft,
        secondarySelectedColor: brandBlueSoft,
        backgroundColor: surfaceCard,
      ),
    );
  }
}
