import 'package:flutter/material.dart';

/// Renkler docs/05-ui-ux-guidelines.md dosyasından gelir.
abstract final class AppColors {
  static const background = Color(0xFF0F1115);
  static const card = Color(0xFF1A1D24);
  static const accent = Color(0xFFE5383B);
  static const success = Color(0xFF2FBF71);
  static const warning = Color(0xFFF4A300);

  /// Grafiklerde yalnız veri gösterir, iyi veya kötü demez (docs/05 "Renk dili").
  static const data = Color(0xFF3B82F6);

  /// Logonun gölgeli yan yüzü ve iç duvarı (docs/logo/yandan-sifir.svg).
  static const logoSide = Color(0xFF9E2226);
  static const logoInner = Color(0xFF5E1417);
}

abstract final class AppTheme {
  static ThemeData get dark => _build(
    Brightness.dark,
    surface: AppColors.background,
    card: AppColors.card,
  );

  static ThemeData get light => _build(
    Brightness.light,
    surface: const Color(0xFFF6F7F9),
    card: Colors.white,
  );

  static ThemeData _build(
    Brightness brightness, {
    required Color surface,
    required Color card,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.accent,
          onPrimary: Colors.white,
          surface: surface,
        );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
      cardTheme: CardThemeData(color: card),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: card),
      // Dokunma hedefi en az 48 dp (NFR-09)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}
