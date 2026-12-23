import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/mankai_cute_companion.dart';
import '../../../../shared/widgets/tactile_scale.dart';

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
    final accent = heroine.accentColor;
    return TactileScale(
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(themeModeProvider.notifier).setThemeMode(AppThemeMode.yuyuyu);
      },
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
            const AppNetworkImage(
              imageUrl: YuYuYuAssets.bannerUrl,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.zero,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    YuYuYuAssets.twilightBg.withValues(alpha: 0.92),
                    YuYuYuAssets.twilightSurface.withValues(alpha: 0.78),
                    YuYuYuAssets.twilightBg.withValues(alpha: 0.55),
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
                    child: ClipOval(
                      child: AppNetworkImage(
                        imageUrl: heroine.imageUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.35),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'YuYuYu • Mankai',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  color: selected ? accent : Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(
                              Icons.local_florist_rounded,
                              size: 13.5,
                              color: accent,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${heroine.name} • ${heroine.chapterGroup}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  MankaiFloatingMascot(
                    assetPath: heroine.fairyAsset,
                    accentColor: accent,
                    size: 34,
                    interactive: false,
                    showGlow: false,
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color:
                          selected ? accent : Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      selected ? 'Active' : 'Apply',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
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
