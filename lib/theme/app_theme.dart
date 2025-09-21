// lib/theme/app_theme.dart

import 'package:flutter/material.dart';

class AppTheme {
  // Color constants - Darker and more vibrant purple shades
  static const primaryPurple = Color(0xFF7412E3);    // Darker main purple
  static const accentPurple = Color(0xFF8E42E8);     // Darker accent purple
  static const deepPurple = Color(0xFF1A1632);       // Deep background for dark mode
  static const lightGrey = Color(0xFFF8F8F8);        // Light grey for backgrounds
  static const textLight = Color(0xFF2D2D2D);        // Dark grey for text in light mode
  static const textDark = Color(0xFFF5F5F5);         // Off-white for text in dark mode
  static const chartTextDark = Color(0xFFFFFFFF);    // Pure white for chart text in dark mode
  static const chartBackgroundDark = Color(0xFF2A2343); // Slightly lighter than deep purple for chart bg

  static ThemeData lightTheme() {
    return ThemeData(
      primaryColor: primaryPurple,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryPurple),
        titleTextStyle: TextStyle(
          color: primaryPurple,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: primaryPurple,
          fontSize: 32,
          fontWeight: FontWeight.bold
        ),
        headlineMedium: TextStyle(
          color: textLight,
          fontSize: 24,
          fontWeight: FontWeight.bold
        ),
        titleLarge: TextStyle(
          color: textLight,
          fontSize: 20,
          fontWeight: FontWeight.bold
        ),
        titleMedium: TextStyle(
          color: textLight,
          fontSize: 16,
          fontWeight: FontWeight.w600
        ),
        bodyLarge: TextStyle(
          color: textLight,
          fontSize: 16
        ),
        bodyMedium: TextStyle(
          color: textLight,
          fontSize: 14
        ),
      ),
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightGrey,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryPurple, width: 2),
        ),
        labelStyle: const TextStyle(
          color: primaryPurple,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 16
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        selectedItemColor: primaryPurple,
        unselectedItemColor: Colors.grey,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: primaryPurple.withOpacity(0.1),
        labelStyle: const TextStyle(color: primaryPurple),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: textLight,
        iconColor: primaryPurple,
      ),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      primaryColor: primaryPurple,
      scaffoldBackgroundColor: deepPurple,
      appBarTheme: const AppBarTheme(
        backgroundColor: deepPurple,
        elevation: 1,
        centerTitle: true,
        iconTheme: IconThemeData(color: textDark),
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: textDark,
          fontSize: 32,
          fontWeight: FontWeight.bold
        ),
        headlineMedium: TextStyle(
          color: textDark,
          fontSize: 24,
          fontWeight: FontWeight.bold
        ),
        titleLarge: TextStyle(
          color: textDark,
          fontSize: 20,
          fontWeight: FontWeight.bold
        ),
        titleMedium: TextStyle(
          color: textDark,
          fontSize: 16,
          fontWeight: FontWeight.w600
        ),
        bodyLarge: TextStyle(
          color: chartTextDark,  // Using pure white for better visibility
          fontSize: 16
        ),
        bodyMedium: TextStyle(
          color: chartTextDark,  // Using pure white for better visibility
          fontSize: 14
        ),
      ),
      cardTheme: CardTheme(
        color: chartBackgroundDark,  // Slightly lighter background for better contrast
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: chartBackgroundDark,  // Matching card background
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryPurple, width: 2),
        ),
        labelStyle: const TextStyle(
          color: textDark,
        ),
        hintStyle: TextStyle(
          color: textDark.withOpacity(0.7),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: chartTextDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 16
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: deepPurple,
        selectedItemColor: primaryPurple,
        unselectedItemColor: textDark,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withOpacity(0.1),
        labelStyle: const TextStyle(color: chartTextDark),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: textDark,
        iconColor: textDark,
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 16,
        ),
        subtitleTextStyle: TextStyle(
          color: textDark,
          fontSize: 14,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(0.2),
      ),
    );
  }
}