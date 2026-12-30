import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/madoka_assets.dart';
import '../constants/pripri_assets.dart';
import '../constants/yuyuyu_assets.dart';
import 'app_typography.dart';

enum AppThemeMode {
  system,
  light,
  dark,
  yuyuyu,
  princessPrincipal,
  madoka,
}

class AppTheme {
  AppTheme._();

  static final ThemeData lightTheme = _buildTheme(
    brightness: Brightness.light,
    palette: AppThemePalette.light,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    appBarBackground: AppThemePalette.light.surface,
    scrolledUnderElevation: 1,
    cardBorderColor: AppThemePalette.light.border,
    bottomNavBackground: AppThemePalette.light.surface,
    bottomNavElevation: 4,
    snackBarBackground: const Color(0xFF1E293B),
    snackBarTextColor: const Color(0xFFF8FAFC),
  );

  static final ThemeData darkTheme = _buildTheme(
    brightness: Brightness.dark,
    palette: AppThemePalette.dark,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    appBarBackground: AppThemePalette.dark.background,
    scrolledUnderElevation: 0,
    cardBorderColor: AppThemePalette.dark.border,
    bottomNavBackground: AppThemePalette.dark.background,
    bottomNavElevation: 0,
    snackBarBackground: const Color(0xFF1E2C3E),
    snackBarTextColor: AppThemePalette.dark.textPrimary,
    snackBarBorderColor: AppThemePalette.dark.border,
  );

  static final Map<YuYuYuHeroine, ThemeData> _yuyuyuCache = {};
  static final Map<PriPriAgent, ThemeData> _pripriCache = {};
  static final Map<MadokaCharacter, ThemeData> _madokaCache = {};

  static ThemeData getTheme([
    AppThemeMode? mode,
    YuYuYuHeroine? heroine,
    PriPriAgent? pripriAgent,
    MadokaCharacter? madokaCharacter,
  ]) {
    if (mode == AppThemeMode.light) return lightTheme;
    if (mode == AppThemeMode.yuyuyu) return yuyuyuTheme(heroine);
    if (mode == AppThemeMode.princessPrincipal) {
      return princessPrincipalTheme(pripriAgent);
    }
    if (mode == AppThemeMode.madoka) {
      return madokaTheme(madokaCharacter);
    }
    return darkTheme;
  }

  /// Dedicated *Yuuki Yuuna wa Yuusha de Aru* (Mankai Twilight) theme.
  static ThemeData yuyuyuTheme([YuYuYuHeroine? heroine]) {
    final activeHeroine = heroine ?? YuYuYuAssets.heroines.first;
    return _yuyuyuCache.putIfAbsent(activeHeroine, () {
      final palette = AppThemePalette.yuyuyu(activeHeroine.accentColor);
      final terminalBorder =
          Color.lerp(palette.border, YuYuYuAssets.shinjuGold, 0.16)!;
      return _buildTheme(
        brightness: Brightness.dark,
        palette: palette,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        appBarBackground: palette.background,
        scrolledUnderElevation: 0,
        cardBorderColor: terminalBorder,
        bottomNavBackground: palette.background,
        bottomNavElevation: 0,
        snackBarBackground: const Color(0xFF2B1B42),
        snackBarTextColor: palette.textPrimary,
        snackBarBorderColor: terminalBorder,
      );
    });
  }

  /// Dedicated *Princess Principal* (Albion Nocturne) theme.
  static ThemeData princessPrincipalTheme([PriPriAgent? agent]) {
    final activeAgent = agent ?? PriPriAssets.agents.first;
    return _pripriCache.putIfAbsent(activeAgent, () {
      final palette = AppThemePalette.princessPrincipal(activeAgent.accentColor);
      final dossierBorder =
          Color.lerp(palette.border, PriPriAssets.antiqueBrass, 0.22)!;
      return _buildTheme(
        brightness: Brightness.dark,
        palette: palette,
        onPrimary: AppColors.foregroundOn(activeAgent.accentColor),
        onSecondary: Colors.black,
        appBarBackground: palette.background,
        scrolledUnderElevation: 0,
        cardBorderColor: dossierBorder,
        bottomNavBackground: palette.background,
        bottomNavElevation: 0,
        snackBarBackground: const Color(0xFF28232E),
        snackBarTextColor: palette.textPrimary,
        snackBarBorderColor: dossierBorder,
      );
    });
  }

  /// Dedicated *Mahou Shoujo Madoka☆Magica: Walpurgis no Kaiten* theme.
  static ThemeData madokaTheme([MadokaCharacter? character]) {
    final activeCharacter = character ?? MadokaAssets.characters.first;
    return _madokaCache.putIfAbsent(activeCharacter, () {
      final palette = AppThemePalette.madoka(activeCharacter.accentColor);
      final stageBorder =
          Color.lerp(palette.border, MadokaAssets.baroqueGold, 0.24)!;
      return _buildTheme(
        brightness: Brightness.dark,
        palette: palette,
        onPrimary: AppColors.foregroundOn(activeCharacter.accentColor),
        onSecondary: Colors.black,
        appBarBackground: palette.background,
        scrolledUnderElevation: 0,
        cardBorderColor: stageBorder,
        bottomNavBackground: palette.background,
        bottomNavElevation: 0,
        snackBarBackground: const Color(0xFF1F1C2A),
        snackBarTextColor: palette.textPrimary,
        snackBarBorderColor: stageBorder,
      );
    });
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppThemePalette palette,
    required Color onPrimary,
    required Color onSecondary,
    required Color appBarBackground,
    required double scrolledUnderElevation,
    required Color cardBorderColor,
    required Color bottomNavBackground,
    required double bottomNavElevation,
    required Color snackBarBackground,
    required Color snackBarTextColor,
    Color? snackBarBorderColor,
  }) {
    final baseTextTheme = brightness == Brightness.light
        ? ThemeData.light().textTheme
        : ThemeData.dark().textTheme;
    final textTheme = baseTextTheme.apply(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fallbackFonts,
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.fontFamily,
      extensions: [palette],
      scaffoldBackgroundColor: palette.background,
      primaryColor: palette.accent,
      canvasColor: palette.surface,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: palette.accent,
        onPrimary: onPrimary,
        secondary: palette.secondaryAccent,
        onSecondary: onSecondary,
        error: AppColors.statusDropped,
        onError: Colors.white,
        surface: palette.surface,
        onSurface: palette.textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        elevation: 0,
        scrolledUnderElevation: scrolledUnderElevation,
        centerTitle: false,
        iconTheme: IconThemeData(color: palette.textPrimary),
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: palette.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 18,
          fontFamily: AppTypography.fontFamily,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: cardBorderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.inputSurface,
        hintStyle: TextStyle(color: palette.textMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        labelStyle: textTheme.labelSmall?.copyWith(
          color: palette.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bottomNavBackground,
        selectedItemColor: palette.accent,
        unselectedItemColor: palette.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: bottomNavElevation,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cardBorderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackBarBackground,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: snackBarTextColor,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: snackBarBorderColor != null
              ? BorderSide(color: snackBarBorderColor)
              : BorderSide.none,
        ),
        elevation: 4,
      ),
    );
  }
}
