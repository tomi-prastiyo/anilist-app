import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/settings/content_settings_provider.dart';
import '../../../../core/utils/text_util.dart';
import '../../../../shared/feedback/empty_view.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../../shared/widgets/tactile_scale.dart';
import '../../../character_staff/presentation/character_detail_screen.dart';
import '../../../character_staff/presentation/staff_detail_screen.dart';
import '../../../media_detail/presentation/media_detail_screen.dart';
import '../../../studio/presentation/studio_detail_screen.dart';

class ProfileFavoritesTab extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> favAnime;
  final List<Map<String, dynamic>> favManga;
  final List<Map<String, dynamic>> favCharacters;
  final List<Map<String, dynamic>> favStaff;
  final List<Map<String, dynamic>> favStudios;
  final Color accentColor;
  final bool canReorder;
  final void Function(String currentCategory) onOpenReorder;

  const ProfileFavoritesTab({
    super.key,
    required this.favAnime,
    required this.favManga,
    required this.favCharacters,
    required this.favStaff,
    required this.favStudios,
    required this.accentColor,
    required this.canReorder,
    required this.onOpenReorder,
  });

  @override
  ConsumerState<ProfileFavoritesTab> createState() => _ProfileFavoritesTabState();
}

class _ProfileFavoritesTabState extends ConsumerState<ProfileFavoritesTab> {
  String _favFilter = 'ALL'; // 'ALL', 'ANIME', 'MANGA', 'CHARACTERS', 'STAFF', 'STUDIOS'

  @override
  Widget build(BuildContext context) {
    final titleLang = ref.watch(titleLanguageProvider);
    final favAnime = widget.favAnime;
    final favManga = widget.favManga;
    final favCharacters = widget.favCharacters;
    final favStaff = widget.favStaff;
    final favStudios = widget.favStudios;
    final accentColor = widget.accentColor;

    final allCount = favAnime.length +
        favManga.length +
        favCharacters.length +
        favStaff.length +
        favStudios.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 14, AppSpacing.p16, 28),
      children: [
        if (allCount > 0) ...[
          _buildShowcaseBanner(
            context,
            allCount: allCount,
            animeCount: favAnime.length,
            mangaCount: favManga.length,
            charCount: favCharacters.length,
            staffCount: favStaff.length,
            studioCount: favStudios.length,
            accentColor: accentColor,
          ),
          const SizedBox(height: 12),
        ],

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFavFilterChip(
                'All ($allCount)',
                'ALL',
                Icons.auto_awesome_rounded,
                accentColor,
              ),
              const SizedBox(width: 8),
              _buildFavFilterChip(
                'Anime (${favAnime.length})',
                'ANIME',
                Icons.movie_rounded,
                accentColor,
              ),
              const SizedBox(width: 8),
              _buildFavFilterChip(
                'Manga (${favManga.length})',
                'MANGA',
                Icons.menu_book_rounded,
                accentColor,
              ),
              const SizedBox(width: 8),
              _buildFavFilterChip(
                'Chars (${favCharacters.length})',
                'CHARACTERS',
                Icons.face_retouching_natural_rounded,
                accentColor,
              ),
              const SizedBox(width: 8),
              _buildFavFilterChip(
                'Staff (${favStaff.length})',
                'STAFF',
                Icons.mic_external_on_rounded,
                accentColor,
              ),
              if (favStudios.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildFavFilterChip(
                  'Studios (${favStudios.length})',
                  'STUDIOS',
                  Icons.video_camera_back_rounded,
                  accentColor,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_favFilter == 'ALL') ...[
          if (favAnime.isNotEmpty)
            _favMediaSection(
              'Favorite Anime',
              Icons.movie_rounded,
              favAnime,
              accentColor: accentColor,
              titleLanguage: titleLang,
              onSeeAll: () => setState(() => _favFilter = 'ANIME'),
            ),
          if (favManga.isNotEmpty)
            _favMediaSection(
              'Favorite Manga',
              Icons.menu_book_rounded,
              favManga,
              accentColor: accentColor,
              titleLanguage: titleLang,
              onSeeAll: () => setState(() => _favFilter = 'MANGA'),
            ),
          if (favCharacters.isNotEmpty)
            _favPersonSection(
              'Favorite Characters',
              Icons.face_retouching_natural_rounded,
              favCharacters,
              isCharacter: true,
              accentColor: accentColor,
              onSeeAll: () => setState(() => _favFilter = 'CHARACTERS'),
            ),
          if (favStaff.isNotEmpty)
            _favPersonSection(
              'Favorite Staff',
              Icons.mic_external_on_rounded,
              favStaff,
              isCharacter: false,
              accentColor: accentColor,
              onSeeAll: () => setState(() => _favFilter = 'STAFF'),
            ),
          if (favStudios.isNotEmpty) ...[
            _buildSectionHeaderRow(
              'Favorite Studios',
              Icons.video_camera_back_rounded,
              favStudios.length,
              accentColor: accentColor,
            ),
            const SizedBox(height: 10),
            _buildStudiosWrap(favStudios, accentColor: accentColor, compactPadding: true),
          ],
        ] else if (_favFilter == 'ANIME') ...[
          _buildMediaGrid(
            favAnime,
            'No Favorite Anime Added Yet',
            accentColor: accentColor,
            titleLanguage: titleLang,
          ),
        ] else if (_favFilter == 'MANGA') ...[
          _buildMediaGrid(
            favManga,
            'No Favorite Manga Added Yet',
            accentColor: accentColor,
            titleLanguage: titleLang,
          ),
        ] else if (_favFilter == 'CHARACTERS') ...[
          _buildPersonGrid(
            favCharacters,
            isCharacter: true,
            accentColor: accentColor,
            emptyMessage: 'No Favorite Characters Added Yet',
          ),
        ] else if (_favFilter == 'STAFF') ...[
          _buildPersonGrid(
            favStaff,
            isCharacter: false,
            accentColor: accentColor,
            emptyMessage: 'No Favorite Staff Added Yet',
          ),
        ] else if (_favFilter == 'STUDIOS') ...[
          _buildStudiosWrap(favStudios, accentColor: accentColor, compactPadding: false),
        ],

        if (allCount == 0)
          const EmptyView(
            title: 'No Favorites Yet',
            subtitle: 'Heart anime, manga, characters, and staff to showcase them here.',
            icon: Icons.favorite_border_rounded,
          ),
      ],
    );
  }

  Widget _buildShowcaseBanner(
    BuildContext context, {
    required int allCount,
    required int animeCount,
    required int mangaCount,
    required int charCount,
    required int staffCount,
    required int studioCount,
    required Color accentColor,
  }) {
    final borderColor = context.isAnimeTheme
        ? context.appSecondaryAccent.withValues(alpha: 0.34)
        : accentColor.withValues(alpha: 0.3);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.16),
            context.appSurface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.18),
                  border: Border.all(color: accentColor.withValues(alpha: 0.45)),
                ),
                alignment: Alignment.center,
                child: AnimeThemeGlyph(
                  size: 18,
                  color: accentColor,
                  fallbackIcon: Icons.favorite_rounded,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Favorites Showcase',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: context.appTextPrimary,
                      ),
                    ),
                    Text(
                      '$allCount curated picks across your hall of fame',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w600,
                        color: context.appTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.canReorder && allCount > 1)
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onOpenReorder(_favFilter == 'ALL' ? 'ANIME' : _favFilter);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accentColor.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swap_vert_rounded, size: 14, color: accentColor),
                        const SizedBox(width: 4),
                        Text(
                          'Reorder',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (animeCount > 0) _summaryStatPill('Anime', animeCount, accentColor),
              if (mangaCount > 0) _summaryStatPill('Manga', mangaCount, accentColor),
              if (charCount > 0) _summaryStatPill('Chars', charCount, accentColor),
              if (staffCount > 0) _summaryStatPill('Staff', staffCount, accentColor),
              if (studioCount > 0) _summaryStatPill('Studios', studioCount, accentColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStatPill(String label, int count, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: context.appInputSurface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: context.appTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavFilterChip(
    String label,
    String key,
    IconData icon,
    Color accentColor,
  ) {
    final isSelected = _favFilter == key;
    final fgOnAccent =
        AppColors.foregroundOn(accentColor);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _favFilter = key);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : context.appSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: isSelected ? accentColor : context.appBorder),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.28),
                    blurRadius: 7,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13.5,
              color: isSelected ? fgOnAccent : context.appTextSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isSelected ? fgOnAccent : context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeaderRow(
    String title,
    IconData icon,
    int count, {
    required Color accentColor,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 14.5, color: accentColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: context.appTextPrimary,
            ),
          ),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accentColor.withValues(alpha: 0.28)),
              ),
              child: Text(
                'View All ($count) →',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRankBadge(int rank, Color accentColor) {
    final bool isTop1 = rank == 1;
    final bool isTop2 = rank == 2;
    final bool isTop3 = rank == 3;
    final Color bgColor;
    final Color fgColor;
    if (isTop1) {
      bgColor = context.isAnimeTheme
          ? context.appSecondaryAccent
          : YuYuYuAssets.shinjuGold;
      fgColor = Colors.black;
    } else if (isTop2) {
      bgColor = const Color(0xFFE2E8F0);
      fgColor = Colors.black87;
    } else if (isTop3) {
      bgColor = const Color(0xFFF59E0B);
      fgColor = Colors.black;
    } else {
      bgColor = Colors.black.withValues(alpha: 0.65);
      fgColor = Colors.white;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: isTop1
              ? Colors.white.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
        boxShadow: isTop1
            ? [
                BoxShadow(
                  color: (context.isAnimeTheme
                          ? context.appSecondaryAccent
                          : YuYuYuAssets.shinjuGold)
                      .withValues(alpha: 0.45),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isTop1) ...[
            Icon(Icons.workspace_premium_rounded, size: 11, color: fgColor),
            const SizedBox(width: 2),
          ],
          Text(
            '#$rank',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteMediaCard(
    Map<String, dynamic> media, {
    required int index,
    required Color accentColor,
    required String titleLanguage,
  }) {
    final id = media['id'] as int?;
    final rank = index + 1;
    final isTop1 = rank == 1;
    final title = TextUtil.getPreferredTitle(media['title'], preference: titleLanguage);
    final cover =
        (media['coverImage']?['large'] ?? media['coverImage']?['medium']) as String?;
    final format = media['format'] as String?;
    final avgScore = media['averageScore'] as int?;

    return TactileScale(
      onTap: () {
        if (id != null) {
          Navigator.of(context).push(
            AppPageRoute(page: MediaDetailScreen(mediaId: id)),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isTop1
                ? (context.isAnimeTheme
                        ? context.appSecondaryAccent
                        : YuYuYuAssets.shinjuGold)
                    .withValues(alpha: 0.7)
                : context.appBorder,
            width: isTop1 ? 1.6 : 1,
          ),
          boxShadow: isTop1
              ? [
                  BoxShadow(
                    color: (context.isAnimeTheme
                            ? context.appSecondaryAccent
                            : YuYuYuAssets.shinjuGold)
                        .withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cover != null)
              AppNetworkImage(
                imageUrl: cover,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.zero,
              )
            else
              Center(child: Icon(Icons.movie_rounded, size: 34, color: context.appTextMuted)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.35, 0.55, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 7,
              left: 7,
              child: _buildRankBadge(rank, accentColor),
            ),
            if (avgScore != null && avgScore > 0)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 11,
                        color: context.isAnimeTheme
                            ? context.appSecondaryAccent
                            : YuYuYuAssets.shinjuGold,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$avgScore%',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (format != null && format.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        format.replaceAll('_', ' '),
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.foregroundOn(accentColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Colors.black87, blurRadius: 4, offset: Offset(0, 1)),
                      ],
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

  Widget _buildFavoritePersonCard(
    Map<String, dynamic> item, {
    required int index,
    required bool isCharacter,
    required Color accentColor,
  }) {
    final id = item['id'] as int?;
    final rank = index + 1;
    final isTop1 = rank == 1;
    final name = item['name']?['userPreferred'] ?? item['name']?['full'] ?? '';
    final image = (item['image']?['large'] ?? item['image']?['medium']) as String?;
    final occupations =
        (item['primaryOccupations'] as List?)?.cast<String>() ?? const [];

    return TactileScale(
      onTap: () {
        if (id != null) {
          Navigator.of(context).push(
            AppPageRoute(
              page: isCharacter
                  ? CharacterDetailScreen(characterId: id)
                  : StaffDetailScreen(staffId: id),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isTop1
                ? (context.isAnimeTheme
                        ? context.appSecondaryAccent
                        : YuYuYuAssets.shinjuGold)
                    .withValues(alpha: 0.72)
                : context.appBorder,
            width: isTop1 ? 1.6 : 1,
          ),
          boxShadow: isTop1
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              AppNetworkImage(
                imageUrl: image,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.35),
                borderRadius: BorderRadius.zero,
              )
            else
              Center(child: Icon(Icons.person_rounded, size: 38, color: context.appTextMuted)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.35, 0.52, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 7,
              left: 7,
              child: _buildRankBadge(rank, accentColor),
            ),
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.52),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 11.5,
                  color: AppColors.statusBehind,
                ),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Colors.black87, blurRadius: 4, offset: Offset(0, 1)),
                      ],
                    ),
                  ),
                  if (occupations.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      occupations.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudiosWrap(
    List<Map<String, dynamic>> favStudios, {
    required Color accentColor,
    required bool compactPadding,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: favStudios.indexed.map((entry) {
        final idx = entry.$1;
        final s = entry.$2;
        final studioId = (s['id'] as num?)?.toInt();
        final studioName = s['name'] as String? ?? 'Studio';
        final canOpen = studioId != null && studioId > 0;
        final chip = Container(
          padding: EdgeInsets.symmetric(
            horizontal: compactPadding ? 11 : 13,
            vertical: compactPadding ? 7 : 9,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accentColor.withValues(alpha: 0.12),
                context.appSurface,
              ],
            ),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: idx == 0
                  ? (context.isAnimeTheme
                          ? context.appSecondaryAccent
                          : YuYuYuAssets.shinjuGold)
                      .withValues(alpha: 0.55)
                  : accentColor.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: idx == 0
                      ? (context.isAnimeTheme
                          ? context.appSecondaryAccent
                          : YuYuYuAssets.shinjuGold)
                      : accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '#${idx + 1}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: idx == 0 ? Colors.black : accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  studioName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compactPadding ? 12 : 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              if (canOpen) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 15,
                  color: context.appTextMuted,
                ),
              ],
            ],
          ),
        );
        if (!canOpen) return chip;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => Navigator.of(context).push(
              AppPageRoute(
                page: StudioDetailScreen(
                  studioId: studioId,
                  studioName: studioName,
                ),
              ),
            ),
            child: chip,
          ),
        );
      }).toList(),
    );
  }

  Widget _favMediaSection(
    String title,
    IconData icon,
    List<Map<String, dynamic>> items, {
    required Color accentColor,
    required String titleLanguage,
    required VoidCallback onSeeAll,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeaderRow(
          title,
          icon,
          items.length,
          accentColor: accentColor,
          onSeeAll: onSeeAll,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 204,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              return SizedBox(
                width: 132,
                child: _buildFavoriteMediaCard(
                  items[index],
                  index: index,
                  accentColor: accentColor,
                  titleLanguage: titleLanguage,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _favPersonSection(
    String title,
    IconData icon,
    List<Map<String, dynamic>> items, {
    required bool isCharacter,
    required Color accentColor,
    required VoidCallback onSeeAll,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeaderRow(
          title,
          icon,
          items.length,
          accentColor: accentColor,
          onSeeAll: onSeeAll,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              return SizedBox(
                width: 116,
                child: _buildFavoritePersonCard(
                  items[index],
                  index: index,
                  isCharacter: isCharacter,
                  accentColor: accentColor,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildMediaGrid(
    List<Map<String, dynamic>> items,
    String emptyMessage, {
    required Color accentColor,
    required String titleLanguage,
  }) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            emptyMessage,
            style: TextStyle(color: context.appTextSecondary),
          ),
        ),
      );
    }

    final isTablet = MediaQuery.sizeOf(context).width >= 600;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        childAspectRatio: 0.67,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) => _buildFavoriteMediaCard(
        items[index],
        index: index,
        accentColor: accentColor,
        titleLanguage: titleLanguage,
      ),
    );
  }

  Widget _buildPersonGrid(
    List<Map<String, dynamic>> items, {
    required bool isCharacter,
    required Color accentColor,
    required String emptyMessage,
  }) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            emptyMessage,
            style: TextStyle(color: context.appTextSecondary),
          ),
        ),
      );
    }

    final isTablet = MediaQuery.sizeOf(context).width >= 600;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        childAspectRatio: 0.72,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) => _buildFavoritePersonCard(
        items[index],
        index: index,
        isCharacter: isCharacter,
        accentColor: accentColor,
      ),
    );
  }
}
