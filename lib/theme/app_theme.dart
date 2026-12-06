import 'package:flutter/material.dart';
class AppTheme {
  AppTheme._();

  //colors from colorhunt.co
  static const Color primary = Color(0xFF618764); 
  static const Color primaryDark = Color(0xFF4E6C50); 
  static const Color ink = Color(0xFF111111); 
  static const Color background = Color(0xFFF2F4F6); 
  static const Color borderGrey = Color(0xFFE5E7EB); 
  static const Color textGrey = Color(0xFF585D5F); 
  static const Color hintGrey = Color(0xFFA3A7A8); 
  static const Color badgeYellow = Color(0xFFFFC107);
 static const Color cardGreen = Color(0xFFB8CFB3);


  static const Color darkBlue = Color(0xFF002F34);
  static const Color teal = Color(0xFF00A49F);
  static const Color orange = Color(0xFFFF6F00);

  static const double cardRadius = 18.0; 
  static const double tileRadius = 16.0; 
  static const double pillRadius = 28.0; 

  static ThemeData light() {
    return ThemeData(
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: primaryDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: borderGrey),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: borderGrey),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: primary, width: 2),
  ),
),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: primary,
        selectedItemColor: Colors.white,
        unselectedItemColor: Color(0xB3FFFFFF),
        selectedLabelStyle: TextStyle(fontSize: 12),
        unselectedLabelStyle: TextStyle(fontSize: 12),
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}