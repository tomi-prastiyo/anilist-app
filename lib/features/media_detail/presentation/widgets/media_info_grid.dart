import 'package:flutter/material.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_util.dart';
import '../../../../core/utils/text_util.dart';
import '../../../studio/presentation/studio_detail_screen.dart';

class MediaInfoGrid extends StatelessWidget {
  final Map<String, dynamic> media;

  const MediaInfoGrid({
    super.key,
    required this.media,
  });

  String _formatSource(String? source) {
    if (source == null) return '?';
    return source
        .split('_')
        .map((w) => w.isNotEmpty ? '${w[0]}${w.substring(1).toLowerCase()}' : '')
        .join(' ');
  }

  String _formatCountry(String? country) {
    switch (country?.toUpperCase()) {
      case 'JP':
        return 'Japan 🇯🇵';
      case 'KR':
        return 'South Korea 🇰🇷';
      case 'CN':
        return 'China 🇨🇳';
      case 'TW':
        return 'Taiwan 🇹🇼';
      default:
        return country ?? '?';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAnime = media['type'] == 'ANIME';
    final format = TextUtil.formatMediaFormat(media['format'] as String?);
    final status = TextUtil.formatMediaStatus(media['status'] as String?, isAnime: isAnime);
    final episodes = media['episodes'] as int?;
    final duration = media['duration'] as int?;
    final chapters = media['chapters'] as int?;
    final volumes = media['volumes'] as int?;
    final season = media['season'] as String?;
    final seasonYear = media['seasonYear'] as int?;
    final seasonDisplay = season != null
        ? '${TextUtil.toTitleCase(season)}${seasonYear != null ? ' $seasonYear' : ''}'
        : null;
    final startDate = DateUtil.formatFuzzyDate(media['startDate'] as Map<String, dynamic>?);
    final endDate = DateUtil.formatFuzzyDate(media['endDate'] as Map<String, dynamic>?);
    final source = _formatSource(media['source'] as String?);
    final country = _formatCountry(media['countryOfOrigin'] as String?);
    final nextAiring = media['nextAiringEpisode'] as Map<String, dynamic>?;
    final nextEp = (nextAiring?['episode'] as num?)?.toInt();
    final nextAiringAt = (nextAiring?['airingAt'] as num?)?.toInt();
    final nextTimeUntil = (nextAiring?['timeUntilAiring'] as num?)?.toInt();
    String? nextEpisodeDisplay;
    if (isAnime && nextEp != null) {
      final resolvedAt = DateUtil.resolveAiringAtEpochSec(
        airingAt: nextAiringAt,
        timeUntilAiring: nextTimeUntil,
      );
      final localDt = DateUtil.formatAiringLocalDateTime(resolvedAt);
      if (localDt.isNotEmpty) {
        nextEpisodeDisplay = 'Ep $nextEp • $localDt';
      } else if (nextTimeUntil != null) {
        nextEpisodeDisplay = 'Ep $nextEp in ${DateUtil.formatCountdown(nextTimeUntil)}';
      }
    }

    // Extract main studio and producers with optional IDs for navigation
    final studioEdges = (media['studios']?['edges'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    ({int? id, String name})? mainStudio;
    final List<({int? id, String name})> producers = [];

    for (final edge in studioEdges) {
      final isMain = edge['isMain'] as bool? ?? false;
      final node = edge['node'] as Map<String, dynamic>?;
      final name = node?['name'] as String?;
      final id = (node?['id'] as num?)?.toInt();
      if (name == null || name.isEmpty) continue;
      if (isMain && mainStudio == null) {
        mainStudio = (id: id, name: name);
      } else {
        producers.add((id: id, name: name));
      }
    }

    // Community Rankings (top ranking if available)
    final rankings = (media['rankings'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    Map<String, dynamic>? topRanking;
    if (rankings.isNotEmpty) {
      topRanking = rankings.firstWhere(
        (r) => r['type'] == 'RATED',
        orElse: () => rankings.first,
      );
    }

    final items = <({String label, String value, List<({int? id, String name})>? studios})>[
      (label: 'Format', value: format.isNotEmpty ? format : '?', studios: null),
      if (episodes != null) (label: 'Episodes', value: '$episodes eps', studios: null),
      if (chapters != null) (label: 'Chapters', value: '$chapters chs', studios: null),
      if (volumes != null) (label: 'Volumes', value: '$volumes vols', studios: null),
      if (duration != null) (label: 'Duration', value: '$duration mins', studios: null),
      (label: 'Status', value: status.isNotEmpty ? status : '?', studios: null),
      if (nextEpisodeDisplay != null)
        (label: 'Next Episode', value: nextEpisodeDisplay, studios: null),
      if (seasonDisplay != null)
        (label: 'Season', value: seasonDisplay, studios: null),
      if (startDate.isNotEmpty) (label: 'Start Date', value: startDate, studios: null),
      if (endDate.isNotEmpty) (label: 'End Date', value: endDate, studios: null),
      if (mainStudio != null)
        (label: 'Main Studio', value: mainStudio.name, studios: [mainStudio]),
      if (producers.isNotEmpty)
        (
          label: 'Producers',
          value: producers.take(3).map((p) => p.name).join(', '),
          studios: producers.take(3).toList(),
        ),
      (label: 'Source', value: source, studios: null),
      (label: 'Country', value: country, studios: null),
    ];

    return Container(
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: AppSpacing.borderRadius16,
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: context.isDark ? Colors.black.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ranking Pill Banner (if exists)
          if (topRanking != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB703).withValues(alpha: 0.12),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                border: Border(
                  bottom: BorderSide(color: const Color(0xFFFFB703).withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events_rounded, size: 16, color: Color(0xFFFFB703)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '#${topRanking['rank']} ${topRanking['context']} ${topRanking['year'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFB703),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Grid rows (exact 2-column layout using actual available width)
          Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final colWidth = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: items.map((item) {
                    final studios = item.studios;
                    return SizedBox(
                      width: colWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.appTextMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (studios != null && studios.isNotEmpty)
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: studios.map((s) {
                                final canNavigate = s.id != null && s.id! > 0;
                                if (!canNavigate) {
                                  return Text(
                                    s.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: context.appTextPrimary,
                                    ),
                                  );
                                }
                                return InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => Navigator.of(context).push(
                                    AppPageRoute(
                                      page: StudioDetailScreen(
                                        studioId: s.id!,
                                        studioName: s.name,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                      vertical: 1,
                                    ),
                                    child: Text(
                                      s.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: context.appAccent,
                                        decoration: TextDecoration.underline,
                                        decorationColor: context.appAccent
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            )
                          else
                            Text(
                              item.value,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.appTextPrimary,
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
