import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/madoka_assets.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import 'wrapped_models.dart';

/// Unified DRY theme adapter powering all Mankai Wrapped slides, Bento Poster,
/// switcher sheet, and Post-to-AniList export across YuYuYu, Princess Principal,
/// and Madoka☆Magica: Walpurgis no Kaiten.
@immutable
class WrappedThemeProfile {
  final AnimeThemeStyle style;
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
  final String filePrefix;
  final String switcherButtonLabel;
  final String switcherSheetTitle;
  final String personaButtonLabel;
  final String partnerLabelPrefix;
  final String udonEyebrow;
  final String udonHeadline;
  final String udonFlavorText;
  final String flightRouteLabel;
  final String flightRouteSubLabel;
  final String socialEyebrow;
  final String personaEyebrow;
  final String personaHookPrefix;
  final String shareEmoji;
  final String rankCardLabel;
  final String rankCardSubLabel;
  final String fuelCardLabel;
  final String fuelCardLongLabel;
  final String fuelCardSubLabel;
  final String fuelEmoji;
  final String fuelUnit;
  final String fuelMarkdownLabel;
  final String vibeLabel;
  final String clearanceLabel;
  final String footerLinePrefix;

  bool get isPriPri => style == AnimeThemeStyle.princessPrincipal;
  bool get isMadoka => style == AnimeThemeStyle.madoka;
  bool get usesCircularAvatar => style != AnimeThemeStyle.yuyuyu;

  const WrappedThemeProfile({
    required this.style,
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
    required this.filePrefix,
    required this.switcherButtonLabel,
    required this.switcherSheetTitle,
    required this.personaButtonLabel,
    required this.partnerLabelPrefix,
    required this.udonEyebrow,
    required this.udonHeadline,
    required this.udonFlavorText,
    required this.flightRouteLabel,
    required this.flightRouteSubLabel,
    required this.socialEyebrow,
    required this.personaEyebrow,
    required this.personaHookPrefix,
    required this.shareEmoji,
    required this.rankCardLabel,
    required this.rankCardSubLabel,
    required this.fuelCardLabel,
    required this.fuelCardLongLabel,
    required this.fuelCardSubLabel,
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

  static const Map<String, String> _walpurgisPersonaTitles = {
    'homura': 'Time-Loop Devotee',
    'madoka': 'Wish-Keeper of Hope',
    'sayaka': 'Orchestral Blade',
    'kyoko': 'Crimson Stage Rebel',
    'mami': 'Golden Curtain Veteran',
    'nagisa': 'Encore Herald',
    'chouka': 'Mirror-Glass Observer',
    'selema': 'Eclipse Interlude Envoy',
    'wasu': 'Walpurgis Veil Enigmatist',
    'hinata': 'Labyrinth Archivist',
    'itsuki': 'Quiet Act Reader',
    'sonoko': 'Walpurgis Loyalty Keeper',
    'chikage': 'Shattered Shard Striker',
    'suzume': 'Mitakihara Gatekeeper',
    'yumiko': 'Baroque Salon Critic',
    'karin': 'Soul Gem Perfectionist',
    'sumi': 'Timeless Starlight Aim',
    'shizuku': 'Curtain-Call Cinephile',
    'aya': 'Backstage Chronicler',
    'utano': 'Endless Encore Runner',
    'mito': 'Steady Stage Companion',
    'takashima': 'First-Act Vanguard',
    'mebuki': 'Stage Director’s Eye',
    'gin': 'Defiant Duet Duelist',
    'tamako': 'Golden Ribbon Guardian',
    'anzu': 'Subtext Decoder',
    'fuu': 'Parlor Intermission Host',
    'wakaba': 'Overture Stormbreaker',
    'mimori': 'Eclipse Tactician',
    'yuuna': 'Radiant Wish Chronicler',
    'akamine': 'Prologue Explorer',
  };

  static const Map<String, String> _walpurgisPersonaQuotes = {
    'homura': 'Repeats cherished moments tirelessly until every ending shines right.',
    'madoka': 'Carries bright compassion through even the heaviest theatrical arcs.',
    'sayaka': 'Follows every soaring crescendo with fearless heart and conviction.',
    'kyoko': 'Refuses to waste a single great episode or hard-won favorite.',
    'mami': 'Finishes every seasonal act with poised elegance and golden flair.',
    'nagisa': 'Brings playful energy and sweet dessert cravings to every encore!',
    'chouka': 'Reads faint clues between mirrored scenes with cool precision.',
    'selema': 'Treasures quiet transitions suspended between two dramatic acts.',
    'wasu': 'Steps between rewritten memories with an uncanny smile beneath the eclipse.',
    'hinata': 'Guards prized manga volumes like rare relics inside a glass archive.',
    'itsuki': 'Prefers savoring stories chapter by chapter under calm velvet light.',
    'sonoko': 'Revisits beloved stages until every single line is known by heart!',
    'chikage': 'Slices sharply through dull scripts and drops anything uninspired.',
    'suzume': 'Keeps the watchlist ordered before stepping onto the next act.',
    'yumiko': 'Defends bold personal ratings even against the loudest crowd chorus.',
    'karin': 'Demands radiant clarity from every series—only top marks pass!',
    'sumi': 'Reaches back for enduring classics that gleam across every era.',
    'shizuku': 'Chases sweeping theatrical movies with unerring instinct.',
    'aya': 'Leaves thoughtful impressions that keep fellow fans talking all season.',
    'utano': 'Holds an unstoppable year-long rhythm of finished stories!',
    'mito': 'Shows up quietly day after day without ever dropping a curtain.',
    'takashima': 'Powers through sweeping episode marathons with relentless resolve!',
    'mebuki': 'Steers sprawling watchlists straight to their final curtain call!',
    'gin': 'Throws into thrilling clashes and celebrates every proud comeback!',
    'tamako': 'Protects variety across genres with steady theatrical poise!',
    'anzu': 'Traces hidden symbolism tucked behind every baroque frame.',
    'fuu': 'Turns busy weeks into calm parlor breaks filled with warm pastries.',
    'wakaba': 'Leads every premiere night with fiery momentum and bold taste!',
    'mimori': 'Balances stark tragedy with measured, strategic judgment.',
    'yuuna': 'Champions vibrant wishes, heartfelt bonds, and luminous finales!',
    'akamine': 'Always curious to uncover the next mysterious prologue on stage!',
  };

  Color get onAccent => AppColors.foregroundOn(accent);
  Color get onSecondary => AppColors.foregroundOn(secondaryAccent);

  String resolvePersonaTitle(WrappedSummary summary) {
    if (isPriPri) {
      return _albionPersonaTitles[summary.matchedHeroId] ??
          'Albion Dossier Operative';
    }
    if (isMadoka) {
      return _walpurgisPersonaTitles[summary.matchedHeroId] ??
          'Walpurgis Stage Keeper';
    }
    return summary.personaTitle;
  }

  String resolvePersonaQuote(WrappedSummary summary) {
    if (isPriPri) {
      return _albionPersonaQuotes[summary.matchedHeroId] ??
          'Keeps every watched file neatly cataloged inside Team White Pigeon.';
    }
    if (isMadoka) {
      return _walpurgisPersonaQuotes[summary.matchedHeroId] ??
          'Carries every cherished story safely beneath the eclipse curtain.';
    }
    return summary.personaQuote;
  }

  String resolveSociabilityLabel(WrappedSummary summary) {
    if (isPriPri) {
      return switch (summary.sociabilityLabel) {
        'Hero Club Idol' => 'Albion Luminary',
        'Club Regular' => 'Team Regular',
        'Warm Ally' => 'Trusted Ally',
        _ => summary.sociabilityLabel,
      };
    }
    if (isMadoka) {
      return switch (summary.sociabilityLabel) {
        'Hero Club Idol' => 'Mitakihara Star',
        'Club Regular' => 'Stage Regular',
        'Warm Ally' => 'Soul Ally',
        _ => summary.sociabilityLabel,
      };
    }
    return summary.sociabilityLabel;
  }

  String resolvePurificationLabel(WrappedSummary summary) {
    if (isPriPri) {
      return switch (summary.purificationLabel) {
        'Pure Blossom 🌸' => 'Top Secret Clean ⚙️',
        'Innocent ✨' => 'Clear Record ✨',
        'Cheeky Hero 👀' => 'Under Surveillance 👀',
        'Wild Jukai 🔥' => 'Classified Red 🔥',
        _ => summary.purificationLabel,
      };
    }
    if (isMadoka) {
      return switch (summary.purificationLabel) {
        'Pure Blossom 🌸' => 'Clear Soul Gem 💎',
        'Innocent ✨' => 'Radiant Gem ✨',
        'Cheeky Hero 👀' => 'Cloudy Gem 👀',
        'Wild Jukai 🔥' => 'Labyrinth Witch 🔥',
        _ => summary.purificationLabel,
      };
    }
    return summary.purificationLabel;
  }

  String resolveRpgStatLabel(String label) {
    if (label == 'Udon Stamina') {
      if (isPriPri) return 'Tea Stamina';
      if (isMadoka) return 'Soul Stamina';
    }
    return label;
  }

  factory WrappedThemeProfile.fromYuYuYu(YuYuYuHeroine hero) {
    final backdrop = YuYuYuAssets.backdropFor(hero);
    return WrappedThemeProfile(
      style: AnimeThemeStyle.yuyuyu,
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
      filePrefix: 'Mankai_Wrapped',
      switcherButtonLabel: 'Heroes',
      switcherSheetTitle: '22 YuYuYu Hero Themes',
      personaButtonLabel: 'Switch Theme (22 YuYuYu Heroes)',
      partnerLabelPrefix: 'Partner Theme',
      udonEyebrow: 'UDON ENERGY & REWATCH LORE',
      udonHeadline: 'Your Marathon in Hero Units',
      udonFlavorText: 'Equivalent bowls of Sanshu Sanuki Udon cooked!',
      flightRouteLabel: 'Tokyo–Osaka',
      flightRouteSubLabel: 'Flights Worth ✈️',
      socialEyebrow: 'HERO CLUB SOCIAL PULSE',
      personaEyebrow: 'HERO CLUB PERSONA • 22 CHARACTERS',
      personaHookPrefix: 'Your Hero Club spirit awakens',
      shareEmoji: '🌸',
      rankCardLabel: 'Hero Rank',
      rankCardSubLabel: 'Mankai Grade',
      fuelCardLabel: 'Udon',
      fuelCardLongLabel: 'Udon Energy',
      fuelCardSubLabel: 'Sanuki Bowls',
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
      style: AnimeThemeStyle.princessPrincipal,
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
      filePrefix: 'Albion_Wrapped',
      switcherButtonLabel: 'Agents',
      switcherSheetTitle: '5 White Pigeon Agents',
      personaButtonLabel: 'Switch Theme (5 White Pigeon Agents)',
      partnerLabelPrefix: 'Agent Partner',
      udonEyebrow: 'MISSION LOG & REWATCH LORE',
      udonHeadline: 'Your Marathon in Tea & Ops',
      udonFlavorText:
          'Equivalent cups of Albion black tea brewed on stakeouts!',
      flightRouteLabel: 'London–Paris',
      flightRouteSubLabel: 'Flights Worth ✈️',
      socialEyebrow: 'WHITE PIGEON SOCIAL PULSE',
      personaEyebrow: 'WHITE PIGEON DOSSIER • 5 AGENTS',
      personaHookPrefix: 'Your Albion agent dossier unlocks',
      shareEmoji: '⚙️',
      rankCardLabel: 'Agent Rank',
      rankCardSubLabel: 'White Pigeon',
      fuelCardLabel: 'Black Tea',
      fuelCardLongLabel: 'Black Tea',
      fuelCardSubLabel: 'Brewed Cups',
      fuelEmoji: '☕',
      fuelUnit: 'Cups',
      fuelMarkdownLabel: 'Tea',
      vibeLabel: 'Team Vibe',
      clearanceLabel: 'Clearance',
      footerLinePrefix: 'Albion × AniList Wrapped',
    );
  }

  factory WrappedThemeProfile.fromMadoka(MadokaCharacter character) {
    final count = MadokaAssets.characters.length;
    return WrappedThemeProfile(
      style: AnimeThemeStyle.madoka,
      id: character.id,
      name: character.name,
      shortName: character.shortName,
      groupLabel: 'Walpurgis Stage',
      chapterLabel: character.roleTitle,
      greeting: character.quote,
      motto: character.soulGemNote,
      accent: character.accentColor,
      secondaryAccent: MadokaAssets.baroqueGold,
      secondaryAccentSoft: MadokaAssets.baroqueGoldSoft,
      bg: MadokaAssets.kaitenBg,
      surface: MadokaAssets.kaitenSurface,
      card: MadokaAssets.kaitenCard,
      input: MadokaAssets.kaitenInput,
      textPrimary: MadokaAssets.velvetPrimary,
      textSecondary: MadokaAssets.velvetSecondary,
      primaryAsset: character.avatarAsset,
      secondaryCompanionAsset: null,
      backdropAsset: character.heroBackdropAsset,
      coverEyebrow: '💎 WALPURGIS STAGE WRAPPED',
      titlePrefix: 'Walpurgis Wrapped',
      filePrefix: 'Walpurgis_Wrapped',
      switcherButtonLabel: 'Cast',
      switcherSheetTitle: '$count Walpurgis Cast Themes',
      personaButtonLabel: 'Switch Theme ($count Walpurgis Characters)',
      partnerLabelPrefix: 'Stage Partner',
      udonEyebrow: 'PARLOR LOG & REWATCH LORE',
      udonHeadline: 'Your Marathon in Tea & Cake',
      udonFlavorText:
          'Equivalent Mitakihara tea & cake sets shared before curtain call!',
      flightRouteLabel: 'Mitakihara Loops',
      flightRouteSubLabel: 'Time Loops Worth ⏳',
      socialEyebrow: 'MITAKIHARA SOCIAL PULSE',
      personaEyebrow: 'WALPURGIS STAGE • $count CHARACTERS',
      personaHookPrefix: 'Your Soul Gem resonates',
      shareEmoji: '💎',
      rankCardLabel: 'Stage Rank',
      rankCardSubLabel: 'Walpurgis Grade',
      fuelCardLabel: 'Tea & Cake',
      fuelCardLongLabel: 'Tea & Cake',
      fuelCardSubLabel: 'Mitakihara Sets',
      fuelEmoji: '🍰',
      fuelUnit: 'Sets',
      fuelMarkdownLabel: 'Tea & Cake',
      vibeLabel: 'Stage Vibe',
      clearanceLabel: 'Soul Clarity',
      footerLinePrefix: 'Walpurgis × AniList Wrapped',
    );
  }
}
