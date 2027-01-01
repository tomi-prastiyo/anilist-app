part of '../wrapped_screen.dart';

extension _WrappedScreenChaptersPart1 on _WrappedScreenState {
  Widget _buildCoverChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final profile = _resolveProfile(summary);
    return Column(
      children: [
        const SizedBox(height: 6),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.0,
          end: 0.45,
          snap: snap,
          child: YtmGlassSurface(
            borderColor: profile.secondaryAccent,
            borderRadius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              profile.coverEyebrow,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: profile.secondaryAccent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.12,
          end: 0.58,
          snap: snap,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${profile.titlePrefix} ${summary.periodWithScopeLabel}',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: profile.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${profile.partnerLabelPrefix}: ${profile.name} (${profile.groupLabel})',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: profile.accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.22,
          end: 0.72,
          beginScale: 0.85,
          snap: snap,
          child: Container(
            width: 178,
            height: 178,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(color: profile.secondaryAccent, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: profile.accent.withValues(alpha: 0.35),
                  blurRadius: 28,
                ),
              ],
            ),
            child: profile.usesCircularAvatar
                ? Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      ClipOval(
                        child: Image.asset(
                          profile.primaryAsset,
                          width: 164,
                          height: 164,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: profile.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: profile.secondaryAccent,
                              width: 1.5,
                            ),
                          ),
                          child: profile.isMadoka
                              ? MadokaSoulGemGlyph(
                                  size: 20,
                                  color: profile.accent,
                                )
                              : PriPriGearCrestGlyph(
                                  size: 20,
                                  color: profile.accent,
                                ),
                        ),
                      ),
                    ],
                  )
                : Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Image.asset(hero.chibiAsset, width: 144, height: 144, fit: BoxFit.contain),
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Image.asset(hero.fairyAsset, width: 56, height: 56, fit: BoxFit.contain),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 18),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.38,
          end: 0.85,
          snap: snap,
          child: YtmGlassSurface(
            borderColor: profile.accent,
            child: Text(
              profile.usesCircularAvatar
                  ? '${profile.shareEmoji} ${profile.greeting}\n${profile.motto}'
                  : '💬 "${hero.cuteGreeting}"\n${hero.clubTenet}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: profile.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimeTotalsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final deltaPrefix = summary.episodesDelta >= 0 ? '+' : '';
    final animeDeltaPrefix = summary.animeCompletedDelta >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('ANIME TOTALS • ${summary.periodLabel}', accent),
        const Text(
          'Your Journey Totals',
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
                  value: summary.episodesWatched,
                  snap: snap,
                  style: const TextStyle(
                    fontSize: 64,
                    height: 0.95,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'EPISODES WATCHED',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: _pGold,
                ),
              ),
              if (summary.year != null) ...[
                const SizedBox(height: 8),
                YtmGlassSurface(
                  borderColor: accent,
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    '$deltaPrefix${summary.episodesDelta} vs ${summary.prevPeriodLabel}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Anime Done',
                '${summary.animeCompleted}',
                summary.year != null
                    ? '$animeDeltaPrefix${summary.animeCompletedDelta} vs ${summary.prevPeriodLabel}'
                    : '${summary.animeDropped}D · ${summary.animePaused}P',
                accent,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Watch Time',
                '${summary.hoursWatched.round()}h',
                '${summary.daysWatched.toStringAsFixed(1)} Days',
                _pGold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Mean Score',
                summary.animeMeanScore > 0
                    ? '${summary.animeMeanScore.toStringAsFixed(1)}%'
                    : '-',
                '${summary.animeDropped} Dropped',
                const Color(0xFF67E8F9),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _glassMetricTile(String label, String value, String sub, Color color) {
    return YtmGlassSurface(
      borderColor: color,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              sub,
              maxLines: 1,
              style: TextStyle(
                fontSize: 9.5,
                color: _pTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUdonLoreChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    final totalRewatches = summary.animeRewatches + summary.mangaRereads;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(profile.udonEyebrow, profile.secondaryAccent),
        Text(
          profile.udonHeadline,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        YtmGlassSurface(
          borderColor: _pGold,
          child: Row(
            children: [
              Text(profile.fuelEmoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: WrappedCountUpText(
                        animation: _slideAnimController,
                        value: summary.udonBowlsEquivalent,
                        suffix: ' ${profile.fuelUnit}',
                        snap: snap,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: _pGold,
                        ),
                      ),
                    ),
                    Text(
                      profile.udonFlavorText,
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
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                profile.flightRouteLabel,
                '${summary.udonFlightsEquivalent}×',
                profile.flightRouteSubLabel,
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                summary.mediaScope.isMangaOnly ? 'Reread Lore' : 'Rewatch Lore',
                '$totalRewatches×',
                summary.mediaScope.isMangaOnly
                    ? 'Reread Loops 🔁'
                    : 'Completed Loops 🔁',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final pct = summary.totalDaysInPeriod > 0
        ? (summary.daysActive / summary.totalDaysInPeriod).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('CALENDAR RHYTHM', const Color(0xFF67E8F9)),
        const Text(
          'Your Active Footprint',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final gaugeProg = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.50).clamp(0.0, 1.0),
                    );
              return WrappedCircularGauge(
                progress: pct,
                animationProgress: gaugeProg,
                accentColor: accent,
                size: 170,
                centerChild: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WrappedCountUpText(
                          animation: _slideAnimController,
                          value: summary.daysActive,
                          snap: snap,
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '/ ${summary.totalDaysInPeriod} DAYS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _pGoldSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Peak Day',
                summary.mostActiveDayLabel,
                'Highest Progress',
                _pGold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'List Activity',
                '${summary.listActivityCount}',
                'Logged Updates',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSocialPulseChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(
          profile.socialEyebrow,
          accent,
        ),
        const Text(
          'Your Community Aura',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            children: [
              Text(
                'TOP FAN & SUPPORTER',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: _pGold,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  summary.biggestFanName,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${summary.biggestFanLikes}♥ Likes Given',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: profile.onAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                profile.vibeLabel,
                profile.resolveSociabilityLabel(summary),
                '${summary.statusPostsCount} Posts',
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                profile.clearanceLabel,
                profile.resolvePurificationLabel(summary),
                '${summary.messagesReceivedCount} Messages',
                _pGold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBookendsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('BOOKENDS • ${summary.periodLabel}', accent),
        const Text(
          'First & Last Completed',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _glassPosterCard(
                'FIRST COMPLETED',
                summary.firstCompleted,
                titleLanguage,
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _glassPosterCard(
                'LAST COMPLETED',
                summary.lastCompleted,
                titleLanguage,
                _pGold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _glassPosterCard(
    String label,
    WrappedMediaEntry? entry,
    String titleLanguage,
    Color color,
  ) {
    return YtmGlassSurface(
      borderColor: color,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 0.70,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: entry?.coverUrl != null
                  ? AppNetworkImage(imageUrl: entry!.coverUrl!, fit: BoxFit.cover)
                  : Container(
                      color: Colors.white.withValues(alpha: 0.08),
                      child: const Icon(Icons.movie_rounded, color: Colors.white54),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Center(
              child: Text(
                entry?.preferredTitle(titleLanguage) ?? '-',
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotTakeChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final ht = summary.hottestTake;
    final gp = summary.guiltyPleasure;
    final diffTxt =
        ht != null ? '${ht.scoreDiff >= 0 ? '+' : ''}${ht.scoreDiff} Diff' : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('UNAPOLOGETIC TASTE', _pGold),
        const Text(
          'Your Boldest Hottest Take',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        if (ht != null)
          YtmGlassSurface(
            borderColor: _pGold,
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 82,
                      height: 116,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ht.entry.coverUrl != null
                            ? AppNetworkImage(imageUrl: ht.entry.coverUrl!, fit: BoxFit.cover)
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
                            child: Text(
                              '🔥 $diffTxt',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF160824),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ht.entry.preferredTitle(titleLanguage),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _scoreBarRow('You', ht.entry.normalizedScore.round(), accent),
                const SizedBox(height: 6),
                _scoreBarRow('Global', ht.entry.globalAverageScore, Colors.white54),
              ],
            ),
          ),
        if (gp != null) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: accent,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Text('💎', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Guilty Pleasure: ${gp.preferredTitle(titleLanguage)} (${gp.normalizedScore.round()}%)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _scoreBarRow(String label, int score, Color color) {
    final frac = (score / 100.0).clamp(0.05, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$score%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('MONTHLY RHYTHM', accent),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Peak Month: ${summary.peakMonthLabel} (${summary.peakMonthCount})',
            maxLines: 1,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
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
              return WrappedDualLineChart(
                current: summary.monthlyActivityCurrent,
                previous: summary.monthlyActivityPrev,
                accentColor: accent,
                currentLabel: summary.periodLabel,
                previousLabel: summary.prevPeriodLabel,
                height: 186,
                animationProgress: prog,
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Peak Month',
                summary.peakMonthLabel,
                '${summary.peakMonthCount} Activity',
                _pGold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'Quietest Month',
                summary.quietMonthLabel,
                '${summary.quietMonthCount} Activity',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaceAndDecadesChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = _resolveProfile(summary).accent;
    final decEntries = summary.releaseDecades.entries.toList();
    final maxDec = decEntries.isEmpty
        ? 1
        : decEntries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('SPEED, PATIENCE & ERAS', const Color(0xFF67E8F9)),
        const Text(
          'Pace & Time Capsule',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '⚡ Fastest Binge: ${summary.fastestBingeLabel}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '🐢 Backlog Survivor: ${summary.backlogSurvivorLabel}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _pGoldSoft,
                ),
              ),
              if (summary.oldestTitleLabel != '-') ...[
                const SizedBox(height: 6),
                Text(
                  '🕰️ Classic: ${summary.oldestTitleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _pTextSecondary,
                  ),
                ),
              ],
              if (summary.newestTitleLabel != '-') ...[
                const SizedBox(height: 4),
                Text(
                  '✨ Latest: ${summary.newestTitleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _pTextSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (decEntries.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: _pGold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RELEASE DECADES',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: _pGold,
                  ),
                ),
                const SizedBox(height: 8),
                for (final e in decEntries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 46,
                          child: Text(
                            e.key,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: maxDec > 0 ? (e.value / maxDec).clamp(0.0, 1.0) : 0.0,
                              minHeight: 7,
                              backgroundColor: Colors.white.withValues(alpha: 0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.value}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

}
