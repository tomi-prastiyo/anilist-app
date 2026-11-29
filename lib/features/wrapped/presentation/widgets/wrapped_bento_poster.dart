import 'package:flutter/material.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../data/wrapped_models.dart';
import 'wrapped_charts.dart';

class WrappedBentoPoster extends StatelessWidget {
  final WrappedSummary summary;
  final YuYuYuHeroine hero;
  final bool isWidescreen;
  final String titleLanguage;

  const WrappedBentoPoster({
    super.key,
    required this.summary,
    required this.hero,
    required this.isWidescreen,
    this.titleLanguage = 'ROMAJI',
  });

  @override
  Widget build(BuildContext context) {
    final accent = hero.accentColor;
    final content = Container(
      width: isWidescreen ? 920 : double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.6),
        gradient: RadialGradient(
          center: const Alignment(0.75, -0.75),
          radius: 1.35,
          colors: [
            accent.withValues(alpha: 0.24),
            YuYuYuAssets.twilightSurface,
            YuYuYuAssets.twilightBg,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildBannerHeader(accent),
            Padding(
              padding: EdgeInsets.all(isWidescreen ? 18 : 12),
              child: isWidescreen
                  ? _buildWidescreenBody(accent)
                  : _buildPortraitBody(accent),
            ),
          ],
        ),
      ),
    );

    return content;
  }

  Widget _buildBannerHeader(Color accent) {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          if (summary.bannerUrl != null && summary.bannerUrl!.isNotEmpty)
            Positioned.fill(
              child: Opacity(
                opacity: 0.34,
                child: AppNetworkImage(
                  imageUrl: summary.bannerUrl!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    YuYuYuAssets.twilightBg.withValues(alpha: 0.35),
                    YuYuYuAssets.twilightSurface.withValues(alpha: 0.85),
                    YuYuYuAssets.twilightBg,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: YuYuYuAssets.shinjuGold, width: 2),
                        color: YuYuYuAssets.twilightCard,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: summary.avatarUrl != null && summary.avatarUrl!.isNotEmpty
                          ? AppNetworkImage(
                              imageUrl: summary.avatarUrl!,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.person_rounded, color: Colors.white70),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                summary.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  summary.personaTitle,
                                  style: const TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF160824),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Mankai Wrapped ${summary.periodLabel}  •  ${hero.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: YuYuYuAssets.shinjuGoldSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      height: 68,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.bottomRight,
                        children: [
                          Positioned(
                            left: 0,
                            bottom: 2,
                            child: Image.asset(
                              hero.fairyAsset,
                              width: 34,
                              height: 34,
                              fit: BoxFit.contain,
                            ),
                          ),
                          Image.asset(
                            hero.chibiAsset,
                            width: 62,
                            height: 62,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: YuYuYuAssets.twilightCard.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    '💬 ${hero.shortName}: "${hero.cuteGreeting}"  •  ${hero.chapterLabel}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: YuYuYuAssets.blossomTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidescreenBody(Color accent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column 1: Activity Pulse + Milestones
        SizedBox(
          width: 218,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPulseList(accent, compactGrid: false),
              const SizedBox(height: 10),
              _buildMilestoneColumn(accent),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Column 2+3: Top 5 + Stats + Analytics
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: _buildTop5Card('Top Anime', summary.topAnime, accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 5,
                    child: _buildMediaStatsCard(
                      title: 'Anime Stats',
                      primaryCount: summary.animeCompleted,
                      primaryLabel: 'Completed',
                      primaryDelta: summary.animeCompletedDelta,
                      subCount: summary.episodesWatched,
                      subLabel: 'Eps Watched',
                      subDelta: summary.episodesDelta,
                      dropped: summary.animeDropped,
                      paused: summary.animePaused,
                      meanScore: summary.animeMeanScore,
                      accent: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _buildMediaStatsCard(
                      title: 'Manga Stats',
                      primaryCount: summary.mangaCompleted,
                      primaryLabel: 'Completed',
                      primaryDelta: summary.mangaCompletedDelta,
                      subCount: summary.chaptersRead,
                      subLabel: 'Chapters Read',
                      subDelta: summary.chaptersDelta,
                      dropped: summary.mangaDropped,
                      paused: summary.mangaPaused,
                      meanScore: summary.mangaMeanScore,
                      accent: YuYuYuAssets.shinjuGold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 7,
                    child: _buildTop5Card('Top Manga', summary.topManga, YuYuYuAssets.shinjuGold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: _buildTagCloudCard(accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _buildFirstLastCard(accent)),
                            const SizedBox(width: 8),
                            Expanded(child: _buildHottestTakeCard(accent)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _glassBox(
                          accent,
                          child: WrappedDualLineChart(
                            current: summary.monthlyActivityCurrent,
                            previous: summary.monthlyActivityPrev,
                            accentColor: accent,
                            currentLabel: summary.periodLabel,
                            previousLabel: summary.prevPeriodLabel,
                            height: 126,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: _glassBox(
                      accent,
                      child: WrappedGenreRadarChart(
                        axes: summary.radarAxes,
                        current: summary.genreRadarCurrent,
                        previous: summary.genreRadarPrev,
                        accentColor: accent,
                        currentLabel: summary.periodLabel,
                        previousLabel: summary.prevPeriodLabel,
                        height: 204,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitBody(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMilestoneRow(accent),
        const SizedBox(height: 10),
        _buildPulseList(accent, compactGrid: true),
        const SizedBox(height: 10),
        _buildMediaStatsCard(
          title: 'Anime Stats',
          primaryCount: summary.animeCompleted,
          primaryLabel: 'Completed',
          primaryDelta: summary.animeCompletedDelta,
          subCount: summary.episodesWatched,
          subLabel: 'Eps Watched',
          subDelta: summary.episodesDelta,
          dropped: summary.animeDropped,
          paused: summary.animePaused,
          meanScore: summary.animeMeanScore,
          accent: accent,
        ),
        const SizedBox(height: 8),
        _buildTop5Card('Top Anime', summary.topAnime, accent),
        const SizedBox(height: 10),
        _buildMediaStatsCard(
          title: 'Manga Stats',
          primaryCount: summary.mangaCompleted,
          primaryLabel: 'Completed',
          primaryDelta: summary.mangaCompletedDelta,
          subCount: summary.chaptersRead,
          subLabel: 'Chapters Read',
          subDelta: summary.chaptersDelta,
          dropped: summary.mangaDropped,
          paused: summary.mangaPaused,
          meanScore: summary.mangaMeanScore,
          accent: YuYuYuAssets.shinjuGold,
        ),
        const SizedBox(height: 8),
        _buildTop5Card('Top Manga', summary.topManga, YuYuYuAssets.shinjuGold),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildFirstLastCard(accent)),
            const SizedBox(width: 8),
            Expanded(child: _buildHottestTakeCard(accent)),
          ],
        ),
        const SizedBox(height: 10),
        _glassBox(
          accent,
          child: WrappedDualLineChart(
            current: summary.monthlyActivityCurrent,
            previous: summary.monthlyActivityPrev,
            accentColor: accent,
            currentLabel: summary.periodLabel,
            previousLabel: summary.prevPeriodLabel,
            height: 132,
          ),
        ),
        const SizedBox(height: 10),
        _glassBox(
          accent,
          child: WrappedGenreRadarChart(
            axes: summary.radarAxes,
            current: summary.genreRadarCurrent,
            previous: summary.genreRadarPrev,
            accentColor: accent,
            currentLabel: summary.periodLabel,
            previousLabel: summary.prevPeriodLabel,
            height: 190,
          ),
        ),
        const SizedBox(height: 10),
        _buildTagCloudCard(accent),
      ],
    );
  }

  Widget _glassBox(Color accent, {required Widget child, EdgeInsets padding = const EdgeInsets.all(11)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: YuYuYuAssets.twilightCard.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: child,
    );
  }

  Widget _buildPulseList(Color accent, {required bool compactGrid}) {
    final items = <(String, String)>[
      ('Days Active', '${summary.daysActive}/${summary.totalDaysInPeriod}'),
      ('Most Active', summary.mostActiveDayLabel),
      ('Status Posts', '${summary.statusPostsCount}'),
      ('Messages', '${summary.messagesReceivedCount}'),
      ('List Activity', '${summary.listActivityCount}'),
      ('Club Vibe', summary.sociabilityLabel),
      ('Purification', summary.purificationLabel),
      ('Biggest Fan', summary.biggestFanName),
    ];

    if (!compactGrid) {
      return Column(
        children: items.map((kv) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _glassBox(
              accent,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      kv.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: YuYuYuAssets.blossomTextSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      kv.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < items.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(child: _pulsePill(items[i].$1, items[i].$2, accent)),
                const SizedBox(width: 6),
                Expanded(child: _pulsePill(items[i + 1].$1, items[i + 1].$2, accent)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _pulsePill(String k, String v, Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            k,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: YuYuYuAssets.blossomTextSecondary,
            ),
          ),
          Text(
            v,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneColumn(Color accent) {
    return Column(
      children: [
        _milestoneCard('Hero Club Rank', summary.heroRank, 'Mankai Grade', accent),
        const SizedBox(height: 7),
        _milestoneCard('Udon Energy', '${summary.udonBowlsEquivalent} 🍜', 'Sanuki Bowls', YuYuYuAssets.shinjuGold),
        const SizedBox(height: 7),
        _milestoneCard('Rewatch Lore', '${summary.animeRewatches + summary.mangaRereads}×', '${summary.hoursWatched.round()}h Total', accent),
      ],
    );
  }

  Widget _buildMilestoneRow(Color accent) {
    return Row(
      children: [
        Expanded(child: _milestoneCard('Hero Rank', summary.heroRank, 'Grade', accent)),
        const SizedBox(width: 6),
        Expanded(child: _milestoneCard('Udon', '${summary.udonBowlsEquivalent}🍜', 'Bowls', YuYuYuAssets.shinjuGold)),
        const SizedBox(width: 6),
        Expanded(child: _milestoneCard('Rewatch', '${summary.animeRewatches + summary.mangaRereads}×', '${summary.hoursWatched.round()}h', accent)),
      ],
    );
  }

  Widget _milestoneCard(String label, String big, String sub, Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: YuYuYuAssets.blossomTextSecondary,
            ),
          ),
          Text(
            big,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: YuYuYuAssets.shinjuGold,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTop5Card(String title, List<WrappedMediaEntry> items, Color accent) {
    return _glassBox(
      accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                items.isEmpty ? 'No entries' : 'Top ${items.length}',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada judul di periode ini',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(items.length, (i) {
                final item = items[i];
                final isFirst = i == 0;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == items.length - 1 ? 0 : 6),
                    child: Column(
                      children: [
                        Text(
                          isFirst ? '★ #1' : '${i + 1}',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: isFirst ? YuYuYuAssets.shinjuGold : accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        AspectRatio(
                          aspectRatio: 0.72,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isFirst
                                    ? YuYuYuAssets.shinjuGold
                                    : Colors.white.withValues(alpha: 0.16),
                                width: isFirst ? 1.8 : 1.0,
                              ),
                              color: YuYuYuAssets.twilightInput,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: item.coverUrl != null
                                ? AppNetworkImage(
                                    imageUrl: item.coverUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: Text(
                                      item.preferredTitle(titleLanguage),
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildMediaStatsCard({
    required String title,
    required int primaryCount,
    required String primaryLabel,
    required int primaryDelta,
    required int subCount,
    required String subLabel,
    required int subDelta,
    required int dropped,
    required int paused,
    required double meanScore,
    required Color accent,
  }) {
    String fmtDelta(int d) {
      if (summary.year == null) return 'All-Time';
      final sign = d >= 0 ? '+' : '';
      return '$sign$d vs ${summary.prevPeriodLabel}';
    }

    return _glassBox(
      accent,
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$subCount',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: accent,
                  ),
                ),
                Text(
                  '$subLabel (${fmtDelta(subDelta)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$primaryCount',
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$primaryLabel (${fmtDelta(primaryDelta)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$dropped Dropped',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: YuYuYuAssets.blossomTextSecondary,
                ),
              ),
              Text(
                '$paused Paused',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: YuYuYuAssets.blossomTextSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                meanScore > 0 ? '${meanScore.toStringAsFixed(1)}%' : '-',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
              const Text(
                'Mean Score',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: YuYuYuAssets.blossomTextSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTagCloudCard(Color accent) {
    return _glassBox(
      accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Tags Cloud',
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          if (summary.topTags.isEmpty)
            const Text(
              'Belum ada tag dominan di periode ini.',
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11,
                color: YuYuYuAssets.blossomTextSecondary,
              ),
            )
          else
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: List.generate(summary.topTags.length, (i) {
                final tag = summary.topTags[i];
                final color = i % 3 == 0
                    ? accent
                    : (i % 3 == 1
                        ? YuYuYuAssets.shinjuGold
                        : YuYuYuAssets.blossomTextPrimary);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.28)),
                  ),
                  child: Text(
                    tag.name,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: tag.tier == 3 ? 12.5 : (tag.tier == 2 ? 11.5 : 10.5),
                      fontWeight: tag.tier >= 2 ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildFirstLastCard(Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'First & Last',
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _miniLabeledCover(summary.firstCompleted, 'First', accent)),
              const SizedBox(width: 6),
              Expanded(child: _miniLabeledCover(summary.lastCompleted, 'Last', YuYuYuAssets.shinjuGold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniLabeledCover(WrappedMediaEntry? entry, String label, Color accent) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 0.72,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: accent.withValues(alpha: 0.4)),
              color: YuYuYuAssets.twilightInput,
            ),
            clipBehavior: Clip.antiAlias,
            child: entry?.coverUrl != null
                ? AppNetworkImage(imageUrl: entry!.coverUrl!, fit: BoxFit.cover)
                : const Icon(Icons.auto_stories_rounded, size: 18, color: Colors.white38),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        ),
      ],
    );
  }

  Widget _buildHottestTakeCard(Color accent) {
    final ht = summary.hottestTake;
    final sign = ht != null && ht.scoreDiff >= 0 ? '+' : '';
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hottest Take',
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (ht == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Need rated titles',
                style: TextStyle(fontSize: 10.5, color: YuYuYuAssets.blossomTextSecondary),
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: AspectRatio(
                    aspectRatio: 0.72,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.55)),
                        color: YuYuYuAssets.twilightInput,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ht.entry.coverUrl != null
                          ? AppNetworkImage(imageUrl: ht.entry.coverUrl!, fit: BoxFit.cover)
                          : const Icon(Icons.whatshot_rounded, size: 16, color: Colors.white54),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$sign${ht.scoreDiff}',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: accent,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ht.entry.preferredTitle(titleLanguage),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: YuYuYuAssets.blossomTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
