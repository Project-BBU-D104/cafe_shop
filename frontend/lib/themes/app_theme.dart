import 'package:flutter/material.dart';

class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF6F4E37),
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xFFE6B995) : const Color(0xFF35180C),
          onPrimary: dark ? const Color(0xFF3E2617) : Colors.white,
          primaryContainer: dark
              ? const Color(0xFF513829)
              : const Color(0xFFFFF0EB),
          onPrimaryContainer: dark
              ? const Color(0xFFFFDBC1)
              : const Color(0xFF35180C),
          surface: dark ? const Color(0xFF211C19) : Colors.white,
          onSurface: dark ? const Color(0xFFF2E6DE) : const Color(0xFF24130C),
          onSurfaceVariant: dark
              ? const Color(0xFFD0BEB2)
              : const Color(0xFF6F625B),
          surfaceContainerHighest: dark
              ? const Color(0xFF39302B)
              : const Color(0xFFFFF0EB),
          outlineVariant: dark
              ? const Color(0xFF55473E)
              : const Color(0xFFEADDD6),
        );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide.none,
    );
    return ThemeData(
      brightness: brightness,
      colorScheme: colors,
      primaryColor: colors.primary,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF171310)
          : const Color(0xFFFFF9F7),
      cardColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        hintStyle: TextStyle(color: colors.onSurfaceVariant),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: colors.primary),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        selectedIconTheme: IconThemeData(color: colors.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
      ),
      popupMenuTheme: PopupMenuThemeData(color: colors.surface),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
      listTileTheme: ListTileThemeData(
        iconColor: colors.primary,
        textColor: colors.onSurface,
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant),
    );
  }
}
