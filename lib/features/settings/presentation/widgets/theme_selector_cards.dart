import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../../shared/widgets/tactile_scale.dart';

/// Shared showcase card used by YuYuYu Mankai and Princess Principal anime themes.
class AnimeThemeShowcaseCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final Color accent;
  final Color scrimBase;
  final Color scrimMid;
  final String backdropAsset;
  final Alignment backdropAlignment;
  final Widget avatar;
  final VoidCallback onTap;

  const AnimeThemeShowcaseCard({
    super.key,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.scrimBase,
    required this.scrimMid,
    required this.backdropAsset,
    this.backdropAlignment = Alignment.center,
    required this.avatar,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactileScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 78,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : context.appBorder,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MankaiBackdropImage(
              assetPath: backdropAsset,
              alignment: backdropAlignment,
              cacheWidth: 640,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    scrimBase.withValues(alpha: 0.92),
                    scrimMid.withValues(alpha: 0.78),
                    scrimBase.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: accent, width: 2),
                    ),
                    child: ClipOval(child: avatar),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            color: selected ? accent : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent
                          : Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      selected ? 'Active' : 'Apply',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? AppColors.foregroundOn(accent)
                            : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Showcase card enabling the YuYuYu Mankai anime theme with the active heroine.
class YuYuYuThemeCard extends ConsumerWidget {
  final bool selected;
  final YuYuYuHeroine heroine;

  const YuYuYuThemeCard({
    super.key,
    required this.selected,
    required this.heroine,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backdrop = YuYuYuAssets.backdropFor(heroine);
    return AnimeThemeShowcaseCard(
      selected: selected,
      title: 'YuYuYu Mankai',
      subtitle: '${heroine.name} • ${heroine.flowerMotif}',
      accent: heroine.accentColor,
      scrimBase: YuYuYuAssets.twilightBg,
      scrimMid: YuYuYuAssets.twilightSurface,
      backdropAsset: backdrop.assetPath,
      backdropAlignment: backdrop.alignment,
      avatar: AppNetworkImage(
        imageUrl: heroine.imageUrl,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(themeModeProvider.notifier).setThemeMode(AppThemeMode.yuyuyu);
      },
    );
  }
}

/// Showcase card enabling the Princess Principal ("Albion Nocturne") theme.
class PriPriThemeCard extends ConsumerWidget {
  final bool selected;
  final PriPriAgent agent;

  const PriPriThemeCard({
    super.key,
    required this.selected,
    required this.agent,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimeThemeShowcaseCard(
      selected: selected,
      title: 'Princess Principal',
      subtitle:
          '${agent.shortName} • ${agent.roleTitle.split('•').first.trim()}',
      accent: agent.accentColor,
      scrimBase: PriPriAssets.albionBg,
      scrimMid: PriPriAssets.albionSurface,
      backdropAsset: agent.heroBackdropAsset,
      backdropAlignment: const Alignment(0.18, -0.42),
      avatar: Container(
        width: 44,
        height: 44,
        color: PriPriAssets.albionCard,
        child: Image.asset(
          agent.avatarAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          cacheWidth: 128,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.person_rounded,
            color: agent.accentColor,
            size: 22,
          ),
        ),
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        ref
            .read(themeModeProvider.notifier)
            .setThemeMode(AppThemeMode.princessPrincipal);
      },
    );
  }
}

/// Showcase card enabling the Madoka☆Magica Walpurgis ("Kaiten Eclipse Noir") theme.
class MadokaThemeCard extends ConsumerWidget {
  final bool selected;
  final MadokaCharacter character;

  const MadokaThemeCard({
    super.key,
    required this.selected,
    required this.character,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimeThemeShowcaseCard(
      selected: selected,
      title: 'Madoka☆Magica',
      subtitle:
          '${character.shortName} • ${character.roleTitle.split('•').first.trim()}',
      accent: character.accentColor,
      scrimBase: MadokaAssets.kaitenBg,
      scrimMid: MadokaAssets.kaitenSurface,
      backdropAsset: character.heroBackdropAsset,
      backdropAlignment: const Alignment(0.18, -0.40),
      avatar: Container(
        width: 44,
        height: 44,
        color: MadokaAssets.kaitenCard,
        child: Image.asset(
          character.avatarAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          cacheWidth: 128,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.person_rounded,
            color: character.accentColor,
            size: 22,
          ),
        ),
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(themeModeProvider.notifier).setThemeMode(AppThemeMode.madoka);
      },
    );
  }
}

/// Option card for System / Light / Dark appearance modes.
class ModernThemeCard extends ConsumerWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final AppThemeMode mode;
  final bool selected;

  const ModernThemeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.mode,
    required this.selected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAccent = context.appAccent;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(themeModeProvider.notifier).setThemeMode(mode);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? activeAccent.withValues(alpha: 0.12)
              : context.appInputSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? activeAccent : context.appBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected ? activeAccent : context.appTextSecondary,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12.5,
                color: selected ? activeAccent : context.appTextPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: selected
                    ? activeAccent.withValues(alpha: 0.85)
                    : context.appTextMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Minimalist controls for subtle YuYuYu visual layers (Hero Form only).
class YuYuYuVisualSettingsPanel extends ConsumerWidget {
  const YuYuYuVisualSettingsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(yuyuyuVisualSettingsProvider);
    final notifier = ref.read(yuyuyuVisualSettingsProvider.notifier);
    final accent = context.appAccent;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appInputSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Visual Style',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: context.appTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            key: const ValueKey('yuyuyu_toggle_petals'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeTrackColor: accent,
            title: Text(
              context.isPrincessPrincipal
                  ? 'Subtle Atmosphere'
                  : (context.isMadoka
                      ? 'Subtle Labyrinth Motifs'
                      : 'Subtle Petals'),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              context.isPrincessPrincipal
                  ? 'Slow agent-specific Victorian & C-Ball motifs'
                  : (context.isMadoka
                      ? 'Slow Soul Gem shards, feathers & baroque stars'
                      : 'Slow heroine-specific floral petals'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: context.appTextSecondary),
            ),
            value: settings.subtlePetals,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              notifier.setSubtlePetals(val);
            },
          ),
          SwitchListTile.adaptive(
            key: const ValueKey('yuyuyu_toggle_wallpaper'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeTrackColor: accent,
            title: const Text(
              'Soft Ambient Wallpaper',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Centered official art behind cards',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: context.appTextSecondary),
            ),
            value: settings.ambientWallpaper,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              notifier.setAmbientWallpaper(val);
            },
          ),
        ],
      ),
    );
  }
}
