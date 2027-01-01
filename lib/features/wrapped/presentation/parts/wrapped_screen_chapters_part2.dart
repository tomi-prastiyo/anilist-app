part of '../wrapped_screen.dart';

extension _WrappedScreenChaptersPart2 on _WrappedScreenState {
  Widget _buildRadarChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final topPairs = <({String axis, double val})>[
      for (int i = 0; i < summary.radarAxes.length && i < summary.genreRadarCurrent.length; i++)
        (axis: summary.radarAxes[i], val: summary.genreRadarCurrent[i]),
    ]..sort((a, b) => b.val.compareTo(a.val));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('12-AXIS GENRE AURA', accent),
        const Text(
          'Your Taste Constellation',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.56).clamp(0.0, 1.0),
                    );
              return WrappedGenreRadarChart(
                axes: summary.radarAxes,
                current: summary.genreRadarCurrent,
                previous: summary.genreRadarPrev,
                accentColor: accent,
                currentLabel: summary.periodLabel,
                previousLabel: summary.prevPeriodLabel,
                height: 215,
                animationProgress: prog,
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: topPairs.take(3).map((p) {
            return YtmGlassSurface(
              borderColor: _pGold,
              borderRadius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                '${p.axis} ${p.val.round()}%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: _pGold,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFormatsAndTagsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('FORMATS & TOP TAGS', accent),
        const Text(
          'What Defined Your Picks',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        YtmGlassSurface(
          borderColor: accent,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.52).clamp(0.0, 1.0),
                    );
              return WrappedFormatDonutChart(
                slices: summary.formatBreakdown,
                accentColor: accent,
                animationProgress: prog,
              );
            },
          ),
        ),
        if (summary.topTags.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: _pGold,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: summary.topTags.take(10).map((t) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: t.tier == 3
                          ? _pGold.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    '#${t.name}',
                    style: TextStyle(
                      fontSize: t.tier == 3 ? 12.5 : 11,
                      fontWeight: FontWeight.w700,
                      color: t.tier == 3 ? _pGold : Colors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScoresAndStudiosChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final tensCount = summary.scoreHistogram.length == 10 ? summary.scoreHistogram[9] : 0;
    final meanScore = summary.primaryMeanScore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(
          summary.mediaScope.isMangaOnly && summary.topStudios.isEmpty
              ? 'SCORES'
              : 'SCORES & STUDIOS',
          _pGold,
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            meanScore > 0
                ? '$tensCount× Score 10 • Mean ${meanScore.toStringAsFixed(1)}%'
                : 'Score Distribution',
            maxLines: 1,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 14),
        YtmGlassSurface(
          borderColor: _pGold,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.56).clamp(0.0, 1.0),
                    );
              return WrappedScoreHistogram(
                bins: summary.scoreHistogram,
                accentColor: accent,
                height: 132,
                animationProgress: prog,
              );
            },
          ),
        ),
        if (summary.topStudios.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOP STUDIOS & PUBLISHERS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: _pTextSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: summary.topStudios.take(5).map((st) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: accent.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        st,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCollectionShowcaseChapter({
    required String eyebrow,
    required String title,
    required List<WrappedMediaEntry> items,
    required Color accent,
    required String titleLanguage,
    required bool snap,
  }) {
    final showcase = items.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(eyebrow, accent),
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < showcase.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: YtmGlassSurface(
              borderColor: i == 0 ? _pGold : accent,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      i == 0 ? '★1' : '#${i + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: i == 0 ? _pGold : accent,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 62,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: showcase[i].coverUrl != null
                          ? AppNetworkImage(imageUrl: showcase[i].coverUrl!, fit: BoxFit.cover)
                          : Container(color: Colors.white10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showcase[i].preferredTitle(titleLanguage),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (showcase[i].studios.isNotEmpty)
                          Text(
                            showcase[i].studios.first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${showcase[i].normalizedScore.round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: i == 0 ? _pGold : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTop5CrownChapter({
    required String eyebrow,
    required String title,
    required List<WrappedMediaEntry> items,
    required Color accent,
    required String titleLanguage,
    required bool snap,
  }) {
    final crown = items.first;
    final runners = items.skip(1).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(eyebrow, accent),
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        WrappedGoldShimmer(
          ambient: _ambientController,
          shimmerColor: _pGold,
          borderRadius: BorderRadius.circular(20),
          snap: snap,
          child: YtmGlassSurface(
            borderColor: _pGold,
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 112,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: crown.coverUrl != null
                        ? AppNetworkImage(imageUrl: crown.coverUrl!, fit: BoxFit.cover)
                        : Container(color: Colors.white10),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: _pGold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '👑 #1 CROWN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF160824),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        crown.preferredTitle(titleLanguage),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${crown.normalizedScore.round()}% • ${crown.studios.firstOrNull ?? crown.format}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _pGoldSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (runners.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: List.generate(4, (i) {
              if (i >= runners.length) {
                return const Expanded(child: SizedBox.shrink());
              }
              final r = runners[i];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 3 ? 0 : 8),
                  child: Column(
                    children: [
                      Text(
                        '#${i + 2}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AspectRatio(
                        aspectRatio: 0.70,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: r.coverUrl != null
                              ? AppNetworkImage(imageUrl: r.coverUrl!, fit: BoxFit.cover)
                              : Container(color: Colors.white10),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.preferredTitle(titleLanguage),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildMangaTotalsChapter(WrappedSummary summary, bool snap) {
    final gold = _pGold;
    final chDeltaPrefix = summary.chaptersDelta >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('MANGA READING JOURNEY • ${summary.periodLabel}', gold),
        const Text(
          'Your Manga Chapter',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: WrappedCountUpText(
                  animation: _slideAnimController,
                  value: summary.chaptersRead,
                  snap: snap,
                  style: TextStyle(
                    fontSize: 64,
                    height: 0.95,
                    fontWeight: FontWeight.w900,
                    color: gold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'CHAPTERS READ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: Colors.white,
                ),
              ),
              if (summary.year != null) ...[
                const SizedBox(height: 8),
                YtmGlassSurface(
                  borderColor: gold,
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    '$chDeltaPrefix${summary.chaptersDelta} vs ${summary.prevPeriodLabel}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: gold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Manga Done',
                '${summary.mangaCompleted}',
                '${summary.mangaRereads}× Reread',
                gold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Volumes',
                '${summary.volumesRead}',
                'Collected',
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Mean Score',
                summary.mangaMeanScore > 0
                    ? '${summary.mangaMeanScore.toStringAsFixed(1)}%'
                    : '-',
                '${summary.mangaDropped} Dropped',
                const Color(0xFFF4A9C8),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPersonaChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final profile = _resolveProfile(summary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _chapterEyebrow(
                    profile.personaEyebrow,
                    accent,
                  ),
                  Text(
                    profile.resolvePersonaTitle(summary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: profile.secondaryAccent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                summary.heroRank,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: profile.onSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: Row(
            children: [
              SizedBox(
                width: 94,
                height: 94,
                child: profile.usesCircularAvatar
                    ? Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: profile.secondaryAccent,
                                width: 1.8,
                              ),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                profile.primaryAsset,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: profile.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: profile.secondaryAccent,
                                  width: 1.2,
                                ),
                              ),
                              child: profile.isMadoka
                                  ? MadokaSoulGemGlyph(
                                      size: 13,
                                      color: profile.accent,
                                    )
                                  : PriPriGearCrestGlyph(
                                      size: 13,
                                      color: profile.accent,
                                    ),
                            ),
                          ),
                        ],
                      )
                    : Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Image.asset(hero.chibiAsset, width: 90, height: 90, fit: BoxFit.contain),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Image.asset(hero.fairyAsset, width: 38, height: 38, fit: BoxFit.contain),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: profile.secondaryAccent,
                      ),
                    ),
                    Text(
                      profile.usesCircularAvatar
                          ? profile.chapterLabel
                          : '${hero.chapterLabel} • ${hero.flowerMotif}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.resolvePersonaQuote(summary),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            children: [
              for (int i = 0; i < summary.rpgStats.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == summary.rpgStats.length - 1 ? 0 : 8,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              profile.resolveRpgStatLabel(summary.rpgStats[i].label),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${summary.rpgStats[i].value}/100',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: summary.rpgStats[i].value / 100.0,
                          minHeight: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _showHeroThemeSheet(summary),
          icon: const Icon(Icons.palette_rounded),
          label: Text(profile.personaButtonLabel),
          style: OutlinedButton.styleFrom(
            foregroundColor: profile.secondaryAccent,
            side: BorderSide(color: profile.secondaryAccent.withValues(alpha: 0.6)),
          ),
        ),
      ],
    );
  }

  int? _ownAuthenticatedUserId() {
    final authState = ref.watch(authControllerProvider);
    if (authState is Authenticated && authState.user.id == widget.userId) {
      return authState.user.id;
    }
    return null;
  }

  void _openPostToAniListSheet(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    int currentUserId,
  ) {
    HapticFeedback.selectionClick();
    if (_storyTimerController.isAnimating) {
      _storyTimerController.stop();
    }
    showWrappedPostToAniListSheet(
      context,
      summary: summary,
      hero: hero,
      themeProfile: _resolveProfile(summary),
      titleLanguage: titleLanguage,
      currentUserId: currentUserId,
    );
  }

  Widget _buildFinalePosterChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final ownUserId = _ownAuthenticatedUserId();
    final profile = _resolveProfile(summary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrappedGoldShimmer(
          ambient: _ambientController,
          shimmerColor: profile.secondaryAccent,
          borderRadius: BorderRadius.circular(24),
          snap: snap,
          child: SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: _showBentoView ? null : _posterBoundaryKey,
                child: WrappedBentoPoster(
                  summary: summary,
                  hero: hero,
                  themeProfile: profile,
                  isWidescreen: false,
                  titleLanguage: titleLanguage,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting ? null : () => _handleExport(share: false),
                icon: const Icon(Icons.download_rounded),
                label: Text(_isExporting ? 'Saving...' : 'Save PNG'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: profile.secondaryAccent,
                  side: BorderSide(color: profile.secondaryAccent.withValues(alpha: 0.6)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isExporting ? null : () => _handleExport(share: true),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: profile.accent,
                  foregroundColor: profile.onAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () => _handleBatchExport(
                          includeStorySlides: true,
                          includePortraitBento: true,
                          includeWidescreenBento: false,
                        ),
                icon: const Icon(Icons.download_for_offline_rounded, size: 18),
                label: const Text('Save All'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: profile.secondaryAccent,
                  side: BorderSide(
                    color: profile.secondaryAccent.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
            if (ownUserId != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isExporting
                      ? null
                      : () => _openPostToAniListSheet(
                            summary,
                            hero,
                            titleLanguage,
                            ownUserId,
                          ),
                  icon: const Icon(Icons.campaign_rounded, size: 18),
                  label: const Text('Post to AniList'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: profile.accent,
                    side: BorderSide(color: profile.accent.withValues(alpha: 0.65)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

}
