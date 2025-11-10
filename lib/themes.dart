import 'package:flutter/material.dart';

final lightTheme = ThemeData.light(useMaterial3: true).copyWith(
  scaffoldBackgroundColor: Colors.white,
  cardColor: Colors.white,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: Color(0xFF333333),
    elevation: 0,
  ),
  colorScheme: ColorScheme.light(
    primary: Colors.blue.shade600,
    secondary: Colors.blueAccent.shade400,
    surface: Colors.white,
    background: Colors.white,
    error: Colors.red.shade600,
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Color(0xFF333333)),
    bodyMedium: TextStyle(color: Color(0xFF666666)),
    titleLarge: TextStyle(color: Color(0xFF333333)),
    titleMedium: TextStyle(color: Color(0xFF333333)),
    titleSmall: TextStyle(color: Color(0xFF666666)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    fillColor: const Color(0xFFF5F5F5),
    filled: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.blue.shade600),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.blue.shade600,
      foregroundColor: Colors.white,
    ),
  ),
);

final darkTheme = ThemeData.dark(useMaterial3: true).copyWith(
  scaffoldBackgroundColor: const Color(0xFF121212),
  cardColor: const Color(0xFF1E1E1E),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF1E1E1E),
    foregroundColor: Colors.white,
    elevation: 0,
  ),
  colorScheme: ColorScheme.dark(
    primary: Colors.blue.shade300,
    secondary: Colors.blueAccent.shade200,
    surface: const Color(0xFF1E1E1E),
    background: const Color(0xFF121212),
    error: Colors.red.shade300,
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Colors.white),
    bodyMedium: TextStyle(color: Colors.white70),
    titleLarge: TextStyle(color: Colors.white),
    titleMedium: TextStyle(color: Colors.white),
    titleSmall: TextStyle(color: Colors.white70),
  ),
  inputDecorationTheme: InputDecorationTheme(
    fillColor: const Color(0xFF2C2C2C),
    filled: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.blue.shade300),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.blue.shade700,
      foregroundColor: Colors.white,
    ),
  ),
);
