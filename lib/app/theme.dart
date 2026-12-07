import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Builds the ResepKu Material 3 light theme using the Warm Soft Tone palette.
ThemeData buildResepKuTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primaryTerracotta,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFF6DFD5),
    onPrimaryContainer: AppColors.textPrimary,
    secondary: AppColors.accentSage,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE1EBE2),
    onSecondaryContainer: AppColors.textPrimary,
    tertiary: AppColors.accentSage,
    onTertiary: Colors.white,
    error: Color(0xFFB84A39),
    onError: Colors.white,
    surface: AppColors.background,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.cardSurface,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  return _buildTheme(
    colorScheme: colorScheme,
    scaffoldBackground: AppColors.background,
    cardSurface: AppColors.cardSurface,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    primary: AppColors.primaryTerracotta,
    onPrimary: Colors.white,
    selectedChipBackground: const Color(0xFFF6DFD5),
    typography: Typography.material2021().black,
  );
}

/// Builds the ResepKu Material 3 dark theme with clear text contrast.
ThemeData buildResepKuDarkTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimaryTerracotta,
    onPrimary: Color(0xFF23130D),
    primaryContainer: Color(0xFF4B2B20),
    onPrimaryContainer: AppColors.darkTextPrimary,
    secondary: AppColors.darkAccentSage,
    onSecondary: Color(0xFF142016),
    secondaryContainer: Color(0xFF263629),
    onSecondaryContainer: AppColors.darkTextPrimary,
    tertiary: AppColors.darkAccentSage,
    onTertiary: Color(0xFF142016),
    error: Color(0xFFE57368),
    onError: Color(0xFF2A0C09),
    surface: AppColors.darkBackground,
    onSurface: AppColors.darkTextPrimary,
    surfaceContainerHighest: AppColors.darkCardSurface,
    onSurfaceVariant: AppColors.darkTextSecondary,
    outline: AppColors.darkBorder,
    outlineVariant: AppColors.darkBorder,
  );

  return _buildTheme(
    colorScheme: colorScheme,
    scaffoldBackground: AppColors.darkBackground,
    cardSurface: AppColors.darkCardSurface,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    primary: AppColors.darkPrimaryTerracotta,
    onPrimary: const Color(0xFF23130D),
    selectedChipBackground: const Color(0xFF4B2B20),
    typography: Typography.material2021().white,
  );
}

ThemeData _buildTheme({
  required ColorScheme colorScheme,
  required Color scaffoldBackground,
  required Color cardSurface,
  required Color border,
  required Color textPrimary,
  required Color textSecondary,
  required Color primary,
  required Color onPrimary,
  required Color selectedChipBackground,
  required TextTheme typography,
}) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: scaffoldBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBackground,
      foregroundColor: textPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
    ),
    textTheme: typography.apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    ),
    cardTheme: CardThemeData(
      color: cardSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scaffoldBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    chipTheme: ChipThemeData(
      backgroundColor: cardSurface,
      selectedColor: selectedChipBackground,
      side: BorderSide(color: border),
      labelStyle: TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: textPrimary,
        side: BorderSide(color: border),
        backgroundColor: cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardSurface,
      hintStyle: TextStyle(color: textSecondary),
      labelStyle: TextStyle(color: textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: cardSurface,
      selectedItemColor: primary,
      unselectedItemColor: textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardSurface,
      indicatorColor: selectedChipBackground,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(
          color: textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: onPrimary,
      elevation: 1,
    ),
  );
}
