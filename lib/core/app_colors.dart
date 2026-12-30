import 'package:flutter/material.dart';

class AccentColorPreset {
  final String name;
  final String nameAr;
  final Color color;
  const AccentColorPreset(this.name, this.nameAr, this.color);
}

/// MirrorFlow semantic dark design tokens.
/// Precision obsidian-slate neutrals paired with a single signal-teal accent.
class AppColors {
  AppColors._();

  static const List<AccentColorPreset> accentPresets = [
    AccentColorPreset('Signal Teal', 'تيل', Color(0xFF2DD4BF)),
    AccentColorPreset('Sky', 'سماوي', Color(0xFF38BDF8)),
    AccentColorPreset('Emerald', 'زمردي', Color(0xFF34D399)),
    AccentColorPreset('Indigo', 'نيلي', Color(0xFF818CF8)),
    AccentColorPreset('Amber', 'كهرماني', Color(0xFFFBBF24)),
    AccentColorPreset('Coral', 'مرجاني', Color(0xFFFB7185)),
    AccentColorPreset('Violet', 'بنفسجي', Color(0xFFA78BFA)),
    AccentColorPreset('Lime', 'ليموني', Color(0xFFA3E635)),
  ];

  static const Color defaultAccent = Color(0xFF2DD4BF);
  static const Color onAccent = Color(0xFF06201D);

  // Kept for backward compatibility with existing dialogs.
  static const Color primary = Color(0xFF2DD4BF);
  static const Color primaryLight = Color(0xFF5EEAD4);
  static const Color primaryDark = Color(0xFF14B8A6);

  static const Color accent = Color(0xFF2DD4BF);
  static const Color accentLight = Color(0xFF99F6E4);
  static const Color accentDark = Color(0xFF14B8A6);

  // Status ramps (distinct hues >15deg apart)
  static const Color success = Color(0xFF34D399);
  static const Color successLight = Color(0xFF6EE7B7);
  static const Color error = Color(0xFFF87171);
  static const Color errorLight = Color(0xFFFCA5A5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFCD34D);

  // Obsidian-slate neutral ramp
  static const Color background = Color(0xFF0B0F12);
  static const Color surface = Color(0xFF12181D);
  static const Color surfaceLight = Color(0xFF182026);
  static const Color surfaceHighlight = Color(0xFF222D35);
  static const Color cardBg = Color(0xFF151C22);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textHint = Color(0xFF64748B);
  static const Color textDisabled = Color(0xFF475569);

  static const Color border = Color(0xFF243038);
  static const Color borderLight = Color(0xFF33434E);
  static const Color borderFocus = Color(0xFF2DD4BF);

  static const Color deviceConnected = Color(0xFF34D399);
  static const Color deviceDisconnected = Color(0xFFF87171);
  static const Color deviceWifi = Color(0xFF38BDF8);
  static const Color deviceUsb = Color(0xFFFBBF24);

  /// Computes readable foreground text/icon color for any accent fill.
  static Color readableOnColor(Color background) {
    final luminance = background.computeLuminance();
    return luminance > 0.35 ? const Color(0xFF06201D) : Colors.white;
  }

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF14B8A6), Color(0xFF2DD4BF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFF12181D), Color(0xFF0B0F12)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF182026), Color(0xFF12181D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF2DD4BF), Color(0xFF38BDF8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static LinearGradient accentSeedGradient(Color accentSeed) => LinearGradient(
    colors: [accentSeed, accentSeed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
