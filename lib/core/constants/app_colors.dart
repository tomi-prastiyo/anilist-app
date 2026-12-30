import 'package:flutter/material.dart';
import 'madoka_assets.dart';
import 'pripri_assets.dart';
import 'yuyuyu_assets.dart';

enum AnimeThemeStyle {
  none,
  yuyuyu,
  princessPrincipal,
  madoka,
}

@immutable
class AppThemePalette extends ThemeExtension<AppThemePalette> {
  final Color background;
  final Color surface;
  final Color card;
  final Color border;
  final Color inputSurface;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color secondaryAccent;
  final AnimeThemeStyle animeStyle;

  bool get isYuYuYu => animeStyle == AnimeThemeStyle.yuyuyu;
  bool get isPrincessPrincipal =>
      animeStyle == AnimeThemeStyle.princessPrincipal;
  bool get isMadoka => animeStyle == AnimeThemeStyle.madoka;
  bool get isAnimeTheme => animeStyle != AnimeThemeStyle.none;

  const AppThemePalette({
    required this.background,
    required this.surface,
    required this.card,
    required this.border,
    required this.inputSurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.secondaryAccent,
    this.animeStyle = AnimeThemeStyle.none,
  });

  static const dark = AppThemePalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    card: AppColors.darkCard,
    border: Color(0x14FFFFFF),
    inputSurface: AppColors.darkSurfaceInput,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    accent: AppColors.brandBlue,
    secondaryAccent: AppColors.brandDarkBlue,
    animeStyle: AnimeThemeStyle.none,
  );

  static const light = AppThemePalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    card: AppColors.lightCard,
    border: AppColors.lightBorder,
    inputSurface: Colors.white,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textMuted: AppColors.lightTextMuted,
    accent: AppColors.brandBlue,
    secondaryAccent: AppColors.brandDarkBlue,
    animeStyle: AnimeThemeStyle.none,
  );

  static AppThemePalette yuyuyu([Color accent = const Color(0xFFF472B6)]) => AppThemePalette(
        background: YuYuYuAssets.twilightBg,
        surface: YuYuYuAssets.twilightSurface,
        card: YuYuYuAssets.twilightCard,
        border: YuYuYuAssets.twilightBorder,
        inputSurface: YuYuYuAssets.twilightInput,
        textPrimary: YuYuYuAssets.blossomTextPrimary,
        textSecondary: YuYuYuAssets.blossomTextSecondary,
        textMuted: YuYuYuAssets.blossomTextMuted,
        accent: accent,
        secondaryAccent: YuYuYuAssets.shinjuGold,
        animeStyle: AnimeThemeStyle.yuyuyu,
      );

  static AppThemePalette princessPrincipal([
    Color accent = const Color(0xFF38D9F5),
  ]) =>
      AppThemePalette(
        background: PriPriAssets.albionBg,
        surface: PriPriAssets.albionSurface,
        card: PriPriAssets.albionCard,
        border: PriPriAssets.albionBorder,
        inputSurface: PriPriAssets.albionInput,
        textPrimary: PriPriAssets.parchmentPrimary,
        textSecondary: PriPriAssets.parchmentSecondary,
        textMuted: PriPriAssets.parchmentMuted,
        accent: accent,
        secondaryAccent: PriPriAssets.antiqueBrass,
        animeStyle: AnimeThemeStyle.princessPrincipal,
      );

  static AppThemePalette madoka([
    Color accent = const Color(0xFFA855F7),
  ]) =>
      AppThemePalette(
        background: MadokaAssets.kaitenBg,
        surface: MadokaAssets.kaitenSurface,
        card: MadokaAssets.kaitenCard,
        border: MadokaAssets.kaitenBorder,
        inputSurface: MadokaAssets.kaitenInput,
        textPrimary: MadokaAssets.velvetPrimary,
        textSecondary: MadokaAssets.velvetSecondary,
        textMuted: MadokaAssets.velvetMuted,
        accent: accent,
        secondaryAccent: MadokaAssets.baroqueGold,
        animeStyle: AnimeThemeStyle.madoka,
      );

  @override
  AppThemePalette copyWith({
    Color? background,
    Color? surface,
    Color? card,
    Color? border,
    Color? inputSurface,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? secondaryAccent,
    AnimeThemeStyle? animeStyle,
  }) {
    return AppThemePalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      card: card ?? this.card,
      border: border ?? this.border,
      inputSurface: inputSurface ?? this.inputSurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      animeStyle: animeStyle ?? this.animeStyle,
    );
  }

  @override
  AppThemePalette lerp(ThemeExtension<AppThemePalette>? other, double t) {
    if (other is! AppThemePalette) return this;
    return AppThemePalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputSurface: Color.lerp(inputSurface, other.inputSurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      animeStyle: t < 0.5 ? animeStyle : other.animeStyle,
    );
  }
}

class AppColors {
  AppColors._();

  // AniList Brand Colors
  static const Color brandBlue = Color(0xFF3DB4F2);
  static const Color brandDarkBlue = Color(0xFF02A9FF);
  static const Color brandNavy = Color(0xFF152232);
  static const Color accentUserCustom = Color(0xFFD878CB); // Custom user accent (e.g. PdBear)

  // Dark Theme Palette (AniList Dark)
  static const Color darkBackground = Color(0xFF0B1622);
  static const Color darkSurface = Color(0xFF151F2E);
  static const Color darkSurfaceAlt = Color(0xFF0F161F);
  static const Color darkSurfaceInput = Color(0xFF060C13);
  static const Color darkCard = Color(0xFF192639);
  static const Color darkBorder = Color(0xFF22354E);
  static const Color darkTextPrimary = Color(0xFFEDF1F5);
  static const Color darkTextSecondary = Color(0xFF9FADBD);
  static const Color darkTextMuted = Color(0xFF728AA1);
  static const Color darkTextDim = Color(0xFF8596A5);

  // Light Theme Palette
  static const Color lightBackground = Color(0xFFEDF1F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF263238);
  static const Color lightTextSecondary = Color(0xFF516170);
  static const Color lightTextMuted = Color(0xFF8BA0B2);

  // Scoring & Status Colors (Official AniList Web Tokens)
  static const Color scoreHigh = Color(0xFF46C07B); // >= 75
  static const Color scoreMedium = Color(0xFFF7A361); // 60 - 74
  static const Color scoreLow = Color(0xFFE85D75); // < 60

  static const Color statusWatching = Color(0xFF7BD555);
  static const Color statusCompleted = Color(0xFF3DB4F2);
  static const Color statusPaused = Color(0xFFF79A63);
  static const Color statusDropped = Color(0xFFE85D75);
  static const Color statusPlanning = Color(0xFF9FADBD);
  static const Color statusRepeating = Color(0xFF7C57E8);
  static const Color statusBehind = Color(0xFFE85D75);
  static const Color statusAiring = Color(0xFFF79A63);

  // Accent Tones
  static const Color favoritePink = Color(0xFFE53E3E);
  static const Color shimmerBase = Color(0xFF1A2634);
  static const Color shimmerHighlight = Color(0xFF283A4E);

  /// Resolves AniList user options.profileColor into a concrete Flutter Color
  static Color getProfileAccentColor(String? colorName) {
    if (colorName == null || colorName.isEmpty) return brandBlue;
    final lower = colorName.toLowerCase();
    switch (lower) {
      case 'blue':
        return brandBlue;
      case 'purple':
        return const Color(0xFFC063FF);
      case 'pink':
        return accentUserCustom;
      case 'orange':
        return const Color(0xFFF79A63);
      case 'red':
        return const Color(0xFFE85D75);
      case 'green':
        return const Color(0xFF46C07B);
      case 'gray':
      case 'grey':
        return const Color(0xFF677B94);
      default:
        if (colorName.startsWith('#') && colorName.length == 7) {
          final hex = colorName.substring(1);
          final val = int.tryParse('FF$hex', radix: 16);
          if (val != null) return Color(val);
        }
        return brandBlue;
    }
  }

  // Dynamic Theme-Aware Helpers
  static Color background(BuildContext context) => context.appBackground;
  static Color surface(BuildContext context) => context.appSurface;
  static Color card(BuildContext context) => context.appCard;
  static Color border(BuildContext context) => context.appBorder;
  static Color textPrimary(BuildContext context) => context.appTextPrimary;
  static Color textSecondary(BuildContext context) => context.appTextSecondary;
  static Color textMuted(BuildContext context) => context.appTextMuted;
  static Color inputSurface(BuildContext context) => context.appInputSurface;

  /// Returns [Colors.black] or [Colors.white] for crisp legibility over [background].
  static Color foregroundOn(Color background, {double threshold = 0.55}) =>
      background.computeLuminance() > threshold ? Colors.black : Colors.white;
}

/// Convenience extension on [BuildContext] for clean, responsive theming.
extension ThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  AppThemePalette get appPalette =>
      Theme.of(this).extension<AppThemePalette>() ??
      (isDark ? AppThemePalette.dark : AppThemePalette.light);

  Color get appBackground => appPalette.background;
  Color get appSurface => appPalette.surface;
  Color get appCard => appPalette.card;
  Color get appBorder => appPalette.border;
  Color get appTextPrimary => appPalette.textPrimary;
  Color get appTextSecondary => appPalette.textSecondary;
  Color get appTextMuted => appPalette.textMuted;
  Color get appInputSurface => appPalette.inputSurface;
  Color get appAccent => appPalette.accent;
  Color get appOnAccent => AppColors.foregroundOn(appAccent);
  Color get appSecondaryAccent => appPalette.secondaryAccent;
  AnimeThemeStyle get animeThemeStyle => appPalette.animeStyle;
  bool get isYuYuYu => appPalette.isYuYuYu;
  bool get isPrincessPrincipal => appPalette.isPrincessPrincipal;
  bool get isMadoka => appPalette.isMadoka;
  bool get isAnimeTheme => appPalette.isAnimeTheme;
}

