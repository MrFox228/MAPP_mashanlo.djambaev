// lib/ui/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const primary     = Color(0xFF1565C0);
  static const primaryDark = Color(0xFF0D47A1);
  static const accent      = Color(0xFFFF6F00);
  static const success     = Color(0xFF2E7D32);
  static const warning     = Color(0xFFF57F17);
  static const danger      = Color(0xFFC62828);
  static const bg          = Color(0xFFF5F7FA);
  static const card        = Color(0xFFFFFFFF);
  static const border      = Color(0xFFE0E7EF);
  static const secondary   = Color(0xFFE3F2FD);
}

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary, secondary: AppColors.accent,
      surface: AppColors.card, error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: GoogleFonts.notoSansTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary, foregroundColor: Colors.white,
      elevation: 0, centerTitle: false,
      titleTextStyle: GoogleFonts.notoSans(
          fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card, elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border)),
      margin: const EdgeInsets.only(bottom: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary, foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: GoogleFonts.notoSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent, foregroundColor: Colors.white),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: AppColors.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger)),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: AppColors.primary, unselectedItemColor: Colors.black45,
      backgroundColor: Colors.white, elevation: 8,
      type: BottomNavigationBarType.fixed,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: Colors.white, unselectedLabelColor: Colors.white60,
      indicatorColor: Colors.white,
      labelStyle: GoogleFonts.notoSans(fontSize: 13, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.notoSans(fontSize: 13),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 0),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.secondary,
      labelStyle: GoogleFonts.notoSans(fontSize: 12, fontWeight: FontWeight.w600),
      side: BorderSide.none,
    ),
  );
}

// Утилиты цветов для посещаемости
Color attColor(String status) {
  switch (status) {
    case 'present': return AppColors.success;
    case 'absent':  return AppColors.danger;
    case 'late':    return AppColors.warning;
    case 'excused': return AppColors.primary;
    default:        return Colors.grey;
  }
}

Color attBg(String status) {
  switch (status) {
    case 'present': return const Color(0xFFE8F5E9);
    case 'absent':  return const Color(0xFFFFEBEE);
    case 'late':    return const Color(0xFFFFF3E0);
    case 'excused': return const Color(0xFFE3F2FD);
    default:        return Colors.grey.shade100;
  }
}

String attLabel(String status) {
  switch (status) {
    case 'present': return 'Присутствовал';
    case 'absent':  return 'Отсутствовал';
    case 'late':    return 'Опоздал';
    case 'excused': return 'Уважит.';
    default:        return status;
  }
}

// Утилиты цветов для оценок
Color gradeColor(int g) {
  if (g >= 5) return AppColors.success;
  if (g == 4) return AppColors.primary;
  if (g == 3) return AppColors.warning;
  return AppColors.danger;
}
