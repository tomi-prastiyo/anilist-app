import 'package:flutter/material.dart';

enum MadokaParticleStyle {
  soulGemShard,
  blackFeather,
  crimsonRibbon,
  baroqueStar,
}

/// Immutable profile describing one of the 9 characters
/// for the *Mahou Shoujo Madoka☆Magica: Walpurgis no Kaiten* theme.
@immutable
class MadokaCharacter {
  final String id;
  final int characterId;
  final String name;
  final String shortName;
  final String roleTitle;
  final String stageCode;
  final String quote;
  final String soulGemNote;
  final Color accentColor;
  final String heroBackdropAsset;
  final String avatarAsset;
  final String ambientWallpaperAsset;
  final MadokaParticleStyle particleStyle;

  const MadokaCharacter({
    required this.id,
    required this.characterId,
    required this.name,
    required this.shortName,
    required this.roleTitle,
    required this.stageCode,
    required this.quote,
    required this.soulGemNote,
    required this.accentColor,
    required this.heroBackdropAsset,
    required this.avatarAsset,
    required this.ambientWallpaperAsset,
    required this.particleStyle,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is MadokaCharacter && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Centralized palette tokens, AniList metadata, and offline V3 assets for the
/// *Mahou Shoujo Madoka☆Magica: Walpurgis no Kaiten* ("Kaiten Eclipse Noir") theme.
class MadokaAssets {
  MadokaAssets._();

  static const int franchiseMediaId = 133007;

  // Gaya B — Kaiten Eclipse Noir Surface Palette
  static const Color kaitenBg = Color(0xFF08080C);
  static const Color kaitenSurface = Color(0xFF111118);
  static const Color kaitenCard = Color(0xFF181822);
  static const Color kaitenInput = Color(0xFF050508);
  static const Color kaitenBorder = Color(0xFF2B2838);

  // Baroque Gold Accent & Velvet Typography
  static const Color baroqueGold = Color(0xFFC9A84C);
  static const Color baroqueGoldSoft = Color(0xFFE6CC7E);
  static const Color velvetPrimary = Color(0xFFF4F1FA);
  static const Color velvetSecondary = Color(0xFFBDB6CE);
  static const Color velvetMuted = Color(0xFF7D7690);

  /// 9 characters (Homura Akemi default).
  /// Modular list so additional characters can be appended cleanly later.
  static const List<MadokaCharacter> characters = [
    MadokaCharacter(
      id: 'homura',
      characterId: 38005,
      name: 'Homura Akemi',
      shortName: 'Homura',
      roleTitle: 'Time Weaver • Akuma',
      stageCode: 'ACT I • WALPURGIS',
      quote: '“I will keep repeating this until I protect her smile.”',
      soulGemNote: 'Soul Gem: Amethyst diamond veiled beneath dark feathers.',
      accentColor: Color(0xFFA855F7),
      heroBackdropAsset: 'assets/images/madoka/hero_homura.webp',
      avatarAsset: 'assets/images/madoka/avatar_homura.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_homura.webp',
      particleStyle: MadokaParticleStyle.blackFeather,
    ),
    MadokaCharacter(
      id: 'madoka',
      characterId: 37832,
      name: 'Madoka Kaname',
      shortName: 'Madoka',
      roleTitle: 'Law of Cycles • Hope',
      stageCode: 'ACT II • PROMISE',
      quote: '“If someone tells me it’s wrong to hope, I’ll say they’re wrong.”',
      soulGemNote: 'Soul Gem: Rose-quartz bloom gleaming across shattered glass.',
      accentColor: Color(0xFFF472B6),
      heroBackdropAsset: 'assets/images/madoka/hero_madoka.webp',
      avatarAsset: 'assets/images/madoka/avatar_madoka.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_madoka.webp',
      particleStyle: MadokaParticleStyle.crimsonRibbon,
    ),
    MadokaCharacter(
      id: 'sayaka',
      characterId: 38395,
      name: 'Sayaka Miki',
      shortName: 'Sayaka',
      roleTitle: 'Blade of Justice • Overture',
      stageCode: 'ACT III • OVERTURE',
      quote: '“There’s nothing left to regret on this stage.”',
      soulGemNote: 'Soul Gem: Sapphire prism echoing like an orchestral chord.',
      accentColor: Color(0xFF38BDF8),
      heroBackdropAsset: 'assets/images/madoka/hero_sayaka.webp',
      avatarAsset: 'assets/images/madoka/avatar_sayaka.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_sayaka.webp',
      particleStyle: MadokaParticleStyle.soulGemShard,
    ),
    MadokaCharacter(
      id: 'kyoko',
      characterId: 40006,
      name: 'Kyouko Sakura',
      shortName: 'Kyouko',
      roleTitle: 'Crimson Spear • Defiant',
      stageCode: 'ACT IV • DEFIANCE',
      quote: '“Don’t waste a miracle you fought so hard to earn.”',
      soulGemNote: 'Soul Gem: Scarlet ember burning steady against the curtain.',
      accentColor: Color(0xFFEF4444),
      heroBackdropAsset: 'assets/images/madoka/hero_kyoko.webp',
      avatarAsset: 'assets/images/madoka/avatar_kyoko.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_kyoko.webp',
      particleStyle: MadokaParticleStyle.crimsonRibbon,
    ),
    MadokaCharacter(
      id: 'mami',
      characterId: 38194,
      name: 'Mami Tomoe',
      shortName: 'Mami',
      roleTitle: 'Golden Ribbon • Veteran',
      stageCode: 'ACT V • TIRO FINALE',
      quote: '“I’m not afraid of anything anymore on this stage.”',
      soulGemNote: 'Soul Gem: Warm citrine crest woven with golden musket silk.',
      accentColor: Color(0xFFFBBF24),
      heroBackdropAsset: 'assets/images/madoka/hero_mami.webp',
      avatarAsset: 'assets/images/madoka/avatar_mami.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_mami.webp',
      particleStyle: MadokaParticleStyle.baroqueStar,
    ),
    MadokaCharacter(
      id: 'nagisa',
      characterId: 87785,
      name: 'Nagisa Momoe',
      shortName: 'Nagisa',
      roleTitle: 'Trumpet Herald • Encore',
      stageCode: 'ACT VI • ENCORE',
      quote: '“Save a slice of cheesecake for the final curtain!”',
      soulGemNote: 'Soul Gem: Amber chime dancing between brass fanfare notes.',
      accentColor: Color(0xFFFB923C),
      heroBackdropAsset: 'assets/images/madoka/hero_nagisa.webp',
      avatarAsset: 'assets/images/madoka/avatar_nagisa.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_nagisa.webp',
      particleStyle: MadokaParticleStyle.baroqueStar,
    ),
    MadokaCharacter(
      id: 'chouka',
      characterId: 402767,
      name: 'Chouka Shi',
      shortName: 'Chouka',
      roleTitle: 'New Prologue • Observer',
      stageCode: 'ACT VII • PROLOGUE',
      quote: '“Every mirror reflects a turning gear we haven’t seen yet.”',
      soulGemNote: 'Soul Gem: Emerald lens catching faint reflections of Mitakihara.',
      accentColor: Color(0xFF4ADE80),
      heroBackdropAsset: 'assets/images/madoka/hero_chouka.webp',
      avatarAsset: 'assets/images/madoka/avatar_chouka.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_chouka.webp',
      particleStyle: MadokaParticleStyle.soulGemShard,
    ),
    MadokaCharacter(
      id: 'selema',
      characterId: 402765,
      name: 'Selema Terez',
      shortName: 'Selema',
      roleTitle: 'New Interlude • Envoy',
      stageCode: 'ACT VIII • INTERLUDE',
      quote: '“Between scenes, listen closely to what the stage remembers.”',
      soulGemNote: 'Soul Gem: Topaz starlight poised beneath the eclipse arc.',
      accentColor: Color(0xFFF59E0B),
      heroBackdropAsset: 'assets/images/madoka/hero_selema.webp',
      avatarAsset: 'assets/images/madoka/avatar_selema.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_selema.webp',
      particleStyle: MadokaParticleStyle.baroqueStar,
    ),
    MadokaCharacter(
      id: 'wasu',
      characterId: 42361,
      name: 'Wasu',
      shortName: 'Wasu',
      roleTitle: 'Nameless Senior • Walpurgis',
      stageCode: 'ACT IX • WALPURGIS',
      quote: '“Welcome back—the stage remembers every name we left behind.”',
      soulGemNote:
          'Soul Gem: Imperial plum prism echoing beneath the Walpurgis veil.',
      accentColor: Color(0xFFD946EF),
      heroBackdropAsset: 'assets/images/madoka/hero_wasu.webp',
      avatarAsset: 'assets/images/madoka/avatar_wasu.webp',
      ambientWallpaperAsset: 'assets/images/madoka/ambient_wasu.webp',
      particleStyle: MadokaParticleStyle.soulGemShard,
    ),
  ];

  static const Map<String, String> _aliases = {
    'kyouko': 'kyoko',
    'choka': 'chouka',
    'seluma': 'selema',
    'wazu': 'wasu',
    'walpurgis': 'wasu',
  };

  static MadokaCharacter byId(String? id) {
    if (id == null || id.isEmpty) return characters.first;
    final lower = id.trim().toLowerCase();
    final canonical = _aliases[lower] ?? lower;
    for (final character in characters) {
      if (character.id == canonical) return character;
    }
    return characters.first;
  }

  /// Deterministic Wrapped partner matching based on a user's top genres.
  static MadokaCharacter matchWrappedCharacter({
    required List<String> topGenres,
    int rewatches = 0,
    int episodesWatched = 0,
  }) {
    for (final raw in topGenres) {
      final g = raw.trim().toLowerCase();
      if (const {'psychological', 'sci-fi'}.contains(g)) {
        return byId('homura');
      }
      if (const {'horror', 'thriller'}.contains(g)) {
        return byId('wasu');
      }
      if (const {'mahou shoujo', 'fantasy'}.contains(g)) {
        return byId('madoka');
      }
      if (const {'music', 'drama'}.contains(g)) {
        return byId('sayaka');
      }
      if (const {'action', 'adventure', 'sports'}.contains(g)) {
        return byId('kyoko');
      }
      if (const {'slice of life', 'historical'}.contains(g)) {
        return byId('mami');
      }
      if (const {'comedy', 'ecchi'}.contains(g)) {
        return byId('nagisa');
      }
      if (const {'mystery', 'mecha'}.contains(g)) {
        return byId('chouka');
      }
      if (const {'romance', 'supernatural'}.contains(g)) {
        return byId('selema');
      }
    }
    return characters[(episodesWatched + rewatches).abs() % characters.length];
  }
}
