import 'package:flutter/material.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../data/wrapped_models.dart';
import '../../data/wrapped_theme_profile.dart';
import 'wrapped_charts.dart';

class WrappedBentoPoster extends StatelessWidget {
  final WrappedSummary summary;
  final YuYuYuHeroine hero;
  final WrappedThemeProfile? themeProfile;
  final bool isWidescreen;
  final String titleLanguage;

  const WrappedBentoPoster({
    super.key,
    required this.summary,
    required this.hero,
    this.themeProfile,
    required this.isWidescreen,
    this.titleLanguage = 'ROMAJI',
  });

  WrappedThemeProfile get _p =>
      themeProfile ?? WrappedThemeProfile.fromYuYuYu(hero);

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final accent = p.accent;
    final content = Container(
      width: isWidescreen ? 1280.0 : 540.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.6),
        gradient: RadialGradient(
          center: const Alignment(0.75, -0.75),
          radius: 1.35,
          colors: [
            accent.withValues(alpha: 0.24),
            p.surface,
            p.bg,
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
              padding: EdgeInsets.all(isWidescreen ? 16 : 12),
              child: isWidescreen
                  ? _buildWidescreenBody(accent)
                  : _buildPortraitBody(accent),
            ),
          ],
        ),
      ),
    );

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: content,
    );
  }

  Widget _buildBannerHeader(Color accent) {
    final p = _p;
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
            )
          else if (p.usesCircularAvatar)
            Positioned.fill(
              child: Opacity(
                opacity: 0.42,
                child: Image.asset(
                  p.backdropAsset,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.15, -0.35),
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
                    p.bg.withValues(alpha: 0.35),
                    p.surface.withValues(alpha: 0.85),
                    p.bg,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              isWidescreen ? 20 : 16,
              isWidescreen ? 16 : 16,
              isWidescreen ? 20 : 14,
              isWidescreen ? 16 : 14,
            ),
            child: isWidescreen
                ? _buildWidescreenHeaderRow(accent)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildUserAvatarBox(p, size: 56),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildUserIdentityBlock(p, accent, isWide: false),
                          ),
                          const SizedBox(width: 8),
                          _buildCompanionBadge(p),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildQuotePill(p, accent, maxLines: 2),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatarBox(WrappedThemeProfile p, {required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size >= 64 ? 18 : 16),
        border: Border.all(color: p.secondaryAccent, width: 2),
        color: p.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: summary.avatarUrl != null && summary.avatarUrl!.isNotEmpty
          ? AppNetworkImage(
              imageUrl: summary.avatarUrl!,
              fit: BoxFit.cover,
            )
          : const Icon(Icons.person_rounded, color: Colors.white70),
    );
  }

  Widget _buildUserIdentityBlock(
    WrappedThemeProfile p,
    Color accent, {
    required bool isWide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              summary.userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isWide ? 22 : 18,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2.5),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                p.resolvePersonaTitle(summary),
                style: TextStyle(
                  fontSize: isWide ? 10.5 : 10,
                  fontWeight: FontWeight.w900,
                  color: p.onAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${p.titlePrefix} ${summary.periodWithScopeLabel}  •  ${p.shortName}',
              maxLines: 1,
              style: TextStyle(
                fontSize: isWide ? 12.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: p.secondaryAccentSoft,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuotePill(
    WrappedThemeProfile p,
    Color accent, {
    required int maxLines,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.card.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        p.usesCircularAvatar
            ? '${p.shareEmoji} ${p.shortName}: ${p.greeting}  •  ${p.chapterLabel}'
            : '💬 ${hero.shortName}: "${hero.cuteGreeting}"  •  ${hero.chapterLabel}',
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
    );
  }

  Widget _buildCompanionBadge(WrappedThemeProfile p) {
    return SizedBox(
      width: 82,
      height: 68,
      child: p.usesCircularAvatar
          ? Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerRight,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.secondaryAccent,
                      width: 1.8,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      p.primaryAsset,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  bottom: 2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: p.secondaryAccent,
                        width: 1.2,
                      ),
                    ),
                    child: p.isMadoka
                        ? MadokaSoulGemGlyph(
                            size: 13,
                            color: p.accent,
                          )
                        : PriPriGearCrestGlyph(
                            size: 13,
                            color: p.accent,
                          ),
                  ),
                ),
              ],
            )
          : Stack(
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
    );
  }

  Widget _buildWidescreenHeaderRow(Color accent) {
    final p = _p;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildUserAvatarBox(p, size: 64),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildUserIdentityBlock(p, accent, isWide: true),
              const SizedBox(height: 6),
              _buildQuotePill(p, accent, maxLines: 1),
            ],
          ),
        ),
        const SizedBox(width: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 118,
                child: _milestoneCard(
                  p.rankCardLabel,
                  summary.heroRank,
                  p.rankCardSubLabel,
                  accent,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 118,
                child: _milestoneCard(
                  p.fuelCardLongLabel,
                  '${summary.udonBowlsEquivalent} ${p.fuelEmoji}',
                  p.fuelCardSubLabel,
                  p.secondaryAccent,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 118,
                child: _milestoneCard(
                  summary.mediaScope.isMangaOnly ? 'Reread Lore' : 'Rewatch Lore',
                  '${summary.animeRewatches + summary.mangaRereads}×',
                  '${summary.daysWatched.toStringAsFixed(1)}d • ${summary.hoursWatched.round()}h',
                  accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        _buildCompanionBadge(p),
      ],
    );
  }

  Widget _buildWidescreenMediaColumn({
    required bool isAnime,
    required bool showSplitRow,
    required Color colAccent,
  }) {
    final topTitle = isAnime ? 'Top Anime' : 'Top Manga';
    final topItems = isAnime ? summary.topAnime : summary.topManga;
    final newItems = isAnime ? summary.topNewAnime : summary.topNewManga;
    final repeatItems =
        isAnime ? summary.topRewatchAnime : summary.topRereadManga;
    final leftTitle =
        isAnime ? 'Best New ${summary.year}' : 'New Manga ${summary.year}';
    final rightTitle =
        isAnime ? 'Rewatches ${summary.year}' : 'Rereads ${summary.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCompactStatsBar(
          title: isAnime ? 'Anime' : 'Manga',
          subCount: isAnime ? summary.episodesWatched : summary.chaptersRead,
          subLabel: isAnime ? 'Eps' : 'Chapters',
          subDelta: isAnime ? summary.episodesDelta : summary.chaptersDelta,
          primaryCount:
              isAnime ? summary.animeCompleted : summary.mangaCompleted,
          primaryLabel: 'Done',
          primaryDelta: isAnime
              ? summary.animeCompletedDelta
              : summary.mangaCompletedDelta,
          dropped: isAnime ? summary.animeDropped : summary.mangaDropped,
          paused: isAnime ? summary.animePaused : summary.mangaPaused,
          meanScore: isAnime ? summary.animeMeanScore : summary.mangaMeanScore,
          accent: colAccent,
        ),
        const SizedBox(height: 8),
        _buildTop5Card(topTitle, topItems, colAccent, maxSlots: 5),
        if (showSplitRow) ...[
          const SizedBox(height: 8),
          Expanded(
            child: (newItems.isNotEmpty || repeatItems.isNotEmpty)
                ? _buildSplitSection(
                    leftTitle: leftTitle,
                    leftItems: newItems,
                    leftAccent: const Color(0xFF67E8F9),
                    rightTitle: rightTitle,
                    rightItems: repeatItems,
                    rightAccent: _p.secondaryAccentSoft,
                    accent: colAccent,
                    splitSlots: 3,
                    isAnimeRow: isAnime,
                  )
                : _buildEraHighlightBox(colAccent, isAnimeRow: isAnime),
          ),
        ],
      ],
    );
  }

  Widget _buildWidescreenBody(Color accent) {
    final isBoth = summary.mediaScope == WrappedMediaScope.both;
    final isAnimeOnly = summary.mediaScope.isAnimeOnly;
    final showBothSplit = summary.year != null &&
        (summary.topNewAnime.isNotEmpty ||
            summary.topRewatchAnime.isNotEmpty ||
            summary.topNewManga.isNotEmpty ||
            summary.topRereadManga.isNotEmpty);

    final singleMediaAccent = isAnimeOnly ? accent : _p.secondaryAccent;
    final singleNewItems =
        isAnimeOnly ? summary.topNewAnime : summary.topNewManga;
    final singleRepeatItems =
        isAnimeOnly ? summary.topRewatchAnime : summary.topRereadManga;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Band 1 — Media Showcase (50:50 symmetric in Both, full-width in Anime/Manga)
        if (isBoth)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildWidescreenMediaColumn(
                    isAnime: true,
                    showSplitRow: showBothSplit,
                    colAccent: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildWidescreenMediaColumn(
                    isAnime: false,
                    showSplitRow: showBothSplit,
                    colAccent: _p.secondaryAccent,
                  ),
                ),
              ],
            ),
          )
        else ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 7,
                  child: _buildTop5Card(
                    isAnimeOnly ? 'Top Anime' : 'Top Manga',
                    isAnimeOnly ? summary.topAnime : summary.topManga,
                    singleMediaAccent,
                    maxSlots: 5,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: _buildMediaStatsCard(
                    title: isAnimeOnly ? 'Anime Stats' : 'Manga Stats',
                    primaryCount: isAnimeOnly
                        ? summary.animeCompleted
                        : summary.mangaCompleted,
                    primaryLabel: 'Completed',
                    primaryDelta: isAnimeOnly
                        ? summary.animeCompletedDelta
                        : summary.mangaCompletedDelta,
                    subCount: isAnimeOnly
                        ? summary.episodesWatched
                        : summary.chaptersRead,
                    subLabel: isAnimeOnly ? 'Eps Watched' : 'Chapters Read',
                    subDelta: isAnimeOnly
                        ? summary.episodesDelta
                        : summary.chaptersDelta,
                    dropped: isAnimeOnly
                        ? summary.animeDropped
                        : summary.mangaDropped,
                    paused: isAnimeOnly
                        ? summary.animePaused
                        : summary.mangaPaused,
                    meanScore: isAnimeOnly
                        ? summary.animeMeanScore
                        : summary.mangaMeanScore,
                    accent: singleMediaAccent,
                  ),
                ),
              ],
            ),
          ),
          if (summary.year != null &&
              (singleNewItems.isNotEmpty || singleRepeatItems.isNotEmpty)) ...[
            const SizedBox(height: 12),
            _buildSplitSection(
              leftTitle: isAnimeOnly
                  ? 'Best New ${summary.year}'
                  : 'New Manga ${summary.year}',
              leftItems: singleNewItems,
              leftAccent: const Color(0xFF67E8F9),
              rightTitle: isAnimeOnly
                  ? 'Rewatches ${summary.year}'
                  : 'Rereads ${summary.year}',
              rightItems: singleRepeatItems,
              rightAccent: _p.secondaryAccentSoft,
              accent: singleMediaAccent,
              splitSlots: 5,
              isAnimeRow: isAnimeOnly,
            ),
          ],
        ],
        const SizedBox(height: 12),
        // Band 2 — Activity Pulse + Pace | First/Last + Hottest Take + Monthly | Genre Radar
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 34,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPulseList(accent, compactGrid: true, gridCols: 2),
                    const SizedBox(height: 10),
                    Expanded(child: _buildStudiosAndBingeCard(accent)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 38,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 5, child: _buildFirstLastCard(accent)),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 6,
                            child: _buildHottestTakeCard(accent, compact: false),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: _glassBox(
                        accent,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            WrappedDualLineChart(
                              current: summary.monthlyActivityCurrent,
                              previous: summary.monthlyActivityPrev,
                              accentColor: accent,
                              currentLabel: summary.periodLabel,
                              previousLabel: summary.prevPeriodLabel,
                              height: 136,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 28,
                child: _glassBox(
                  accent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      WrappedGenreRadarChart(
                        axes: summary.radarAxes,
                        current: summary.genreRadarCurrent,
                        previous: summary.genreRadarPrev,
                        accentColor: accent,
                        currentLabel: summary.periodLabel,
                        previousLabel: summary.prevPeriodLabel,
                        height: 244,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Band 3 — Equal-Height Analytics Strip
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 34,
                child: _buildSectionChartBox(
                  'Format Breakdown',
                  accent,
                  WrappedFormatDonutChart(
                    slices: summary.formatBreakdown,
                    accentColor: accent,
                    diameter: 96,
                  ),
                  centerChild: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 34,
                child: _buildSectionChartBox(
                  'Score Distribution',
                  accent,
                  WrappedScoreHistogram(
                    bins: summary.scoreHistogram,
                    accentColor: accent,
                    height: 100,
                  ),
                  centerChild: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 32,
                child: _buildTagCloudCard(accent, maxTags: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildPosterFooter(accent),
      ],
    );
  }

  Widget _buildPortraitBody(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMilestoneRow(accent),
        const SizedBox(height: 8),
        _buildPulseList(accent, compactGrid: true),
        const SizedBox(height: 8),
        if (summary.mediaScope.includesAnime) ...[
          _buildCompactStatsBar(
            title: 'Anime',
            subCount: summary.episodesWatched,
            subLabel: 'Eps',
            subDelta: summary.episodesDelta,
            primaryCount: summary.animeCompleted,
            primaryLabel: 'Done',
            primaryDelta: summary.animeCompletedDelta,
            dropped: summary.animeDropped,
            paused: summary.animePaused,
            meanScore: summary.animeMeanScore,
            accent: accent,
          ),
          const SizedBox(height: 6),
          _buildTop5Card('Top Anime', summary.topAnime, accent, maxSlots: 5),
          if (summary.year != null &&
              (summary.topNewAnime.isNotEmpty || summary.topRewatchAnime.isNotEmpty)) ...[
            const SizedBox(height: 6),
            _buildSplitSection(
              leftTitle: 'Best New ${summary.year}',
              leftItems: summary.topNewAnime,
              leftAccent: const Color(0xFF67E8F9),
              rightTitle: 'Rewatches ${summary.year}',
              rightItems: summary.topRewatchAnime,
              rightAccent: _p.secondaryAccentSoft,
              accent: accent,
              splitSlots: 3,
              isAnimeRow: true,
            ),
          ],
        ],
        if (summary.mediaScope == WrappedMediaScope.both)
          const SizedBox(height: 8),
        if (summary.mediaScope.includesManga) ...[
          _buildCompactStatsBar(
            title: 'Manga',
            subCount: summary.chaptersRead,
            subLabel: 'Chapters',
            subDelta: summary.chaptersDelta,
            primaryCount: summary.mangaCompleted,
            primaryLabel: 'Done',
            primaryDelta: summary.mangaCompletedDelta,
            dropped: summary.mangaDropped,
            paused: summary.mangaPaused,
            meanScore: summary.mangaMeanScore,
            accent: _p.secondaryAccent,
          ),
          const SizedBox(height: 6),
          _buildTop5Card('Top Manga', summary.topManga, _p.secondaryAccent, maxSlots: 5),
          if (summary.year != null &&
              (summary.topNewManga.isNotEmpty || summary.topRereadManga.isNotEmpty)) ...[
            const SizedBox(height: 6),
            _buildSplitSection(
              leftTitle: 'New Manga ${summary.year}',
              leftItems: summary.topNewManga,
              leftAccent: const Color(0xFF67E8F9),
              rightTitle: 'Rereads ${summary.year}',
              rightItems: summary.topRereadManga,
              rightAccent: _p.secondaryAccentSoft,
              accent: _p.secondaryAccent,
              splitSlots: 3,
              isAnimeRow: false,
            ),
          ],
        ],
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildFirstLastCard(accent)),
              const SizedBox(width: 8),
              Expanded(child: _buildHottestTakeCard(accent)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _glassBox(
                  accent,
                  padding: const EdgeInsets.all(10),
                  child: WrappedDualLineChart(
                    current: summary.monthlyActivityCurrent,
                    previous: summary.monthlyActivityPrev,
                    accentColor: accent,
                    currentLabel: summary.periodLabel,
                    previousLabel: summary.prevPeriodLabel,
                    height: 118,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _glassBox(
                  accent,
                  padding: const EdgeInsets.all(10),
                  child: WrappedGenreRadarChart(
                    axes: summary.radarAxes,
                    current: summary.genreRadarCurrent,
                    previous: summary.genreRadarPrev,
                    accentColor: accent,
                    currentLabel: summary.periodLabel,
                    previousLabel: summary.prevPeriodLabel,
                    height: 146,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionChartBox(
                      'Format Breakdown',
                      accent,
                      WrappedFormatDonutChart(
                        slices: summary.formatBreakdown,
                        accentColor: accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _buildStudiosAndBingeCard(accent)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionChartBox(
                      'Score Distribution',
                      accent,
                      WrappedScoreHistogram(
                        bins: summary.scoreHistogram,
                        accentColor: accent,
                        height: 76,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _buildTagCloudCard(accent, maxTags: 8)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildPosterFooter(accent),
      ],
    );
  }

  Widget _glassBox(Color accent, {required Widget child, EdgeInsets padding = const EdgeInsets.all(11)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _p.card.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: child,
    );
  }

  Widget _buildPulseList(
    Color accent, {
    required bool compactGrid,
    int gridCols = 4,
  }) {
    final items = <(String, String)>[
      (
        'Days Active',
        summary.year == null
            ? '${summary.daysActive} Days'
            : '${summary.daysActive}/${summary.totalDaysInPeriod}',
      ),
      ('Peak Day', summary.mostActiveDayLabel),
      ('Posts', '${summary.statusPostsCount}'),
      ('Messages', '${summary.messagesReceivedCount}'),
      ('List Acts', '${summary.listActivityCount}'),
      (_p.vibeLabel, _p.resolveSociabilityLabel(summary)),
      (_p.clearanceLabel, _p.resolvePurificationLabel(summary)),
      (
        'Top Fan',
        summary.biggestFanLikes > 0
            ? '${summary.biggestFanName} (${summary.biggestFanLikes}♥)'
            : summary.biggestFanName,
      ),
    ];

    if (!compactGrid) {
      return Column(
        children: items.map((kv) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: _glassBox(
              accent,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Text(
                    kv.$1,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: _p.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          kv.$2,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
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

    // Responsive gridCols × rows grid (4×2 in Portrait, 2×4 in Widescreen)
    final rowCount = (items.length / gridCols).ceil();
    return Column(
      children: [
        for (int row = 0; row < rowCount; row++)
          Padding(
            padding: EdgeInsets.only(bottom: row == rowCount - 1 ? 0 : 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(gridCols, (col) {
                  final idx = row * gridCols + col;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: col == gridCols - 1 ? 0 : 6),
                      child: idx < items.length
                          ? _pulsePill(items[idx].$1, items[idx].$2, accent)
                          : const SizedBox.shrink(),
                    ),
                  );
                }),
              ),
            ),
          ),
      ],
    );
  }

  Widget _pulsePill(String k, String v, Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              k,
              maxLines: 1,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: _p.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 1),
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                v,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneRow(Color accent) {
    return Row(
      children: [
        Expanded(child: _milestoneCard(_p.rankCardLabel, summary.heroRank, 'Grade', accent)),
        const SizedBox(width: 6),
        Expanded(
          child: _milestoneCard(
            _p.fuelCardLabel,
            '${summary.udonBowlsEquivalent}${_p.fuelEmoji}',
            _p.fuelUnit,
            _p.secondaryAccent,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _milestoneCard(
            summary.mediaScope.isMangaOnly ? 'Reread' : 'Rewatch',
            '${summary.animeRewatches + summary.mangaRereads}×',
            '${summary.daysWatched.toStringAsFixed(1)}d • ${summary.hoursWatched.round()}h',
            accent,
          ),
        ),
      ],
    );
  }

  Widget _milestoneCard(String label, String big, String sub, Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _p.textSecondary,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              big,
              maxLines: 1,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: _p.secondaryAccent,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              sub,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitSection({
    required String leftTitle,
    required List<WrappedMediaEntry> leftItems,
    required Color leftAccent,
    required String rightTitle,
    required List<WrappedMediaEntry> rightItems,
    required Color rightAccent,
    required Color accent,
    required int splitSlots,
    required bool isAnimeRow,
  }) {
    final hasLeft = leftItems.isNotEmpty;
    final hasRight = rightItems.isNotEmpty;
    if (hasLeft && hasRight) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildTop5Card(
                leftTitle,
                leftItems,
                leftAccent,
                maxSlots: splitSlots,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTop5Card(
                rightTitle,
                rightItems,
                rightAccent,
                maxSlots: splitSlots,
              ),
            ),
          ],
        ),
      );
    }
    // Single active side: pair with compact highlight box so posters stay proportional.
    final activeTitle = hasLeft ? leftTitle : rightTitle;
    final activeItems = hasLeft ? leftItems : rightItems;
    final activeAccent = hasLeft ? leftAccent : rightAccent;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 6,
            child: _buildTop5Card(
              activeTitle,
              activeItems,
              activeAccent,
              maxSlots: splitSlots,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: _buildEraHighlightBox(accent, isAnimeRow: isAnimeRow),
          ),
        ],
      ),
    );
  }

  Widget _buildEraHighlightBox(Color accent, {required bool isAnimeRow}) {
    final heading = isAnimeRow ? 'Pace & Timeline' : 'Release & Volume';
    final statA = isAnimeRow
        ? ('Fastest Binge', summary.fastestBingeLabel)
        : ('Volumes Read', '${summary.volumesRead} Vols');
    final statB = isAnimeRow
        ? ('Backlog Survivor', summary.backlogSurvivorLabel)
        : ('Classic / Latest', summary.oldestTitleLabel);

    return _glassBox(
      accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            heading,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            statA.$1,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _p.textSecondary,
            ),
          ),
          Text(
            statA.$2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            statB.$1,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _p.textSecondary,
            ),
          ),
          Text(
            statB.$2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionChartBox(
    String title,
    Color accent,
    Widget child, {
    bool centerChild = false,
  }) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: centerChild ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          if (centerChild) Expanded(child: Center(child: child)) else child,
        ],
      ),
    );
  }

  Widget _buildStudiosAndBingeCard(Color accent) {
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            summary.mediaScope.isMangaOnly && summary.topStudios.isEmpty
                ? 'Reading Pace & Era'
                : 'Top Studios & Pace',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (summary.topStudios.isNotEmpty) ...[
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: summary.topStudios.take(4).map((studio) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    studio,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 7),
          ],
          Text(
            '⚡ ${summary.fastestBingeLabel}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '🐢 ${summary.backlogSurvivorLabel}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _p.textSecondary,
            ),
          ),
          if (summary.oldestTitleLabel != '-' && summary.oldestTitleLabel.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              '🕰️ ${summary.oldestTitleLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: _p.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPosterFooter(Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${_p.shareEmoji} ${_p.footerLinePrefix} ${summary.periodWithScopeLabel}  •  ${summary.userName}  •  ${_p.name}',
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _p.secondaryAccentSoft.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTop5Card(
    String title,
    List<WrappedMediaEntry> items,
    Color accent, {
    int maxSlots = 5,
  }) {
    final shown = items.take(maxSlots).toList();
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                shown.isEmpty ? 'No entries' : 'Top ${shown.length}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No titles recorded for this period',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _p.textSecondary,
                  ),
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(maxSlots, (i) {
                if (i >= shown.length) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == maxSlots - 1 ? 0 : 6),
                      child: const SizedBox.shrink(),
                    ),
                  );
                }
                final item = shown[i];
                final isFirst = i == 0;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == maxSlots - 1 ? 0 : 6),
                    child: Column(
                      children: [
                        Text(
                          isFirst ? '★ #1' : '${i + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: isFirst ? _p.secondaryAccent : accent,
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
                                    ? _p.secondaryAccent
                                    : Colors.white.withValues(alpha: 0.16),
                                width: isFirst ? 1.8 : 1.0,
                              ),
                              color: _p.input,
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

  String _fmtShortDelta(int d) {
    if (summary.year == null) return 'All-Time';
    final sign = d >= 0 ? '+' : '';
    final prev = summary.prevPeriodLabel;
    final shortPrev = prev.length == 4 ? prev.substring(2) : prev;
    return '$sign$d vs $shortPrev';
  }

  Widget _buildCompactStatsBar({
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
    return _glassBox(
      accent,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$subCount $subLabel',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _fmtShortDelta(subDelta),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$primaryCount $primaryLabel',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _fmtShortDelta(primaryDelta),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  meanScore > 0 ? '${meanScore.toStringAsFixed(1)}% Mean' : '- Mean',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: _p.secondaryAccent,
                  ),
                ),
              ),
              Text(
                '${dropped}D · ${paused}P',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: _p.textSecondary,
                ),
              ),
            ],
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
    Widget deltaPill(int d) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _fmtShortDelta(d),
            maxLines: 1,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
      );
    }

    return _glassBox(
      accent,
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: _p.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      '$subCount',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(child: deltaPill(subDelta)),
                  ],
                ),
                Text(
                  subLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _p.textSecondary,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Text(
                      '$primaryCount',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(child: deltaPill(primaryDelta)),
                  ],
                ),
                Text(
                  primaryLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$dropped Dropped',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _p.textSecondary,
                ),
              ),
              Text(
                '$paused Paused',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                meanScore > 0 ? '${meanScore.toStringAsFixed(1)}%' : '-',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _p.secondaryAccent,
                ),
              ),
              Text(
                'Mean Score',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _p.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTagCloudCard(Color accent, {int maxTags = 14}) {
    final shownTags = summary.topTags.take(maxTags).toList();
    return _glassBox(
      accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Tags Cloud',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (shownTags.isEmpty)
            Text(
              'No dominant tags for this period.',
              style: TextStyle(
                fontSize: 11,
                color: _p.textSecondary,
              ),
            )
          else
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: List.generate(shownTags.length, (i) {
                final tag = shownTags[i];
                final color = i % 3 == 0
                    ? accent
                    : (i % 3 == 1
                        ? _p.secondaryAccent
                        : _p.textPrimary);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.28)),
                  ),
                  child: Text(
                    tag.name,
                    style: TextStyle(
                      fontSize: tag.tier == 3 ? 11.5 : (tag.tier == 2 ? 10.5 : 9.5),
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
              Expanded(child: _miniLabeledCover(summary.lastCompleted, 'Last', _p.secondaryAccent)),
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
              color: _p.input,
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
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        ),
      ],
    );
  }

  Widget _buildHottestTakeCard(Color accent, {bool compact = false}) {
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
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (ht == null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Need rated titles',
                style: TextStyle(fontSize: 10.5, color: _p.textSecondary),
              ),
            )
          else
            Expanded(
              child: Center(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: compact ? 38 : 68,
                      child: AspectRatio(
                        aspectRatio: 0.72,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: _p.secondaryAccent.withValues(alpha: 0.55),
                            ),
                            color: _p.input,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ht.entry.coverUrl != null
                              ? AppNetworkImage(imageUrl: ht.entry.coverUrl!, fit: BoxFit.cover)
                              : const Icon(Icons.whatshot_rounded, size: 18, color: Colors.white54),
                        ),
                      ),
                    ),
                    SizedBox(width: compact ? 7 : 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$sign${ht.scoreDiff}',
                            style: TextStyle(
                              fontSize: compact ? 16 : 22,
                              fontWeight: FontWeight.w900,
                              color: accent,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ht.entry.preferredTitle(titleLanguage),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 9.2 : 11.0,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${ht.entry.normalizedScore.round()}% vs ${ht.entry.globalAverageScore}% avg',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: _p.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
