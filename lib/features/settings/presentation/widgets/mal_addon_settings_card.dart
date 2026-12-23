import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../mal_addon/presentation/mal_addon_controller.dart';
import '../../../mal_addon/presentation/mal_addon_settings_screen.dart';

/// Settings card linking to the optional MyAnimeList add-on screen.
class MalAddonSettingsCard extends ConsumerWidget {
  final Color cardBg;
  final Color cardBorder;
  final Color textSecondary;
  final bool isDark;

  const MalAddonSettingsCard({
    super.key,
    required this.cardBg,
    required this.cardBorder,
    required this.textSecondary,
    required this.isDark,
  });

  static const Color _malBlue = Color(0xFF2E51A2);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final malState = ref.watch(malAddonControllerProvider);
    final badgeText = malState.settingsBadgeText;
    final badgeColor = !malState.enabled
        ? textSecondary
        : (!malState.isConnected
            ? _malBlue
            : (malState.pendingQueue.isNotEmpty
                ? AppColors.scoreMedium
                : AppColors.scoreHigh));

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('settings_mal_addon_tile'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          AppPageRoute(page: const MalAddonSettingsScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _malBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _malBlue.withValues(alpha: 0.36)),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'MAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: _malBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MyAnimeList',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      malState.enabled
                          ? (malState.isConnected
                              ? 'Mirroring AniList updates to MAL'
                              : 'Enabled — tap to connect MAL account')
                          : 'Optional add-on • mirror updates to MAL',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.34)),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 20, color: textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
