import 'package:flutter/material.dart';

class PersiaColors {
  PersiaColors._();

  // Brand Sapphire & Sky
  static const Color primaryBlue = Color(0xFF1465F0);
  static const Color vibrantBlue = Color(0xFF2182FF);
  static const Color skyAccent = Color(0xFF349DFF);
  static const Color lightSky = Color(0xFF66BCFF);
  static const Color deepBlue = Color(0xFF0B2D6E);

  // Status
  static const Color mintSuccess = Color(0xFF17C48B);
  static const Color emeraldBright = Color(0xFF2BE2A5);
  static const Color emeraldDeep = Color(0xFF0E9F6E);
  static const Color dangerRed = Color(0xFFF43F5E);
  static const Color dangerSoft = Color(0xFFFF5A78);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color protectedBlue = primaryBlue;
  static const Color syncSlate = Color(0xFF64748B);

  // Atmospheric Canvases (exact preview tokens)
  static const Color lightCanvasTop = Color(0xFFDCEBFF);
  static const Color lightCanvas = Color(0xFFEDF5FF);
  static const Color lightCanvasBottom = Color(0xFFE5F0FF);

  static const Color darkCanvasTop = Color(0xFF0A1326);
  static const Color darkCanvas = Color(0xFF0C111C);
  static const Color darkCanvasBottom = Color(0xFF0B0E16);
  static const Color navySurface = Color(0xFF151D2C);
  static const Color mapOcean = Color(0xFF111620);

  // Typography
  static const Color inkLight = Color(0xFF0B1730);
  static const Color inkDark = Color(0xFFF5F8FC);
  static const Color mutedLight = Color(0xFF5B6B85);
  static const Color mutedDark = Color(0xFF8F9BB0);
}

class PersiaFormatters {
  PersiaFormatters._();

  static const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static String localizeDigits(String input, bool isPersian) {
    if (!isPersian) return input;
    final buf = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buf.write(_faDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static String formatWithCommas(int value, bool isPersian) {
    final s = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(s[i]);
    }
    return localizeDigits(buf.toString(), isPersian);
  }

  static String formatToman(int amount, bool isPersian) {
    final numStr = formatWithCommas(amount, isPersian);
    return isPersian ? '$numStr تومان' : '$numStr Toman';
  }

  static String formatDataMb(int mb, bool isPersian) {
    if (mb >= 1024) {
      final gb = mb / 1024.0;
      final str = gb == gb.roundToDouble()
          ? gb.round().toString()
          : gb.toStringAsFixed(1);
      final localized = localizeDigits(str, isPersian);
      return isPersian ? '$localized گیگابایت' : '$localized GB';
    }
    final localized = localizeDigits(mb.toString(), isPersian);
    return isPersian ? '$localized مگابایت' : '$localized MB';
  }

  static String formatDataCompact(int mb) {
    if (mb >= 1024) {
      final gb = mb / 1024.0;
      final str = gb == gb.roundToDouble()
          ? gb.round().toString()
          : gb.toStringAsFixed(1);
      return '$str GB';
    }
    return '$mb MB';
  }
}

class PersiaTheme {
  PersiaTheme._();

  static const String persianFontFamily = 'Vazirmatn';
  static const String latinFontFamily = 'PlusJakartaSans';

  static ThemeData buildTheme({
    required Brightness brightness,
    required bool isPersian,
  }) {
    final isDark = brightness == Brightness.dark;
    final primaryFont = isPersian ? persianFontFamily : latinFontFamily;
    final fallbackFonts =
        isPersian ? const [latinFontFamily] : const [persianFontFamily];

    final rawBase =
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    final baseTextTheme = rawBase.apply(
      fontFamily: primaryFont,
      fontFamilyFallback: fallbackFonts,
      bodyColor: isDark ? PersiaColors.inkDark : PersiaColors.inkLight,
      displayColor: isDark ? PersiaColors.inkDark : PersiaColors.inkLight,
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: PersiaColors.primaryBlue,
      brightness: brightness,
      primary: PersiaColors.primaryBlue,
      secondary: PersiaColors.skyAccent,
      error: PersiaColors.dangerRed,
      surface: isDark ? PersiaColors.navySurface : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: primaryFont,
      fontFamilyFallback: fallbackFonts,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? PersiaColors.darkCanvas : PersiaColors.lightCanvas,
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: isDark ? PersiaColors.inkDark : PersiaColors.inkLight,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PersiaColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.92),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : const Color(0xFFD5E3F6),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : const Color(0xFFD5E3F6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: PersiaColors.primaryBlue,
            width: 1.6,
          ),
        ),
      ),
    );
  }
}
