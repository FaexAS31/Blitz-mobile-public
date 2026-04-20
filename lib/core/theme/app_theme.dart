import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: AppColors.bgPage,
  colorScheme: const ColorScheme.light(
    primary: AppColors.accentCoral,
    surface: AppColors.bgPage,
    onSurface: AppColors.textPrimary,
  ),
  textTheme: GoogleFonts.dmSansTextTheme().copyWith(
    headlineLarge: GoogleFonts.bricolageGrotesque(
      fontSize: 40,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    headlineMedium: GoogleFonts.bricolageGrotesque(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    bodyLarge: GoogleFonts.dmSans(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
    ),
    bodyMedium: GoogleFonts.dmSans(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
    ),
    bodySmall: GoogleFonts.dmSans(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
    ),
    labelLarge: GoogleFonts.dmSans(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.textWhite,
    ),
    labelMedium: GoogleFonts.dmSans(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
    ),
  ),
);

final ThemeData darkAppTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.darkBgPage,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.accentCoral,
    surface: AppColors.darkBgPage,
    onSurface: AppColors.darkTextPrimary,
  ),
  textTheme: GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme).copyWith(
    headlineLarge: GoogleFonts.bricolageGrotesque(
      fontSize: 40,
      fontWeight: FontWeight.w700,
      color: AppColors.darkTextPrimary,
    ),
    headlineMedium: GoogleFonts.bricolageGrotesque(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: AppColors.darkTextPrimary,
    ),
    bodyLarge: GoogleFonts.dmSans(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: AppColors.darkTextPrimary,
    ),
    bodyMedium: GoogleFonts.dmSans(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.darkTextPrimary,
    ),
    bodySmall: GoogleFonts.dmSans(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: AppColors.darkTextPrimary,
    ),
    labelLarge: GoogleFonts.dmSans(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.textWhite,
    ),
    labelMedium: GoogleFonts.dmSans(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: AppColors.darkTextPrimary,
    ),
  ),
);
