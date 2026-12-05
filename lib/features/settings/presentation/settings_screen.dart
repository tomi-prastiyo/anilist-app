import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/image/app_avatar.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/widgets/mankai_cute_companion.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../mal_addon/presentation/mal_addon_controller.dart';
import '../../mal_addon/presentation/mal_addon_settings_screen.dart';
import '../../notifications/presentation/notification_settings_provider.dart';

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
    await _calculateCacheSize();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Image cache successfully cleared!'),
          ],
        ),
        backgroundColor: AppColors.scoreHigh,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w800)),
          content: const Text(
            'Are you sure you want to log out of AniList? Your offline data and preferences will be preserved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Back to main shell
                ref.read(authControllerProvider.notifier).logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusDropped,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final activeHeroine = ref.watch(yuyuyuHeroineProvider);
    final includeAdult = ref.watch(adultContentProvider);
    final titleLanguage = ref.watch(titleLanguageProvider);
    final notifSettings = ref.watch(notificationSettingsProvider);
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
          style: TextStyle(fontFamily: 'Overpass', fontWeight: FontWeight.w800, fontSize: 19),
        ),
      ),
      body: ListView(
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
                              fontFamily: 'Overpass',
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
                    fontFamily: 'Overpass',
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
                    _buildModernThemeCard(
                      title: 'System',
                      subtitle: 'Auto OS',
                      icon: Icons.brightness_auto_rounded,
                      mode: AppThemeMode.system,
                      selected: themeMode == AppThemeMode.system,
                      isDark: isDark,
                    ),
                    const SizedBox(width: 8),
                    _buildModernThemeCard(
                      title: 'Light',
                      subtitle: 'Bright',
                      icon: Icons.light_mode_rounded,
                      mode: AppThemeMode.light,
                      selected: themeMode == AppThemeMode.light,
                      isDark: isDark,
                    ),
                    const SizedBox(width: 8),
                    _buildModernThemeCard(
                      title: 'Dark',
                      subtitle: 'AniList',
                      icon: Icons.dark_mode_rounded,
                      mode: AppThemeMode.dark,
                      selected: themeMode == AppThemeMode.dark,
                      isDark: isDark,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Special Anime Theme Showcase Card: Yuuki Yuuna wa Yuusha de Aru
                _buildYuYuYuThemeCard(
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
                                        'Hero Club Companion & Accent',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Overpass',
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
                                          fontFamily: 'Overpass',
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
                                            fontFamily: 'Overpass',
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? (context.appAccent.computeLuminance() > 0.55
                                                    ? Colors.black
                                                    : Colors.white)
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
                                                  fontFamily: 'Overpass',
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
                                                _selectedHeroChapter == 'All'
                                                    ? '${h.chapterGroup} • ${h.flowerMotif}'
                                                    : h.flowerMotif,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily: 'Overpass',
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
                              ],
                            );
                          },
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
                        color: isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cardBorder),
                      ),
                      child: DropdownButton<String>(
                        value: titleLanguage,
                        dropdownColor: isDark ? AppColors.darkSurface : Colors.white,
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
                                    fontFamily: 'Overpass',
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
                          proceed = await showDialog<bool>(
                                context: context,
                                builder: (dialogCtx) => AlertDialog(
                                  backgroundColor: dialogCtx.appSurface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  title: const Text(
                                    'Enable 18+ Content?',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  content: const Text(
                                    'Adult-rated anime & manga will appear across Search, Seasonal Chart, and Airing schedules. Confirm you are 18 or older.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                                      child: Text(
                                        'Cancel',
                                        style: TextStyle(color: dialogCtx.appTextSecondary),
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.of(dialogCtx).pop(true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.statusDropped,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Enable'),
                                    ),
                                  ],
                                ),
                              ) ??
                              false;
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
          _buildNotificationsCard(
            context,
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
          _buildMalAddonCard(
            context,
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
                    backgroundColor: isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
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
                  ('App Version', '1.8.0 (Mankai)', textSecondary, FontWeight.w400, null),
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
                    'GitHub (tomi-prastiyo/anilist-app) ↗',
                    context.appAccent,
                    FontWeight.w600,
                    'https://github.com/tomi-prastiyo/anilist-app',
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
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: context.appAccent,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _buildYuYuYuThemeCard({
    required bool selected,
    required YuYuYuHeroine heroine,
  }) {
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
                                  fontFamily: 'Overpass',
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  color: selected ? accent : Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(Icons.local_florist_rounded, size: 13.5, color: accent),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${heroine.name} • ${heroine.chapterGroup}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Overpass',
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
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: selected ? accent : Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      selected ? 'Active' : 'Apply',
                      style: const TextStyle(
                        fontFamily: 'Overpass',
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

  Widget _buildModernThemeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required AppThemeMode mode,
    required bool selected,
    required bool isDark,
  }) {
    final activeAccent = context.appAccent;
    return Expanded(
      child: GestureDetector(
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
                  fontFamily: 'Overpass',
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
                  color: selected ? activeAccent.withValues(alpha: 0.85) : context.appTextMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMalAddonCard(
    BuildContext context, {
    required Color cardBg,
    required Color cardBorder,
    required Color textSecondary,
    required bool isDark,
  }) {
    final malState = ref.watch(malAddonControllerProvider);
    const malBlue = Color(0xFF2E51A2);
    final badgeText = malState.settingsBadgeText;
    final badgeColor = !malState.enabled
        ? textSecondary
        : (!malState.isConnected
            ? malBlue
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
                  color: malBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: malBlue.withValues(alpha: 0.36)),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'MAL',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: malBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MyAnimeList (MAL)',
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
                      maxLines: 1,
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
                    fontFamily: 'Overpass',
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

  Widget _buildNotificationsCard(
    BuildContext context, {
    required Color cardBg,
    required Color cardBorder,
    required Color textSecondary,
    required bool isDark,
    required bool isAuthenticated,
    required NotificationSettings notifSettings,
  }) {
    final notifier = ref.read(notificationSettingsProvider.notifier);
    final accent = context.appAccent;
    final buttonFg =
        accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;

    return Container(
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enable Notifications',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notifSettings.statusSummary(isAuthenticated: isAuthenticated),
                      style: TextStyle(fontSize: 11.5, color: textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                key: const ValueKey('notifications_master_switch'),
                value: notifSettings.enabled,
                activeTrackColor: accent,
                onChanged: (next) async {
                  HapticFeedback.selectionClick();
                  final messenger = ScaffoldMessenger.of(context);
                  final res = await notifier.setMasterEnabled(next);
                  if (!mounted) return;
                  if (res == NotificationToggleResult.permissionDenied) {
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Notification permission denied. Enable it in system settings.',
                          ),
                          backgroundColor: AppColors.statusDropped,
                          action: SnackBarAction(
                            label: 'Open Settings',
                            textColor: Colors.white,
                            onPressed: () => notifier.openSystemSettings(),
                          ),
                        ),
                      );
                  } else if (res == NotificationToggleResult.disabled) {
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'All notifications and background checks disabled',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                  }
                },
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: notifSettings.enabled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),

                      // Sub-setting 1: Airing Reminders
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Episode Airing Reminders',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Local schedule for anime in Watching list',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            key: const ValueKey('notif_airing_switch'),
                            value: notifSettings.airingReminders,
                            activeTrackColor: accent,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              notifier.setAiringReminders(val);
                            },
                          ),
                        ],
                      ),
                      if (notifSettings.airingReminders) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Reminder timing',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkBackground
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: cardBorder),
                              ),
                              child: DropdownButton<int>(
                                value: [0, 15, 30, 60]
                                        .contains(notifSettings.airingLeadMinutes)
                                    ? notifSettings.airingLeadMinutes
                                    : 0,
                                dropdownColor:
                                    isDark ? AppColors.darkSurface : Colors.white,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text('At air time',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 15,
                                    child: Text('15 min before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text('30 min before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 60,
                                    child: Text('1 hour before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  HapticFeedback.selectionClick();
                                  notifier.setAiringLeadMinutes(val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),

                      // Sub-setting 2: AniList Background Inbox Alerts
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AniList Inbox Alerts',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAuthenticated
                                      ? 'Periodic background check via WorkManager'
                                      : 'Sign in with AniList to enable inbox polling',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            key: const ValueKey('notif_inbox_switch'),
                            value: notifSettings.anilistInbox && isAuthenticated,
                            activeTrackColor: accent,
                            onChanged: isAuthenticated
                                ? (val) {
                                    HapticFeedback.selectionClick();
                                    notifier.setAnilistInbox(val);
                                  }
                                : null,
                          ),
                        ],
                      ),
                      if (notifSettings.anilistInbox && isAuthenticated) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _buildNotifFilterChip(
                              label: 'Replies & Mentions',
                              selected: notifSettings.inboxReplies,
                              accent: accent,
                              onTap: (v) => notifier.setInboxReplies(v),
                            ),
                            _buildNotifFilterChip(
                              label: 'Likes & Follows',
                              selected: notifSettings.inboxSocial,
                              accent: accent,
                              onTap: (v) => notifier.setInboxSocial(v),
                            ),
                            _buildNotifFilterChip(
                              label: 'Airing & Media',
                              selected: notifSettings.inboxAiring,
                              accent: accent,
                              onTap: (v) => notifier.setInboxAiring(v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Check interval',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkBackground
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: cardBorder),
                              ),
                              child: DropdownButton<int>(
                                value: [15, 30, 60, 180]
                                        .contains(notifSettings.checkIntervalMinutes)
                                    ? notifSettings.checkIntervalMinutes
                                    : 30,
                                dropdownColor:
                                    isDark ? AppColors.darkSurface : Colors.white,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 15,
                                    child: Text('Every 15 min',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text('Every 30 min',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 60,
                                    child: Text('Every 1 hour',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 180,
                                    child: Text('Every 3 hours',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  HapticFeedback.selectionClick();
                                  notifier.setCheckIntervalMinutes(val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              HapticFeedback.lightImpact();
                              final messenger = ScaffoldMessenger.of(context);
                              final sent = await notifier.sendTestNotification();
                              if (!mounted) return;
                              messenger
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      sent
                                          ? 'Test notification sent!'
                                          : 'Notification permission missing on this device',
                                    ),
                                    backgroundColor:
                                        sent ? AppColors.scoreHigh : AppColors.statusDropped,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: buttonFg,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Send Test',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              notifier.openSystemSettings();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textSecondary,
                              side: BorderSide(color: cardBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(Icons.settings_outlined, size: 16),
                            label: const Text(
                              'System Settings',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifFilterChip({
    required String label,
    required bool selected,
    required Color accent,
    required ValueChanged<bool> onTap,
  }) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? accent : context.appTextSecondary,
        ),
      ),
      selected: selected,
      onSelected: (next) {
        HapticFeedback.selectionClick();
        onTap(next);
      },
      selectedColor: accent.withValues(alpha: 0.16),
      backgroundColor: context.appInputSurface,
      checkmarkColor: accent,
      side: BorderSide(color: selected ? accent : context.appBorder),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
