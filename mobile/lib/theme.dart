import 'package:flutter/material.dart';

class MitraColors {
  static const ink = Color(0xFF25243A);
  static const muted = Color(0xFF7D7B89);
  static const subtle = Color(0xFFA09EAA);
  static const line = Color(0xFFECEAF0);
  static const bg = Color(0xFFF8F7F4);
  static const card = Color(0xFFFFFFFF);
  static const violet = Color(0xFF6B5BD2);
  static const violetDark = Color(0xFF5344B4);
  static const violetSoft = Color(0xFFF0EDFF);
  static const green = Color(0xFF2F9D78);
  static const greenSoft = Color(0xFFEAF7F2);
  static const danger = Color(0xFFB44854);
}

ThemeData buildMitraTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MitraColors.violet,
    brightness: Brightness.light,
    surface: MitraColors.card,
  ).copyWith(
    primary: MitraColors.violet,
    secondary: MitraColors.green,
    surface: MitraColors.card,
    error: MitraColors.danger,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MitraColors.bg,
    appBarTheme: AppBarTheme(
      backgroundColor: MitraColors.bg,
      foregroundColor: MitraColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: MitraColors.ink,
        letterSpacing: -0.4,
      ),
    ),
    cardTheme: CardThemeData(
      color: MitraColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: MitraColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MitraColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MitraColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MitraColors.violet, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MitraColors.violet,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MitraColors.violetDark,
        side: BorderSide(color: Color(0xFFDCD6F7)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: MitraColors.violetSoft,
      elevation: 0,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? MitraColors.violetDark : MitraColors.muted,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MitraColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
