import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import 'wrapped_models.dart';

/// Unified DRY theme adapter powering all Mankai Wrapped slides, Bento Poster,
/// switcher sheet, and Post-to-AniList export across YuYuYu & Princess Principal.
@immutable
class WrappedThemeProfile {
  final bool isPriPri;
  final String id;
  final String name;
  final String shortName;
  final String groupLabel;
  final String chapterLabel;
  final String greeting;
  final String motto;
  final Color accent;
  final Color secondaryAccent;
  final Color secondaryAccentSoft;
  final Color bg;
  final Color surface;
  final Color card;
  final Color input;
  final Color textPrimary;
  final Color textSecondary;
  final String primaryAsset;
  final String? secondaryCompanionAsset;
  final String backdropAsset;
  final String coverEyebrow;
  final String titlePrefix;
  final String switcherButtonLabel;
  final String switcherSheetTitle;
  final String personaButtonLabel;
  final String udonEyebrow;
  final String personaHookPrefix;
  final String shareEmoji;
  final String rankCardLabel;
  final String fuelCardLabel;
  final String fuelEmoji;
  final String fuelUnit;
  final String fuelMarkdownLabel;
  final String vibeLabel;
  final String clearanceLabel;
  final String footerLinePrefix;

  const WrappedThemeProfile({
    required this.isPriPri,
    required this.id,
    required this.name,
    required this.shortName,
    required this.groupLabel,
    required this.chapterLabel,
    required this.greeting,
    required this.motto,
    required this.accent,
    required this.secondaryAccent,
    required this.secondaryAccentSoft,
    required this.bg,
    required this.surface,
    required this.card,
    required this.input,
    required this.textPrimary,
    required this.textSecondary,
    required this.primaryAsset,
    this.secondaryCompanionAsset,
    required this.backdropAsset,
    required this.coverEyebrow,
    required this.titlePrefix,
    required this.switcherButtonLabel,
    required this.switcherSheetTitle,
    required this.personaButtonLabel,
    required this.udonEyebrow,
    required this.personaHookPrefix,
    required this.shareEmoji,
    required this.rankCardLabel,
    required this.fuelCardLabel,
    required this.fuelEmoji,
    required this.fuelUnit,
    required this.fuelMarkdownLabel,
    required this.vibeLabel,
    required this.clearanceLabel,
    required this.footerLinePrefix,
  });

  static const Map<String, String> _albionPersonaTitles = {
    'hinata': 'Cipher Archivist',
    'itsuki': 'Gaslamp Page Turner',
    'sonoko': 'Albion Loyalty Keeper',
    'chikage': 'Shadow Wire Rebel',
    'suzume': 'Wall-Gate Sentinel',
    'yumiko': 'Royal Court Connoisseur',
    'karin': 'Clockwork Perfectionist',
    'sumi': 'Gaslamp Marksman',
    'shizuku': 'Night-Shift Hunter',
    'aya': 'Tea-Room Curator',
    'utano': 'London Marathon Agent',
    'mito': 'Thames Calm Supporter',
    'takashima': 'Dawn Signal Striker',
    'mebuki': 'Control Desk Commander',
    'gin': 'Twin-Blade Attaché',
    'tamako': 'Queen’s Mayfair Protector',
    'anzu': 'Quiet Cipher Scholar',
    'fuu': 'Tea-Room Handler',
    'wakaba': 'Albion Storm Vanguard',
    'mimori': 'C-Ball Tactician',
    'yuuna': 'White Pigeon Chronicler',
    'akamine': 'Black Lizard Explorer',
  };

  static const Map<String, String> _albionPersonaQuotes = {
    'hinata': 'Safeguards treasured manga volumes and decodes every quiet memory.',
    'itsuki': 'Prefers studying stories chapter by chapter under calm gaslamp light.',
    'sonoko': 'Revisits prized dossiers until every key scene is committed to memory!',
    'chikage': 'Cuts cleanly through dark worlds and drops anything below standard.',
    'suzume': 'Picks missions carefully and protects watchlist order at every gate.',
    'yumiko': 'Stands proudly behind refined taste even when public consensus disagrees.',
    'karin': 'Holds every series to exacting White Pigeon precision—zero mercy!',
    'sumi': 'Locks onto timeless classics that stood the test of eras.',
    'shizuku': 'Tracks high-impact theatrical features with razor-sharp instincts.',
    'aya': 'Shares thoughtful notes and keeps briefing threads warm all year.',
    'utano': 'Maintains a steady year-round dispatch of completed titles across London!',
    'mito': 'Quiet daily reliability with zero dropped missions across the seasons.',
    'takashima': 'Powers through massive episode marathons with unstoppable operative grit!',
    'mebuki': 'Commands ambitious seasonal lineups and brings every case file home!',
    'gin': 'Dives headfirst into thrilling bouts and revisits proudest victories!',
    'tamako': 'Covers every genre with steady resolve and fearless curiosity!',
    'anzu': 'Reads between every clue and unravels intricate mysteries calmly.',
    'fuu': 'Turns hectic weeks into warm briefing breaks with the finest black tea.',
    'wakaba': 'Always leading the vanguard into bold action and high-stakes operations!',
    'mimori': 'Weighs deeply emotional stories with razor-sharp tactical judgment.',
    'yuuna': 'Full of energy charting vivid worlds, loyal bonds, and wonder!',
    'akamine': 'Always ready to chart unfamiliar genres over a fresh cup of tea!',
  };

  Color get onAccent => AppColors.foregroundOn(accent);
  Color get onSecondary => AppColors.foregroundOn(secondaryAccent);

  String resolvePersonaTitle(WrappedSummary summary) {
    if (!isPriPri) return summary.personaTitle;
    return _albionPersonaTitles[summary.matchedHeroId] ??
        'Albion Dossier Operative';
  }

  String resolvePersonaQuote(WrappedSummary summary) {
    if (!isPriPri) return summary.personaQuote;
    return _albionPersonaQuotes[summary.matchedHeroId] ??
        'Keeps every watched file neatly cataloged inside Team White Pigeon.';
  }

  String resolveSociabilityLabel(WrappedSummary summary) {
    if (!isPriPri) return summary.sociabilityLabel;
    switch (summary.sociabilityLabel) {
      case 'Hero Club Idol':
        return 'Albion Luminary';
      case 'Club Regular':
        return 'Team Regular';
      case 'Warm Ally':
        return 'Trusted Ally';
      default:
        return summary.sociabilityLabel;
    }
  }

  String resolvePurificationLabel(WrappedSummary summary) {
    if (!isPriPri) return summary.purificationLabel;
    switch (summary.purificationLabel) {
      case 'Pure Blossom 🌸':
        return 'Top Secret Clean ⚙️';
      case 'Innocent ✨':
        return 'Clear Record ✨';
      case 'Cheeky Hero 👀':
        return 'Under Surveillance 👀';
      case 'Wild Jukai 🔥':
        return 'Classified Red 🔥';
      default:
        return summary.purificationLabel;
    }
  }

  String resolveRpgStatLabel(String label) {
    if (isPriPri && label == 'Udon Stamina') return 'Tea Stamina';
    return label;
  }

  factory WrappedThemeProfile.fromYuYuYu(YuYuYuHeroine hero) {
    final backdrop = YuYuYuAssets.backdropFor(hero);
    return WrappedThemeProfile(
      isPriPri: false,
      id: hero.id,
      name: hero.name,
      shortName: hero.shortName,
      groupLabel: hero.chapterGroup,
      chapterLabel: hero.chapterLabel,
      greeting: hero.cuteGreeting,
      motto: hero.clubTenet,
      accent: hero.accentColor,
      secondaryAccent: YuYuYuAssets.shinjuGold,
      secondaryAccentSoft: YuYuYuAssets.shinjuGoldSoft,
      bg: YuYuYuAssets.twilightBg,
      surface: YuYuYuAssets.twilightSurface,
      card: YuYuYuAssets.twilightCard,
      input: YuYuYuAssets.twilightInput,
      textPrimary: YuYuYuAssets.blossomTextPrimary,
      textSecondary: YuYuYuAssets.blossomTextSecondary,
      primaryAsset: hero.chibiAsset,
      secondaryCompanionAsset: hero.fairyAsset,
      backdropAsset: backdrop.assetPath,
      coverEyebrow: '🌸 PERSONAL ANILIST WRAPPED',
      titlePrefix: 'Mankai Wrapped',
      switcherButtonLabel: 'Heroes',
      switcherSheetTitle: '22 YuYuYu Hero Themes',
      personaButtonLabel: 'Switch Theme (22 YuYuYu Heroes)',
      udonEyebrow: 'UDON ENERGY & REWATCH LORE',
      personaHookPrefix: 'Your Hero Club spirit awakens',
      shareEmoji: '🌸',
      rankCardLabel: 'Hero Rank',
      fuelCardLabel: 'Udon',
      fuelEmoji: '🍜',
      fuelUnit: 'Bowls',
      fuelMarkdownLabel: 'Udon',
      vibeLabel: 'Club Vibe',
      clearanceLabel: 'Purification',
      footerLinePrefix: 'Mankai × AniList Wrapped',
    );
  }

  factory WrappedThemeProfile.fromPriPri(PriPriAgent agent) {
    return WrappedThemeProfile(
      isPriPri: true,
      id: agent.id,
      name: agent.name,
      shortName: agent.shortName,
      groupLabel: 'White Pigeon',
      chapterLabel: agent.roleTitle,
      greeting: agent.quote,
      motto: agent.classifiedNote,
      accent: agent.accentColor,
      secondaryAccent: PriPriAssets.antiqueBrass,
      secondaryAccentSoft: PriPriAssets.antiqueBrassSoft,
      bg: PriPriAssets.albionBg,
      surface: PriPriAssets.albionSurface,
      card: PriPriAssets.albionCard,
      input: PriPriAssets.albionInput,
      textPrimary: PriPriAssets.parchmentPrimary,
      textSecondary: PriPriAssets.parchmentSecondary,
      primaryAsset: agent.avatarAsset,
      secondaryCompanionAsset: null,
      backdropAsset: agent.heroBackdropAsset,
      coverEyebrow: '⚙️ ALBION CLASSIFIED WRAPPED',
      titlePrefix: 'Albion Wrapped',
      switcherButtonLabel: 'Agents',
      switcherSheetTitle: '5 White Pigeon Agents',
      personaButtonLabel: 'Switch Theme (5 White Pigeon Agents)',
      udonEyebrow: 'MISSION LOG & REWATCH LORE',
      personaHookPrefix: 'Your Albion agent dossier unlocks',
      shareEmoji: '⚙️',
      rankCardLabel: 'Agent Rank',
      fuelCardLabel: 'Black Tea',
      fuelEmoji: '☕',
      fuelUnit: 'Cups',
      fuelMarkdownLabel: 'Tea',
      vibeLabel: 'Team Vibe',
      clearanceLabel: 'Clearance',
      footerLinePrefix: 'Albion × AniList Wrapped',
    );
  }
}
