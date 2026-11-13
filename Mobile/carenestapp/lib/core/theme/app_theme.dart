import 'package:flutter/material.dart';

abstract final class CareNestColors {
  static const forest = Color(0xFF176B5B);
  static const forestDark = Color(0xFF0D453D);
  static const leaf = Color(0xFF72A276);
  static const peach = Color(0xFFF2A66F);
  static const cream = Color(0xFFFFF8EE);
  static const mist = Color(0xFFF1F7F3);
  static const ink = Color(0xFF19332E);
  static const muted = Color(0xFF687B76);
  static const border = Color(0xFFD9E5DF);
  static const danger = Color(0xFFBA3D48);
}

abstract final class AppTheme {
  static const _actionHeight = 48.0;
  static const _actionPadding = EdgeInsets.symmetric(horizontal: 18);
  static const _actionTextStyle = TextStyle(
    fontSize: 14,
    height: 1.15,
    fontWeight: FontWeight.w700,
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: CareNestColors.forest,
      brightness: Brightness.light,
      primary: CareNestColors.forest,
      secondary: CareNestColors.peach,
      surface: Colors.white,
      error: CareNestColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Lato',
      colorScheme: scheme,
      scaffoldBackgroundColor: CareNestColors.mist,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 38,
          height: 1.05,
          fontWeight: FontWeight.w700,
          color: CareNestColors.ink,
          letterSpacing: -1.2,
        ),
        headlineMedium: TextStyle(
          fontSize: 30,
          height: 1.12,
          fontWeight: FontWeight.w700,
          color: CareNestColors.ink,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: CareNestColors.ink,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.55,
          color: CareNestColors.ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: CareNestColors.muted,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FBF9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
        labelStyle: const TextStyle(
          color: CareNestColors.muted,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(color: Color(0xFF9AABA5)),
        prefixIconColor: CareNestColors.forest,
        suffixIconColor: CareNestColors.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CareNestColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CareNestColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: CareNestColors.forest,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CareNestColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: CareNestColors.danger,
            width: 1.6,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, _actionHeight),
          padding: _actionPadding,
          backgroundColor: CareNestColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CareNestColors.forest.withValues(
            alpha: 0.45,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
          textStyle: _actionTextStyle,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, _actionHeight),
          padding: _actionPadding,
          backgroundColor: CareNestColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CareNestColors.forest.withValues(
            alpha: 0.45,
          ),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.75),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: _actionTextStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: _actionPadding,
          foregroundColor: CareNestColors.ink,
          side: const BorderSide(color: CareNestColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: _actionTextStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: CareNestColors.forest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _actionTextStyle,
        ),
      ),
    );
  }
}
