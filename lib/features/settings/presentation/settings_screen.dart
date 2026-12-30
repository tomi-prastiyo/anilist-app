import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/madoka_assets.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/services/app_info_service.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/image/app_avatar.dart';
import '../../../shared/widgets/mankai_confirm_dialog.dart';
import '../../../shared/widgets/mankai_motifs.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_list/data/media_list_cache_service.dart';
import '../../notifications/presentation/notification_settings_provider.dart';
import 'widgets/backup_restore_card.dart';
import 'widgets/mal_addon_settings_card.dart';
import 'widgets/notifications_settings_card.dart';
import 'widgets/theme_selector_cards.dart';
import 'widgets/update_checker_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _cacheSizeText = 'Calculating...';
  String _selectedHeroChapter = 'All';

  @override
  void initState() {
    super.initState();
    _calculateCacheSize();
  }

  Future<void> _calculateCacheSize() async {
    int totalBytes = PaintingBinding.instance.imageCache.currentSizeBytes;
    try {
      final cacheDir = Directory('${Directory.systemTemp.path}/libCachedImageData');
      if (await cacheDir.exists()) {
        await for (final entity in cacheDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            totalBytes += await entity.length();
          }
        }
      }
    } catch (_) {}
    totalBytes += await ref.read(mediaListCacheServiceProvider).getCacheSizeBytes();

    if (mounted) {
      final mb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
      setState(() => _cacheSizeText = '$mb MB');
    }
  }

  Future<void> _clearCache() async {
    HapticFeedback.mediumImpact();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    try {
      final cacheDir = Directory('${Directory.systemTemp.path}/libCachedImageData');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
      }
    } catch (_) {}
    await ref.read(mediaListCacheServiceProvider).clearAll();
    await _calculateCacheSize();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Image and offline list cache cleared!'),
          ],
        ),
        backgroundColor: AppColors.scoreHigh,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _showLogoutDialog() async {
    final confirmed = await showMankaiConfirmDialog(
      context: context,
      title: 'Log Out',
      message:
          'Are you sure you want to log out of AniList? Your offline data and preferences will be preserved.',
      confirmLabel: 'Log Out',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    Navigator.of(context).pop(); // Back to main shell
    ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final activeHeroine = ref.watch(yuyuyuHeroineProvider);
    final activePripriAgent = ref.watch(pripriAgentProvider);
    final activeMadokaChar = ref.watch(madokaCharacterProvider);
    final includeAdult = ref.watch(adultContentProvider);
    final titleLanguage = ref.watch(titleLanguageProvider);
    final notifSettings = ref.watch(notificationSettingsProvider);
    final appVersion = ref.watch(appVersionProvider).valueOrNull ??
        ApiConstants.appVersionFallback;
    final isAuthenticated = auth is Authenticated;
    final user = isAuthenticated ? auth.user : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardBg = context.appSurface;
    final cardBorder = context.appBorder;
    final textSecondary = context.appTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
        ),
      ),
      body: MankaiAmbientScaffoldBody(
        child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // 1. ACCOUNT SECTION
          _buildSectionHeader('ACCOUNT'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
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
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.appAccent.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                      child: AppAvatar(imageUrl: user?.avatarUrl, size: 52),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Guest User',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isAuthenticated ? AppColors.scoreHigh : AppColors.statusPlanning,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isAuthenticated ? 'Connected to AniList' : 'Not signed in',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isAuthenticated) ...[
                  const SizedBox(height: 14),
                  Divider(color: cardBorder, height: 1),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => launchUrl(
                      Uri.parse('${ApiConstants.anilistWebsiteUrl}/user/${user?.name}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(Icons.public_rounded, size: 17, color: context.appAccent),
                                const SizedBox(width: 8),
                                const Flexible(
                                  child: Text(
                                    'View Profile on AniList.co',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.arrow_forward_ios_rounded, size: 13, color: context.appAccent),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 2. APPEARANCE & THEME (Dark, Light, System)
          _buildSectionHeader('APPEARANCE & THEME'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Theme Mode',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose your preferred visual theme for the app',
                  style: TextStyle(fontSize: 11.5, color: textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ModernThemeCard(
                        title: 'System',
                        subtitle: 'Auto OS',
                        icon: Icons.brightness_auto_rounded,
                        mode: AppThemeMode.system,
                        selected: themeMode == AppThemeMode.system,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ModernThemeCard(
                        title: 'Light',
                        subtitle: 'Bright',
                        icon: Icons.light_mode_rounded,
                        mode: AppThemeMode.light,
                        selected: themeMode == AppThemeMode.light,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ModernThemeCard(
                        title: 'Dark',
                        subtitle: 'AniList',
                        icon: Icons.dark_mode_rounded,
                        mode: AppThemeMode.dark,
                        selected: themeMode == AppThemeMode.dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Special Anime Theme Showcase Card: Yuuki Yuuna wa Yuusha de Aru
                YuYuYuThemeCard(
                  selected: themeMode == AppThemeMode.yuyuyu,
                  heroine: activeHeroine,
                ),
                // Hero Club Companion Picker (visible when YuYuYu theme is active)
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: themeMode == AppThemeMode.yuyuyu
                      ? Builder(
                          builder: (context) {
                            final filteredHeroines =
                                YuYuYuAssets.byChapter(_selectedHeroChapter);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Heroine & Accent',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: context.appTextPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.appAccent.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${YuYuYuAssets.heroines.length} Heroes',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: context.appAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 30,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: YuYuYuAssets.chapterFilters.length,
                                    separatorBuilder: (context, index) => const SizedBox(width: 6),
                                    itemBuilder: (context, idx) {
                                      final chapter = YuYuYuAssets.chapterFilters[idx];
                                      final isSelected = _selectedHeroChapter == chapter;
                                      final count = YuYuYuAssets.byChapter(chapter).length;
                                      return ChoiceChip(
                                        label: Text(
                                          chapter == 'All' ? 'All ($count)' : chapter,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? (AppColors.foregroundOn(context.appAccent))
                                                : context.appTextSecondary,
                                          ),
                                        ),
                                        selected: isSelected,
                                        selectedColor: context.appAccent,
                                        backgroundColor: context.appInputSurface,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        side: BorderSide(
                                          color: isSelected
                                              ? context.appAccent
                                              : context.appBorder,
                                        ),
                                        onSelected: (_) {
                                          HapticFeedback.selectionClick();
                                          setState(() => _selectedHeroChapter = chapter);
                                        },
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 112,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: filteredHeroines.length,
                                    separatorBuilder: (context, index) => const SizedBox(width: 8),
                                    itemBuilder: (context, index) {
                                      final h = filteredHeroines[index];
                                      final isChosen = h.id == activeHeroine.id;
                                      return TactileScale(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          ref.read(yuyuyuHeroineProvider.notifier).setHeroine(h);
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          width: 96,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isChosen
                                                ? h.accentColor.withValues(alpha: 0.16)
                                                : context.appInputSurface,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isChosen ? h.accentColor : context.appBorder,
                                              width: isChosen ? 1.8 : 1,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                width: 46,
                                                height: 46,
                                                padding: const EdgeInsets.all(2),
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: h.accentColor.withValues(alpha: 0.14),
                                                  border: Border.all(
                                                    color: h.accentColor,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: Image.asset(
                                                  h.chibiAsset,
                                                  fit: BoxFit.contain,
                                                  filterQuality: FilterQuality.medium,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                h.shortName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: isChosen
                                                      ? FontWeight.w900
                                                      : FontWeight.w700,
                                                  color: isChosen
                                                      ? h.accentColor
                                                      : context.appTextPrimary,
                                                ),
                                              ),
                                              Text(
                                                h.flowerMotif,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 8.5,
                                                  color: context.appTextMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ).animateEntrance(index: index, horizontal: true);
                                    },
                                  ),
                                ),
                                const YuYuYuVisualSettingsPanel(),
                              ],
                            );
                          },
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 10),
                // Special Anime Theme Showcase Card: Princess Principal
                PriPriThemeCard(
                  selected: themeMode == AppThemeMode.princessPrincipal,
                  agent: activePripriAgent,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: themeMode == AppThemeMode.princessPrincipal
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Agent & Accent',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.appAccent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${PriPriAssets.agents.length} Agents',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: context.appAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 112,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: PriPriAssets.agents.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final agent = PriPriAssets.agents[index];
                                  final isChosen =
                                      agent.id == activePripriAgent.id;
                                  return TactileScale(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      ref
                                          .read(pripriAgentProvider.notifier)
                                          .setAgent(agent);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      width: 96,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isChosen
                                            ? agent.accentColor
                                                .withValues(alpha: 0.16)
                                            : context.appInputSurface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isChosen
                                              ? agent.accentColor
                                              : context.appBorder,
                                          width: isChosen ? 1.8 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            padding: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: agent.accentColor
                                                  .withValues(alpha: 0.14),
                                              border: Border.all(
                                                color: agent.accentColor,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: Image.asset(
                                                agent.avatarAsset,
                                                fit: BoxFit.cover,
                                                alignment: Alignment.center,
                                                cacheWidth: 128,
                                                errorBuilder: (context, error,
                                                        stackTrace) =>
                                                    Icon(
                                                  Icons.person_rounded,
                                                  size: 20,
                                                  color: agent.accentColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            agent.shortName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: isChosen
                                                  ? FontWeight.w900
                                                  : FontWeight.w700,
                                              color: isChosen
                                                  ? agent.accentColor
                                                  : context.appTextPrimary,
                                            ),
                                          ),
                                          Text(
                                            agent.roleTitle.split('•').first.trim(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              color: context.appTextMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ).animateEntrance(
                                    index: index,
                                    horizontal: true,
                                  );
                                },
                              ),
                            ),
                            const YuYuYuVisualSettingsPanel(),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 10),
                // Special Anime Theme Showcase Card: Madoka☆Magica Walpurgis
                MadokaThemeCard(
                  selected: themeMode == AppThemeMode.madoka,
                  character: activeMadokaChar,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: themeMode == AppThemeMode.madoka
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Character & Soul Gem',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.appAccent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${MadokaAssets.characters.length} Characters',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: context.appAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 112,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: MadokaAssets.characters.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final character =
                                      MadokaAssets.characters[index];
                                  final isChosen =
                                      character.id == activeMadokaChar.id;
                                  return TactileScale(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      ref
                                          .read(madokaCharacterProvider.notifier)
                                          .setCharacter(character);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      width: 96,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isChosen
                                            ? character.accentColor
                                                .withValues(alpha: 0.16)
                                            : context.appInputSurface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isChosen
                                              ? character.accentColor
                                              : context.appBorder,
                                          width: isChosen ? 1.8 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            padding: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: character.accentColor
                                                  .withValues(alpha: 0.14),
                                              border: Border.all(
                                                color: character.accentColor,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: Image.asset(
                                                character.avatarAsset,
                                                fit: BoxFit.cover,
                                                alignment: Alignment.center,
                                                cacheWidth: 128,
                                                errorBuilder: (context, error,
                                                        stackTrace) =>
                                                    Icon(
                                                  Icons.person_rounded,
                                                  size: 20,
                                                  color: character.accentColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            character.shortName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: isChosen
                                                  ? FontWeight.w900
                                                  : FontWeight.w700,
                                              color: isChosen
                                                  ? character.accentColor
                                                  : context.appTextPrimary,
                                            ),
                                          ),
                                          Text(
                                            character.roleTitle
                                                .split('•')
                                                .first
                                                .trim(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              color: context.appTextMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ).animateEntrance(
                                    index: index,
                                    horizontal: true,
                                  );
                                },
                              ),
                            ),
                            const YuYuYuVisualSettingsPanel(),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),
                Divider(color: cardBorder, height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Title Language',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Primary title display in lists',
                            style: TextStyle(fontSize: 11.5, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: context.appInputSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cardBorder),
                      ),
                      child: DropdownButton<String>(
                        value: titleLanguage,
                        dropdownColor: context.appSurface,
                        underline: const SizedBox.shrink(),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                        items: const [
                          DropdownMenuItem(value: 'ROMAJI', child: Text('Romaji', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'ENGLISH', child: Text('English', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'NATIVE', child: Text('Native', style: TextStyle(fontSize: 12.5))),
                        ],
                        onChanged: (val) async {
                          if (val == null) return;
                          HapticFeedback.selectionClick();
                          final messenger = ScaffoldMessenger.of(context);
                          final ok = await ref
                              .read(titleLanguageProvider.notifier)
                              .setTitleLanguage(val);
                          if (!mounted || ok) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Failed to sync title language with AniList'),
                              backgroundColor: AppColors.statusDropped,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: cardBorder, height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'Show 18+ Content',
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: AppColors.statusDropped.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: AppColors.statusDropped.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  '18+',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.statusDropped,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAuthenticated
                                ? 'Synced with AniList • Applies to Search, Seasonal & Airing'
                                : 'Applies to Search, Seasonal & Airing schedules',
                            style: TextStyle(fontSize: 11.5, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch.adaptive(
                      key: const ValueKey('adult_content_switch'),
                      value: includeAdult,
                      activeTrackColor: AppColors.statusDropped,
                      onChanged: (next) async {
                        final messenger = ScaffoldMessenger.of(context);
                        var proceed = true;
                        if (next) {
                          proceed = await showMankaiConfirmDialog(
                            context: context,
                            title: 'Enable 18+ Content?',
                            message:
                                'Adult-rated anime & manga will appear across Search, Seasonal Chart, and Airing schedules. Confirm you are 18 or older.',
                            confirmLabel: 'Enable',
                            isDestructive: true,
                          );
                        }
                        if (!proceed || !mounted) return;
                        HapticFeedback.selectionClick();
                        final ok = await ref
                            .read(adultContentProvider.notifier)
                            .setAdultContent(next);
                        if (!mounted) return;
                        messenger
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? (next
                                        ? '18+ content enabled'
                                        : '18+ content hidden')
                                    : 'Failed to sync 18+ preference with AniList',
                              ),
                              backgroundColor: ok ? null : AppColors.statusDropped,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 3. NOTIFICATIONS SECTION
          _buildSectionHeader('NOTIFICATIONS'),
          NotificationsSettingsCard(
            cardBg: cardBg,
            cardBorder: cardBorder,
            textSecondary: textSecondary,
            isDark: isDark,
            isAuthenticated: isAuthenticated,
            notifSettings: notifSettings,
          ),
          const SizedBox(height: 22),

          // 3B. ADD-ONS SECTION
          _buildSectionHeader('ADD-ONS'),
          MalAddonSettingsCard(
            cardBg: cardBg,
            cardBorder: cardBorder,
            textSecondary: textSecondary,
            isDark: isDark,
          ),
          const SizedBox(height: 22),

          // 4. STORAGE & CACHE
          _buildSectionHeader('STORAGE & CACHE'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Image & Data Cache', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 3),
                      Text(
                        'Current size: $_cacheSizeText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _clearCache,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appInputSurface,
                    foregroundColor: context.appAccent,
                    elevation: 0,
                    side: BorderSide(color: cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                  label: const Text('Clear', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const BackupRestoreCard(),
          const SizedBox(height: 22),

          // 5. SESSION & ABOUT
          _buildSectionHeader('ABOUT & SESSION'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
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
            child: Column(
              children: [
                for (final entry in [
                  ('App Version', '$appVersion (Mankai)', textSecondary, FontWeight.w400, null),
                  ('API Backend', 'AniList GraphQL v2', textSecondary, FontWeight.w400, null),
                  (
                    'Data Source',
                    'Powered by AniList ↗',
                    context.appAccent,
                    FontWeight.w700,
                    ApiConstants.anilistWebsiteUrl,
                  ),
                  (
                    'Source Code',
                    'GitHub Repository ↗',
                    context.appAccent,
                    FontWeight.w600,
                    ApiConstants.githubRepoUrl,
                  ),
                  ('License', 'GNU GPL v3.0', textSecondary, FontWeight.w400, null),
                  ('Reference', 'AL-chan (GPL-3.0)', textSecondary, FontWeight.w400, null),
                ].indexed) ...[
                  if (entry.$1 > 0) const SizedBox(height: 10),
                  InkWell(
                    onTap: entry.$2.$5 == null
                        ? null
                        : () => launchUrl(
                              Uri.parse(entry.$2.$5!),
                              mode: LaunchMode.externalApplication,
                            ),
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.$2.$1,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.$2.$2,
                            textAlign: TextAlign.end,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: entry.$2.$4,
                              color: entry.$2.$3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const UpdateCheckerSection(),
                const SizedBox(height: 12),
                Text(
                  'Unofficial third-party AniList client, not affiliated with AniList or Studio Gokumi.',
                  style: TextStyle(
                    fontSize: 11,
                    color: textSecondary.withValues(alpha: 0.78),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                Divider(color: cardBorder, height: 1),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isAuthenticated
                        ? _showLogoutDialog
                        : () {
                            Navigator.of(context).pop();
                            ref.read(authControllerProvider.notifier).logout();
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.statusDropped,
                      side: const BorderSide(color: AppColors.statusDropped),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: Icon(isAuthenticated ? Icons.logout_rounded : Icons.login_rounded),
                    label: Text(
                      isAuthenticated ? 'Log Out' : 'Sign In with AniList',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 36),
        ],
      ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: context.appAccent,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}
