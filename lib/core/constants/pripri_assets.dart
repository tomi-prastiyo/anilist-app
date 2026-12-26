import 'package:flutter/material.dart';

enum PriPriParticleStyle {
  cBallOrb,
  whiteFeather,
  brassGear,
  camelliaLeaf,
}

/// Immutable profile describing one of the 5 Team White Pigeon agents
/// for the Princess Principal ("Albion Nocturne") theme.
@immutable
class PriPriAgent {
  final String id;
  final int characterId;
  final String name;
  final String shortName;
  final String roleTitle;
  final String caseFileCode;
  final String quote;
  final String classifiedNote;
  final Color accentColor;
  final String imageUrl;
  final String heroBackdropAsset;
  final String avatarAsset;
  final PriPriParticleStyle particleStyle;

  const PriPriAgent({
    required this.id,
    required this.characterId,
    required this.name,
    required this.shortName,
    required this.roleTitle,
    required this.caseFileCode,
    required this.quote,
    required this.classifiedNote,
    required this.accentColor,
    required this.imageUrl,
    required this.heroBackdropAsset,
    required this.avatarAsset,
    required this.particleStyle,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PriPriAgent && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Centralized palette tokens, AniList metadata, and offline assets for the
/// *Princess Principal* ("Albion Nocturne") theme.
class PriPriAssets {
  PriPriAssets._();

  static const int franchiseMediaId = 98505;

  // Albion Nocturne Surface Palette (Gaslamp Obsidian & Dossier Charcoal)
  static const Color albionBg = Color(0xFF0E0D11);
  static const Color albionSurface = Color(0xFF17151B);
  static const Color albionCard = Color(0xFF211E26);
  static const Color albionInput = Color(0xFF0A090D);
  static const Color albionBorder = Color(0xFF363038);

  // Victorian Brass Accent & Parchment Typography
  static const Color antiqueBrass = Color(0xFFD4AF61);
  static const Color antiqueBrassSoft = Color(0xFFE7CC8A);
  static const Color parchmentPrimary = Color(0xFFF6F1E7);
  static const Color parchmentSecondary = Color(0xFFC4B9A8);
  static const Color parchmentMuted = Color(0xFF8B8073);

  static const List<PriPriAgent> agents = [
    PriPriAgent(
      id: 'ange',
      characterId: 122800,
      name: 'Ange le Carré',
      shortName: 'Ange',
      roleTitle: 'C-Ball • Black Lizard',
      caseFileCode: 'CASE FILE • NO. 01',
      quote: '“I’m from the Black Lizard Planet.”',
      classifiedNote:
          'Classified: Master spy & C-Ball anti-gravity specialist.',
      accentColor: Color(0xFF38D9F5),
      imageUrl:
          'https://s4.anilist.co/file/anilistcdn/character/large/n122800-Dbz4d41FJbXg.jpg',
      heroBackdropAsset: 'assets/images/pripri/hero_ange.webp',
      avatarAsset: 'assets/images/pripri/avatar_ange.webp',
      particleStyle: PriPriParticleStyle.cBallOrb,
    ),
    PriPriAgent(
      id: 'princess',
      characterId: 122804,
      name: 'Princess',
      shortName: 'Princess',
      roleTitle: 'Crown Heir • Strategist',
      caseFileCode: 'CASE FILE • NO. 02',
      quote: '“Let us weave our wings together.”',
      classifiedNote: 'Classified: Fourth in line to the Albion throne.',
      accentColor: Color(0xFFE5C158),
      imageUrl:
          'https://s4.anilist.co/file/anilistcdn/character/large/b122804-KbEnlOi0tHUG.png',
      heroBackdropAsset: 'assets/images/pripri/hero_princess.webp',
      avatarAsset: 'assets/images/pripri/avatar_princess.webp',
      particleStyle: PriPriParticleStyle.whiteFeather,
    ),
    PriPriAgent(
      id: 'dorothy',
      characterId: 122803,
      name: 'Dorothy',
      shortName: 'Dorothy',
      roleTitle: 'Team Leader • Wheelwoman',
      caseFileCode: 'CASE FILE • NO. 03',
      quote: '“Care for a smooth escape drive?”',
      classifiedNote: 'Classified: Veteran disguise & getaway specialist.',
      accentColor: Color(0xFFE85D75),
      imageUrl:
          'https://s4.anilist.co/file/anilistcdn/character/large/n122803-x4DHc1yqhIbF.jpg',
      heroBackdropAsset: 'assets/images/pripri/hero_dorothy.webp',
      avatarAsset: 'assets/images/pripri/avatar_dorothy.webp',
      particleStyle: PriPriParticleStyle.brassGear,
    ),
    PriPriAgent(
      id: 'beatrice',
      characterId: 122801,
      name: 'Beatrice',
      shortName: 'Beatrice',
      roleTitle: 'Voice Mimic • Acoustic',
      caseFileCode: 'CASE FILE • NO. 04',
      quote: '“Voice check complete for Princess!”',
      classifiedNote:
          'Classified: Mechanical throat voice-mimicry device.',
      accentColor: Color(0xFFA78BFA),
      imageUrl:
          'https://s4.anilist.co/file/anilistcdn/character/large/b122801-k88wQ2FGnLoB.png',
      heroBackdropAsset: 'assets/images/pripri/hero_beatrice.webp',
      avatarAsset: 'assets/images/pripri/avatar_beatrice.webp',
      particleStyle: PriPriParticleStyle.brassGear,
    ),
    PriPriAgent(
      id: 'chise',
      characterId: 122802,
      name: 'Chise Toudou',
      shortName: 'Chise',
      roleTitle: 'Blade Attaché • Tsubaki',
      caseFileCode: 'CASE FILE • NO. 05',
      quote: '“Leave the close quarters to me.”',
      classifiedNote:
          'Classified: Exchange student & master swordswoman from Japan.',
      accentColor: Color(0xFFFB923C),
      imageUrl:
          'https://s4.anilist.co/file/anilistcdn/character/large/b122802-Wrnx1f3XtSOk.png',
      heroBackdropAsset: 'assets/images/pripri/hero_chise.webp',
      avatarAsset: 'assets/images/pripri/avatar_chise.webp',
      particleStyle: PriPriParticleStyle.camelliaLeaf,
    ),
  ];

  static PriPriAgent byId(String? id) {
    if (id == null || id.isEmpty) return agents.first;
    final lower = id.toLowerCase();
    for (final agent in agents) {
      if (agent.id == lower) return agent;
    }
    return agents.first;
  }

  /// Deterministic Wrapped partner matching based on a user's top genres.
  static PriPriAgent matchWrappedAgent({
    required List<String> topGenres,
    int rewatches = 0,
    int episodesWatched = 0,
  }) {
    for (final raw in topGenres) {
      final g = raw.trim().toLowerCase();
      if (const {'mystery', 'sci-fi', 'psychological', 'thriller'}.contains(g)) {
        return byId('ange');
      }
      if (const {'drama', 'fantasy', 'supernatural', 'historical'}.contains(g)) {
        return byId('princess');
      }
      if (const {'comedy', 'romance', 'ecchi'}.contains(g)) {
        return byId('dorothy');
      }
      if (const {'music', 'slice of life', 'mahou shoujo'}.contains(g)) {
        return byId('beatrice');
      }
      if (const {'action', 'adventure', 'sports', 'mecha'}.contains(g)) {
        return byId('chise');
      }
    }
    return agents[(episodesWatched + rewatches).abs() % agents.length];
  }
}
