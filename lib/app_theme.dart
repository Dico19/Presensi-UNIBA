import 'package:flutter/material.dart';

class AppTheme {
  // Brand colors
  static const unibaBlue = Color(0xFF1565C0);
  static const unibaBlue2 = Color(0xFF0D47A1);
  static const unibaYellow = Color(0xFFFFC107);

  // Extra tones (buat depth)
  static const _ink = Color(0xFF0B1220);
  static const _navy = Color(0xFF0A2A5E);

  // ===== helpers =====
  static TextTheme _textTheme(TextTheme base, ColorScheme cs) {
    return base.copyWith(
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w900,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
    );
  }

  static ThemeData light() {
    // Color scheme yang lebih “pro”: surface agak hangat, kontras bagus
    final cs = ColorScheme.fromSeed(
      seedColor: unibaBlue,
      primary: unibaBlue,
      secondary: unibaYellow,
      brightness: Brightness.light,
      surface: const Color(0xFFF7F9FF),
    ).copyWith(
      // bikin elemen UI lebih tegas
      outlineVariant: const Color(0xFFCAD6EA),
      surfaceContainerHighest: const Color(0xFFEFF4FF),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, cs),

      // Material3 “tint” biar keliatan modern
      splashFactory: InkSparkle.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: cs.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
        iconTheme: IconThemeData(color: cs.onSurface),
      ),

      // Glass card lebih solid + kontras lebih jelas
      cardTheme: CardThemeData(
        color: Colors.white.withOpacity(0.90),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
        surfaceTintColor: cs.primary.withOpacity(0.05),
      ),

      dividerTheme: DividerThemeData(
        color: cs.onSurface.withOpacity(0.10),
        thickness: 1,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.92),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.95)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary, width: 1.8),
        ),
        // label & hint lebih rapi
        labelStyle: TextStyle(fontWeight: FontWeight.w800, color: cs.onSurface),
        hintStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: cs.onSurface.withOpacity(0.55),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: Colors.white.withOpacity(0.94),
        indicatorColor: cs.primary.withOpacity(0.14),
        surfaceTintColor: cs.primary.withOpacity(0.06),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white.withOpacity(0.94),
        selectedItemColor: cs.primary,
        unselectedItemColor: cs.onSurface.withOpacity(0.55),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: cs.outlineVariant.withOpacity(0.95)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  static ThemeData dark() {
    // Dark scheme yang lebih “premium”: navy gelap, bukan hitam datar
    final cs = ColorScheme.fromSeed(
      seedColor: unibaBlue,
      primary: unibaBlue,
      secondary: unibaYellow,
      brightness: Brightness.dark,
      surface: const Color(0xFF0B1220),
    ).copyWith(
      outlineVariant: Colors.white.withOpacity(0.12),
      surfaceContainerHighest: const Color(0xFF0F1B33),
      onSurface: Colors.white.withOpacity(0.95),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: Colors.transparent,
      brightness: Brightness.dark,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, cs),
      splashFactory: InkSparkle.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: cs.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
        iconTheme: IconThemeData(color: cs.onSurface),
      ),

      // Dark glass: lebih enak dibaca, kontras jelas
      cardTheme: CardThemeData(
        color: const Color(0xFF0E1A30).withOpacity(0.82),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
        surfaceTintColor: cs.secondary.withOpacity(0.06),
      ),

      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(0.10),
        thickness: 1,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E1A30).withOpacity(0.86),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.secondary, width: 1.8),
        ),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          color: cs.onSurface.withOpacity(0.92),
        ),
        hintStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: cs.onSurface.withOpacity(0.55),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: _ink.withOpacity(0.82),
        indicatorColor: cs.secondary.withOpacity(0.20),
        surfaceTintColor: cs.secondary.withOpacity(0.06),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: _ink.withOpacity(0.82),
        selectedItemColor: cs.secondary,
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: Colors.white.withOpacity(0.18)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}
