import 'package:flutter/material.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/clipboard_util.dart';
import '../../../../core/utils/text_util.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../../search/presentation/search_screen.dart';

/// Compact 1-row summary card showing key community metrics for a media title.
class MediaKeyStatsStrip extends StatelessWidget {
  final Map<String, dynamic> media;

  const MediaKeyStatsStrip({super.key, required this.media});

  @override
  Widget build(BuildContext context) {
    final averageScore = (media['averageScore'] as num?)?.toInt();
    final meanScore = (media['meanScore'] as num?)?.toInt();
    final popularity = (media['popularity'] as num?)?.toInt();
    final favourites = (media['favourites'] as num?)?.toInt();
    final rankings =
        (media['rankings'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    Map<String, dynamic>? topRank;
    if (rankings.isNotEmpty) {
      topRank = rankings.firstWhere(
        (r) => r['type'] == 'RATED' && r['allTime'] == true,
        orElse: () => rankings.firstWhere(
          (r) => r['type'] == 'RATED',
          orElse: () => rankings.first,
        ),
      );
    }
    final rankNum = (topRank?['rank'] as num?)?.toInt();

    final metrics = <({String label, String value, Color color})>[
      if (averageScore != null && averageScore > 0)
        (
          label: 'Score',
          value: '$averageScore%',
          color: AppColors.scoreHigh,
        ),
      if (meanScore != null && meanScore > 0 && meanScore != averageScore)
        (
          label: 'Mean',
          value: '$meanScore%',
          color: context.appAccent,
        ),
      if (popularity != null && popularity > 0)
        (
          label: 'Popular',
          value: TextUtil.formatCompactCount(popularity),
          color: context.appTextPrimary,
        ),
      if (favourites != null && favourites > 0)
        (
          label: 'Favs',
          value: TextUtil.formatCompactCount(favourites),
          color: AppColors.favoritePink,
        ),
      if (rankNum != null && rankNum > 0)
        (
          label: 'Rank',
          value: '#$rankNum',
          color: const Color(0xFFFFB703),
        ),
    ];

    if (metrics.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        children: [
          for (final entry in metrics.indexed) ...[
            if (entry.$1 > 0)
              Container(
                width: 1,
                height: 26,
                color: context.appBorder.withValues(alpha: 0.7),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        entry.$2.value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: entry.$2.color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      entry.$2.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: context.appTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive Genres & Tags section with spoiler gating, expand toggle,
/// Tag detail bottom sheet, and quick search navigation.
class MediaGenresTagsSection extends StatefulWidget {
  final List<String> genres;
  final List<Map<String, dynamic>> tags;
  final bool isAnime;

  const MediaGenresTagsSection({
    super.key,
    required this.genres,
    required this.tags,
    required this.isAnime,
  });

  @override
  State<MediaGenresTagsSection> createState() => _MediaGenresTagsSectionState();
}

class _MediaGenresTagsSectionState extends State<MediaGenresTagsSection> {
  static const int _initialTagLimit = 10;
  bool _showAllTags = false;
  bool _showSpoilerTags = false;

  void _openSearch({List<String>? genres, List<String>? tags}) {
    Navigator.of(context).push(
      AppPageRoute(
        page: SearchScreen(
          initialTabIndex: widget.isAnime ? 0 : 1,
          initialGenres: genres,
          initialTags: tags,
        ),
      ),
    );
  }

  void _showTagSheet(Map<String, dynamic> tag) {
    final name = tag['name'] as String? ?? '';
    final rank = (tag['rank'] as num?)?.toInt() ?? 0;
    final isSpoiler = tag['isMediaSpoiler'] == true;
    final description = (tag['description'] as String?)?.trim();
    final hasDescription = description != null && description.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final accent = context.appAccent;
        return MankaiBottomSheet(
          maxHeightFraction: 0.6,
          includeKeyboardInset: false,
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: SelectionArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: context.appTextPrimary,
                            ),
                          ),
                          if (rank > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$rank%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                          if (isSpoiler)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.statusDropped
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.statusDropped
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: const Text(
                                'SPOILER',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.statusDropped,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hasDescription
                      ? description
                      : 'No tag description available.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: hasDescription
                        ? context.appTextSecondary
                        : context.appTextMuted,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            ClipboardUtil.copy(context, name, label: 'tag'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.appTextPrimary,
                          side: BorderSide(color: context.appBorder),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text(
                          'Copy Tag',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          _openSearch(tags: [name]);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: AppColors.foregroundOn(accent),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        icon: const Icon(Icons.search_rounded, size: 16),
                        label: const Text(
                          'Find Similar',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final genres = widget.genres.where((g) => g.trim().isNotEmpty).toList();
    final safeTags = widget.tags
        .where((t) =>
            t['isMediaSpoiler'] != true &&
            ((t['name'] as String?)?.trim().isNotEmpty ?? false))
        .toList();
    final spoilerTags = widget.tags
        .where((t) =>
            t['isMediaSpoiler'] == true &&
            ((t['name'] as String?)?.trim().isNotEmpty ?? false))
        .toList();

    if (genres.isEmpty && safeTags.isEmpty && spoilerTags.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleSafeTags = _showAllTags
        ? safeTags
        : safeTags.take(_initialTagLimit).toList();
    final hiddenSafeCount = safeTags.length - visibleSafeTags.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (genres.isNotEmpty) ...[
          Text(
            'Genres',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.appTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: genres.map((genre) {
              return Material(
                color: context.appAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openSearch(genres: [genre]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: context.appAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      genre,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.appAccent,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
        if (safeTags.isNotEmpty || spoilerTags.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Tags',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.appTextPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${safeTags.length + spoilerTags.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.appTextMuted,
                ),
              ),
              const SizedBox(width: 8),
              if (spoilerTags.isNotEmpty)
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      key: const ValueKey('media_spoiler_tags_toggle'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          setState(() => _showSpoilerTags = !_showSpoilerTags),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusDropped.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.statusDropped.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showSpoilerTags
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 13,
                              color: AppColors.statusDropped,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _showSpoilerTags
                                    ? 'Hide Spoilers'
                                    : 'Show Spoilers (${spoilerTags.length})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.statusDropped,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final tag in visibleSafeTags) _buildTagChip(context, tag),
              if (_showSpoilerTags)
                for (final tag in spoilerTags) _buildTagChip(context, tag),
              if (hiddenSafeCount > 0 || (_showAllTags && safeTags.length > _initialTagLimit))
                InkWell(
                  key: const ValueKey('media_all_tags_toggle'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _showAllTags = !_showAllTags),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: Text(
                      _showAllTags ? 'Show Less' : 'Show All (+$hiddenSafeCount)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.appAccent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _buildTagChip(BuildContext context, Map<String, dynamic> tag) {
    final name = tag['name'] as String? ?? '';
    final rank = (tag['rank'] as num?)?.toInt() ?? 0;
    final isSpoiler = tag['isMediaSpoiler'] == true;

    return Material(
      color: isSpoiler
          ? AppColors.statusDropped.withValues(alpha: 0.14)
          : context.appCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showTagSheet(tag),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSpoiler
                  ? AppColors.statusDropped.withValues(alpha: 0.42)
                  : context.appBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isSpoiler
                        ? AppColors.statusDropped
                        : context.appTextPrimary,
                  ),
                ),
              ),
              if (rank > 0) ...[
                const SizedBox(width: 5),
                Text(
                  '$rank%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isSpoiler
                        ? AppColors.statusDropped
                        : context.appAccent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
