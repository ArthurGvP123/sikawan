import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Utility Colors ala Tailwind
  static const Color blue600 = Color(0xFF0284C7);
  static const Color green500 = Color(0xFF10B981);
  static const Color bgSoft = Color(0xFFF8FAFC);
  
  // Gradient utama SiKawan
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [blue600, green500],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(), // Font modern & bersih
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.blue600,
        primary: AppColors.blue600,
        secondary: AppColors.green500,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.blue600, width: 2),
        ),
      ),
    );
  }
}