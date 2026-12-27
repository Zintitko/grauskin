import 'package:flutter/material.dart';

/// Color tokens extracted from the official `grau-lite` stylesheet (`app.css`).
class GrauPalette extends ThemeExtension<GrauPalette> {
  final Color bg;
  final Color s1;
  final Color s2;
  final Color s3;
  final Color text;
  final Color muted;
  final Color border;
  final Color imgBg;
  final Color accent;
  final Color accentSoft;
  final Color accentText;
  final Color ok;
  final Color okSoft;
  final Color warn;
  final Color warnSoft;
  final Color danger;
  final Color dangerSoft;

  const GrauPalette({
    required this.bg,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.text,
    required this.muted,
    required this.border,
    required this.imgBg,
    required this.accent,
    required this.accentSoft,
    required this.accentText,
    required this.ok,
    required this.okSoft,
    required this.warn,
    required this.warnSoft,
    required this.danger,
    required this.dangerSoft,
  });

  factory GrauPalette.forMode({
    required bool isDark,
    required String areaSlug,
  }) {
    final isCharacters = areaSlug == 'personagens';

    final accent = isCharacters ? const Color(0xFFFF4A4A) : const Color(0xFF005FDB);
    final accentSoftDark =
        isCharacters ? const Color(0xFF3C181C) : const Color(0xFF091D39);
    final accentTextDark =
        isCharacters ? const Color(0xFFFFA5A5) : const Color(0xFF80AFED);
    final accentSoftLight =
        isCharacters ? const Color(0xFFFFE9E9) : const Color(0xFFE0ECFB);
    final accentTextLight =
        isCharacters ? const Color(0xFFB33434) : const Color(0xFF004399);

    if (isDark) {
      return GrauPalette(
        bg: const Color(0xFF0B0C10),
        s1: const Color(0xFF15171E),
        s2: const Color(0xFF1D2029),
        s3: const Color(0xFF2A2E3A),
        text: const Color(0xFFF2F3F5),
        muted: const Color(0xFF8D93A3),
        border: const Color(0xFF242833),
        imgBg: const Color(0xFF161922),
        accent: accent,
        accentSoft: accentSoftDark,
        accentText: accentTextDark,
        ok: const Color(0xFF3FD3A2),
        okSoft: const Color(0xFF10342A),
        warn: const Color(0xFFFFCF5C),
        warnSoft: const Color(0xFF3A2D0E),
        danger: const Color(0xFFFF6B81),
        dangerSoft: const Color(0xFF3B1520),
      );
    }

    return GrauPalette(
      bg: const Color(0xFFFFFFFF),
      s1: const Color(0xFFF3F4F7),
      s2: const Color(0xFFE9EBF0),
      s3: const Color(0xFFD9DCE4),
      text: const Color(0xFF0F1115),
      muted: const Color(0xFF5F6575),
      border: const Color(0xFFE3E5EB),
      imgBg: const Color(0xFFEEF0F4),
      accent: accent,
      accentSoft: accentSoftLight,
      accentText: accentTextLight,
      ok: const Color(0xFF0F8A5F),
      okSoft: const Color(0xFFDCF5EA),
      warn: const Color(0xFF8A5A00),
      warnSoft: const Color(0xFFFFF2D6),
      danger: const Color(0xFFC9334D),
      dangerSoft: const Color(0xFFFFE3E8),
    );
  }

  static GrauPalette of(BuildContext context) {
    return Theme.of(context).extension<GrauPalette>() ??
        GrauPalette.forMode(isDark: true, areaSlug: 'veiculos');
  }

  @override
  GrauPalette copyWith({
    Color? bg,
    Color? s1,
    Color? s2,
    Color? s3,
    Color? text,
    Color? muted,
    Color? border,
    Color? imgBg,
    Color? accent,
    Color? accentSoft,
    Color? accentText,
    Color? ok,
    Color? okSoft,
    Color? warn,
    Color? warnSoft,
    Color? danger,
    Color? dangerSoft,
  }) {
    return GrauPalette(
      bg: bg ?? this.bg,
      s1: s1 ?? this.s1,
      s2: s2 ?? this.s2,
      s3: s3 ?? this.s3,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      imgBg: imgBg ?? this.imgBg,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentText: accentText ?? this.accentText,
      ok: ok ?? this.ok,
      okSoft: okSoft ?? this.okSoft,
      warn: warn ?? this.warn,
      warnSoft: warnSoft ?? this.warnSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
    );
  }

  @override
  GrauPalette lerp(ThemeExtension<GrauPalette>? other, double t) {
    if (other is! GrauPalette) return this;
    return GrauPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      s1: Color.lerp(s1, other.s1, t)!,
      s2: Color.lerp(s2, other.s2, t)!,
      s3: Color.lerp(s3, other.s3, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      imgBg: Color.lerp(imgBg, other.imgBg, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okSoft: Color.lerp(okSoft, other.okSoft, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnSoft: Color.lerp(warnSoft, other.warnSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
    );
  }
}

class GrauTheme {
  static ThemeData build({
    required bool isDark,
    required String areaSlug,
  }) {
    final palette = GrauPalette.forMode(isDark: isDark, areaSlug: areaSlug);
    final brightness = isDark ? Brightness.dark : Brightness.light;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.accent,
      onPrimary: Colors.white,
      secondary: palette.accentText,
      onSecondary: isDark ? Colors.black : Colors.white,
      error: palette.danger,
      onError: Colors.white,
      surface: palette.s1,
      onSurface: palette.text,
      surfaceContainerHighest: palette.s2,
      outline: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bg,
      canvasColor: palette.bg,
      dividerColor: palette.border,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: palette.s1,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.s2,
        contentTextStyle: TextStyle(
          color: palette.text,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.s1,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}
