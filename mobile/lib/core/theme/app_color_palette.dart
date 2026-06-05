import 'package:flutter/material.dart';

enum ThemePaletteId {
  pink('pink', '粉色'),
  red('red', '红色'),
  blue('blue', '蓝色'),
  green('green', '绿色'),
  purple('purple', '紫色');

  const ThemePaletteId(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static ThemePaletteId fromStorageKey(String? key) {
    return ThemePaletteId.values.firstWhere(
      (id) => id.storageKey == key,
      orElse: () => ThemePaletteId.pink,
    );
  }
}

class AppColorPalette {
  const AppColorPalette({
    required this.id,
    required this.background,
    required this.accentLight,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    this.card = const Color(0xFFFFFFFF),
  });

  final ThemePaletteId id;
  final Color background;
  final Color accentLight;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color card;
}

class AppColorPalettes {
  static const pink = AppColorPalette(
    id: ThemePaletteId.pink,
    background: Color(0xFFFFF5EB),
    accentLight: Color(0xFFFFD6E0),
    accent: Color(0xFFFF8FA3),
    textPrimary: Color(0xFF5C4033),
    textSecondary: Color(0xFF9A7B6F),
  );

  static const red = AppColorPalette(
    id: ThemePaletteId.red,
    background: Color(0xFFFFF0F0),
    accentLight: Color(0xFFFFCDD2),
    accent: Color(0xFFE53935),
    textPrimary: Color(0xFF4A2C2C),
    textSecondary: Color(0xFF8D6E6E),
  );

  static const blue = AppColorPalette(
    id: ThemePaletteId.blue,
    background: Color(0xFFF0F7FF),
    accentLight: Color(0xFFBBDEFB),
    accent: Color(0xFF42A5F5),
    textPrimary: Color(0xFF2C3E50),
    textSecondary: Color(0xFF78909C),
  );

  static const green = AppColorPalette(
    id: ThemePaletteId.green,
    background: Color(0xFFF1FAF5),
    accentLight: Color(0xFFC8E6C9),
    accent: Color(0xFF66BB6A),
    textPrimary: Color(0xFF2E4A3E),
    textSecondary: Color(0xFF7A9E8E),
  );

  static const purple = AppColorPalette(
    id: ThemePaletteId.purple,
    background: Color(0xFFF8F0FF),
    accentLight: Color(0xFFE1BEE7),
    accent: Color(0xFFAB47BC),
    textPrimary: Color(0xFF4A2C4A),
    textSecondary: Color(0xFF8E7A8E),
  );

  static AppColorPalette byId(ThemePaletteId id) => switch (id) {
        ThemePaletteId.pink => pink,
        ThemePaletteId.red => red,
        ThemePaletteId.blue => blue,
        ThemePaletteId.green => green,
        ThemePaletteId.purple => purple,
      };

  static List<AppColorPalette> get all => [pink, red, blue, green, purple];
}
