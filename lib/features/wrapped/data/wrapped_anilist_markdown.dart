import '../../../core/constants/yuyuyu_assets.dart';
import 'wrapped_models.dart';
import 'wrapped_theme_profile.dart';

enum WrappedPostPreset {
  bento,
  full,
  compact,
}

/// Generates AniList-native Markdown/HTML cards from [WrappedSummary]
/// matching live AniList.co CSS and sanitizer rules: compact `460px` banner,
/// hybrid cover rows (`width="18%"` for 5-cover strips, `106`/`120`/`135` px for
/// 3/2/1-cover showcases), bold headings (`## ~~~**...**~~~`), centered quotes,
/// bullet-delimited metadata (` • `), 4-block `<code>` genre micro-bars, and
/// collapsible `~! ... !~` spoilers.
class WrappedAniListMarkdownBuilder {
  const WrappedAniListMarkdownBuilder._();

  static const Map<String, String> _formatLabels = {
    'TV': 'TV',
    'TV_SHORT': 'TV Short',
    'OVA': 'OVA',
    'ONA': 'ONA',
    'MOVIE': 'Movie',
    'SPECIAL': 'Special',
    'ONE_SHOT': 'One-Shot',
    'NOVEL': 'Novel',
    'MANGA': 'Manga',
    'MUSIC': 'Music',
  };

  static String formatCount(int value) {
    final neg = value < 0;
    final digits = value.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final revIdx = digits.length - i;
      if (i > 0 && revIdx % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return neg ? '-$buf' : buf.toString();
  }

  static String _escHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  static String _highResCover(String url) {
    return url.replaceFirst('/cover/medium/bx', '/cover/large/bx');
  }

  static String _mediaUrl(WrappedMediaEntry entry) {
    final segment = entry.type.toUpperCase() == 'MANGA' ? 'manga' : 'anime';
    return 'https://anilist.co/$segment/${entry.mediaId}';
  }

  static String _htmlLinkedTitle(WrappedMediaEntry entry, String titleLanguage) {
    return '<a href="${_escHtml(_mediaUrl(entry))}">${_escHtml(entry.preferredTitle(titleLanguage))}</a>';
  }

  static String _expandGenreLabel(String axis) =>
      WrappedCalculator.expandRadarAxis(axis);

  static String _formatFormatLabel(String raw) {
    final norm = raw.trim().toUpperCase().replaceAll(' ', '_');
    if (_formatLabels.containsKey(norm)) {
      return _formatLabels[norm]!;
    }
    final words = raw.trim().split(RegExp(r'[_\s]+'));
    return words
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String _coverWidthAttr(int count) {
    if (count >= 5) return '18%';
    if (count == 4) return '22%';
    if (count == 3) return '106';
    if (count == 2) return '120';
    return '135';
  }

  static String _genreBar(double percent) {
    final filled = (percent / 25.0).round().clamp(1, 4);
    return '${'▰' * filled}${'▱' * (4 - filled)}';
  }

  static bool _sameMediaIds(List<WrappedMediaEntry> a, List<WrappedMediaEntry> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].mediaId != b[i].mediaId) return false;
    }
    return true;
  }

  static String _fmtDeltaHtml(WrappedSummary summary, int delta) {
    if (summary.year == null) return '';
    final prev = summary.prevPeriodLabel;
    final shortPrev = prev.length == 4 ? prev.substring(2) : prev;
    final sign = delta >= 0 ? '+' : '';
    return " ($sign${formatCount(delta)} vs '$shortPrev)";
  }

  static void _appendDivider(StringBuffer buf) {
    buf.writeln();
    buf.writeln('---');
    buf.writeln();
  }

  static void _appendSpacer(StringBuffer buf) {
    buf.writeln('<br>');
    buf.writeln();
  }

  static void _appendCenteredHtml(StringBuffer buf, String innerHtml) {
    buf.writeln();
    buf.writeln('<center>$innerHtml</center>');
    buf.writeln();
  }

  static void _appendCoverRow(
    StringBuffer buf,
    List<WrappedMediaEntry> entries,
    String widthAttr, {
    int maxItems = 5,
  }) {
    final withCovers = entries
        .where((e) => (e.coverUrl?.trim().isNotEmpty ?? false) && e.mediaId > 0)
        .take(maxItems)
        .toList();
    if (withCovers.isEmpty) return;
    final html = withCovers
        .map((e) {
          final safeHref = _escHtml(_mediaUrl(e));
          final safeSrc = _escHtml(_highResCover(e.coverUrl!.trim()));
          return '<a href="$safeHref"><img width="$widthAttr" src="$safeSrc"></a>';
        })
        .join(' ');
    _appendCenteredHtml(buf, html);
  }

  static void _appendPodiumSection({
    required StringBuffer buf,
    required String heading,
    required List<WrappedMediaEntry> items,
    required List<WrappedMediaEntry> topReference,
    required String titleLanguage,
  }) {
    final shown = items.take(5).toList();
    if (shown.isEmpty) return;
    if (_sameMediaIds(shown, topReference.take(5).toList())) return;

    _appendSpacer(buf);
    buf.writeln('#### ~~~**$heading**~~~');
    _appendCoverRow(buf, shown, _coverWidthAttr(shown.length), maxItems: 5);
    _appendCenteredHtml(
      buf,
      shown.map((e) => _htmlLinkedTitle(e, titleLanguage)).join(' • '),
    );
  }

  static String build({
    required WrappedSummary summary,
    required YuYuYuHeroine hero,
    required String titleLanguage,
    WrappedThemeProfile? themeProfile,
    WrappedPostPreset preset = WrappedPostPreset.bento,
    bool includeManga = true,
    bool includeSpoilers = true,
    bool collapseAnalyticsInSpoiler = false,
    bool includeQuote = true,
    bool includeBanner = true,
  }) {
    final profile = themeProfile ?? WrappedThemeProfile.fromYuYuYu(hero);
    if (preset == WrappedPostPreset.bento) {
      return _buildBento(
        summary: summary,
        hero: hero,
        profile: profile,
        titleLanguage: titleLanguage,
        includeManga: includeManga,
        collapseAnalyticsInSpoiler: collapseAnalyticsInSpoiler,
        includeQuote: includeQuote,
        includeBanner: includeBanner,
      );
    }

    final isFull = preset == WrappedPostPreset.full;
    final buf = StringBuffer();

    if (isFull && includeBanner && (summary.bannerUrl?.trim().isNotEmpty ?? false)) {
      _appendCenteredHtml(
        buf,
        '<img width="460" src="${_escHtml(summary.bannerUrl!.trim())}">',
      );
      _appendSpacer(buf);
    }

    final isMangaOnly = summary.mediaScope.isMangaOnly;
    final includeAnime = summary.mediaScope.includesAnime;
    final effectiveIncludeManga =
        summary.mediaScope.includesManga && (includeManga || isMangaOnly);
    final periodHeading = summary.periodWithScopeLabel;

    _appendCenteredHtml(
      buf,
      '✦ <b>${_escHtml(profile.titlePrefix.toUpperCase())} ${_escHtml(periodHeading.toUpperCase())}</b> ✦',
    );
    buf.writeln('## ~~~**${summary.userName} • $periodHeading Recap**~~~');

    final primaryMean = summary.primaryMeanScore;
    final meanTxt = primaryMean > 0
        ? '${primaryMean.toStringAsFixed(1)}%'
        : '-';
    final kpiLine = isMangaOnly
        ? '<b>${formatCount(summary.chaptersRead)}</b> Chapters • '
            '<b>${formatCount(summary.volumesRead)}</b> Volumes • '
            '<b>${formatCount(summary.mangaCompleted)}</b> Done • '
            '<b>${_escHtml(meanTxt)}</b> Mean<br>'
            '${profile.fuelEmoji} <b>${formatCount(summary.udonBowlsEquivalent)}</b> ${profile.fuelMarkdownLabel} • '
            '🔁 <b>${formatCount(summary.mangaRereads)}×</b> Reread'
        : '<b>${formatCount(summary.episodesWatched)}</b> Eps • '
            '<b>${formatCount(summary.animeCompleted)}</b> Done • '
            '<b>${formatCount(summary.hoursWatched.round())}h</b> • '
            '<b>${_escHtml(meanTxt)}</b> Mean<br>'
            '${profile.fuelEmoji} <b>${formatCount(summary.udonBowlsEquivalent)}</b> ${profile.fuelMarkdownLabel} • '
            '🔁 <b>${formatCount(summary.animeRewatches + summary.mangaRereads)}×</b> Rewatch';
    final heroSections = <String>[
      '<b>${_escHtml(profile.name)}</b> • <i>${_escHtml(profile.resolvePersonaTitle(summary))}</i> • '
          '<b>Rank ${_escHtml(summary.heroRank)}</b>',
      if (isFull && includeQuote && profile.greeting.trim().isNotEmpty)
        '<i>${_escHtml(profile.usesCircularAvatar ? profile.greeting : '“${profile.greeting}”')}</i> — <b>${_escHtml(profile.shortName)}</b>',
      kpiLine,
    ];
    _appendCenteredHtml(buf, heroSections.join('<br><br>'));

    if (includeAnime && summary.topAnime.isNotEmpty) {
      _appendSpacer(buf);
      final shownAnime = summary.topAnime.take(5).toList();
      buf.writeln('#### ~~~**Top ${shownAnime.length} Anime**~~~');
      _appendCoverRow(
        buf,
        shownAnime,
        _coverWidthAttr(shownAnime.length),
        maxItems: 5,
      );
      final crown = shownAnime.firstOrNull;
      if (crown != null) {
        final scorePart = crown.normalizedScore > 0
            ? ' (${crown.normalizedScore.round()}%)'
            : '';
        _appendCenteredHtml(
          buf,
          '👑 <b>#1</b> • ${_htmlLinkedTitle(crown, titleLanguage)}$scorePart',
        );
      }
    }

    final hasManga = summary.chaptersRead > 0 ||
        summary.mangaCompleted > 0 ||
        summary.topManga.isNotEmpty;
    if (effectiveIncludeManga && (hasManga || isMangaOnly)) {
      if (includeAnime && summary.topAnime.isNotEmpty) {
        _appendSpacer(buf);
      }
      if (!isMangaOnly) {
        final mangaMean = summary.mangaMeanScore > 0
            ? ' • <b>${summary.mangaMeanScore.toStringAsFixed(1)}%</b> Mean'
            : '';
        _appendCenteredHtml(
          buf,
          '<b>📖 Manga</b> • <b>${formatCount(summary.chaptersRead)}</b> Chapters • '
          '<b>${formatCount(summary.volumesRead)}</b> Volumes • '
          '<b>${formatCount(summary.mangaCompleted)}</b> Done$mangaMean',
        );
      }
      if ((isFull || isMangaOnly) && summary.topManga.isNotEmpty) {
        final shownManga = summary.topManga.take(5).toList();
        if (isMangaOnly) {
          buf.writeln('#### ~~~**Top ${shownManga.length} Manga**~~~');
        }
        _appendCoverRow(
          buf,
          shownManga,
          _coverWidthAttr(shownManga.length),
          maxItems: 5,
        );
        if (isMangaOnly) {
          final crown = shownManga.firstOrNull;
          if (crown != null) {
            final scorePart = crown.normalizedScore > 0
                ? ' (${crown.normalizedScore.round()}%)'
                : '';
            _appendCenteredHtml(
              buf,
              '👑 <b>#1</b> • ${_htmlLinkedTitle(crown, titleLanguage)}$scorePart',
            );
          }
        }
      }
    }

    if (isFull && includeSpoilers) {
      final spoilerLines = <String>[];
      if (includeAnime && summary.topNewAnime.isNotEmpty && summary.year != null) {
        final titles = summary.topNewAnime
            .take(5)
            .map((e) => e.preferredTitle(titleLanguage))
            .join(', ');
        spoilerLines.add('**Best New ${summary.year}:** $titles');
      }
      if (includeAnime && summary.topRewatchAnime.isNotEmpty && summary.year != null) {
        final titles = summary.topRewatchAnime
            .take(5)
            .map((e) => e.preferredTitle(titleLanguage))
            .join(', ');
        spoilerLines.add('**Rewatches ${summary.year}:** $titles');
      }
      if (isMangaOnly && summary.topNewManga.isNotEmpty && summary.year != null) {
        final titles = summary.topNewManga
            .take(5)
            .map((e) => e.preferredTitle(titleLanguage))
            .join(', ');
        spoilerLines.add('**New Manga ${summary.year}:** $titles');
      }
      if (isMangaOnly && summary.topRereadManga.isNotEmpty && summary.year != null) {
        final titles = summary.topRereadManga
            .take(5)
            .map((e) => e.preferredTitle(titleLanguage))
            .join(', ');
        spoilerLines.add('**Rereads ${summary.year}:** $titles');
      }
      if (summary.topStudios.isNotEmpty) {
        spoilerLines.add('**Top Studios:** ${summary.topStudios.take(3).join(' • ')}');
      }
      final ht = summary.hottestTake;
      if (ht != null) {
        final diffPrefix = ht.scoreDiff >= 0 ? '+' : '';
        spoilerLines.add(
          '**Hottest Take:** ${ht.entry.preferredTitle(titleLanguage)} '
          '($diffPrefix${ht.scoreDiff}% vs Global)',
        );
      }
      if (summary.peakMonthCount > 0 || summary.daysActive > 0) {
        spoilerLines.add(
          '**Peak Month:** ${summary.peakMonthLabel} (${summary.peakMonthCount}) • '
          '**Active:** ${summary.daysActive}/${summary.totalDaysInPeriod} days',
        );
      }

      if (spoilerLines.isNotEmpty) {
        buf.writeln();
        buf.writeln('~! **✨ Extra Highlights**');
        for (final line in spoilerLines) {
          buf.writeln(line);
        }
        buf.writeln('!~');
      }
    }

    _appendDivider(buf);
    buf.write('<center>${profile.shareEmoji} <i>Crafted with Mankai</i></center>');
    return buf.toString();
  }

  static String _buildBento({
    required WrappedSummary summary,
    required YuYuYuHeroine hero,
    required WrappedThemeProfile profile,
    required String titleLanguage,
    required bool includeManga,
    required bool collapseAnalyticsInSpoiler,
    required bool includeQuote,
    required bool includeBanner,
  }) {
    final buf = StringBuffer();

    // 0. Optional Compact Hero Banner
    if (includeBanner && (summary.bannerUrl?.trim().isNotEmpty ?? false)) {
      _appendCenteredHtml(
        buf,
        '<img width="460" src="${_escHtml(summary.bannerUrl!.trim())}">',
      );
      _appendSpacer(buf);
    }

    final isMangaOnly = summary.mediaScope.isMangaOnly;
    final includeAnime = summary.mediaScope.includesAnime;
    final effectiveIncludeManga =
        summary.mediaScope.includesManga && (includeManga || isMangaOnly);
    final periodHeading = summary.periodWithScopeLabel;

    // 1. Editorial Hero Header & KPI Strip
    _appendCenteredHtml(
      buf,
      '✦ <b>${_escHtml(profile.titlePrefix.toUpperCase())} ${_escHtml(periodHeading.toUpperCase())}</b> ✦',
    );
    buf.writeln('## ~~~**${summary.userName} • $periodHeading Recap**~~~');

    final animeMeanTxt = summary.animeMeanScore > 0
        ? '${summary.animeMeanScore.toStringAsFixed(1)}%'
        : '-';
    final mangaMeanTxt = summary.mangaMeanScore > 0
        ? '${summary.mangaMeanScore.toStringAsFixed(1)}%'
        : '-';
    final bentoKpiLine = isMangaOnly
        ? '<b>${formatCount(summary.chaptersRead)}</b> Chapters • '
            '<b>${formatCount(summary.volumesRead)}</b> Volumes • '
            '<b>${formatCount(summary.mangaCompleted)}</b> Done • '
            '<b>${_escHtml(mangaMeanTxt)}</b> Mean<br>'
            '🏅 <b>${_escHtml(summary.heroRank)}</b> • '
            '${profile.fuelEmoji} <b>${formatCount(summary.udonBowlsEquivalent)}</b> ${profile.fuelMarkdownLabel} • '
            '🔁 <b>${formatCount(summary.mangaRereads)}×</b> Reread'
        : '<b>${formatCount(summary.episodesWatched)}</b> Eps • '
            '<b>${formatCount(summary.animeCompleted)}</b> Done • '
            '<b>${formatCount(summary.hoursWatched.round())}h</b> • '
            '<b>${_escHtml(animeMeanTxt)}</b> Mean<br>'
            '🏅 <b>${_escHtml(summary.heroRank)}</b> • '
            '${profile.fuelEmoji} <b>${formatCount(summary.udonBowlsEquivalent)}</b> ${profile.fuelMarkdownLabel} • '
            '🔁 <b>${formatCount(summary.animeRewatches + summary.mangaRereads)}×</b> Rewatch';
    final bentoHeroSections = <String>[
      '<b>${_escHtml(profile.name)}</b> • <i>${_escHtml(profile.resolvePersonaTitle(summary))}</i> • '
          '<b>Rank ${_escHtml(summary.heroRank)}</b>',
      if (includeQuote && profile.greeting.trim().isNotEmpty)
        '<i>${_escHtml(profile.usesCircularAvatar ? profile.greeting : '“${profile.greeting}”')}</i> — '
            '<b>${_escHtml(profile.shortName)}</b> • <i>${_escHtml(profile.chapterLabel)}</i>',
      bentoKpiLine,
    ];
    _appendCenteredHtml(buf, bentoHeroSections.join('<br><br>'));

    // Chapter 1 — Activity Pulse (2 balanced sub-blocks with uniform <br><br> gap)
    final daysActiveTxt = summary.year == null
        ? '${formatCount(summary.daysActive)} Days'
        : '${formatCount(summary.daysActive)}/${summary.totalDaysInPeriod}';
    final topFanTxt = summary.biggestFanLikes > 0
        ? '${summary.biggestFanName} (${summary.biggestFanLikes}♥)'
        : summary.biggestFanName;
    _appendDivider(buf);
    buf.writeln('### ~~~**ACTIVITY PULSE**~~~');
    _appendCenteredHtml(
      buf,
      '<b>${_escHtml(daysActiveTxt)}</b> Active • '
      '<b>${_escHtml(summary.mostActiveDayLabel)}</b> Peak • '
      '<b>${formatCount(summary.listActivityCount)}</b> Acts<br>'
      '<b>${formatCount(summary.statusPostsCount)}</b> Posts • '
      '<b>${formatCount(summary.messagesReceivedCount)}</b> Messages • '
      '<b>${_escHtml(profile.resolveSociabilityLabel(summary))}</b><br><br>'
      '<b>${_escHtml(profile.resolvePurificationLabel(summary))}</b><br>'
      'Top Fan: <b>${_escHtml(topFanTxt)}</b>',
    );

    // Chapter 2 — Anime Showcase
    if (includeAnime) {
      _appendDivider(buf);
      buf.writeln('### ~~~**ANIME SHOWCASE**~~~');
      _appendCenteredHtml(
        buf,
        '<b>${formatCount(summary.episodesWatched)}</b> Episodes${_fmtDeltaHtml(summary, summary.episodesDelta)} • '
        '<b>${formatCount(summary.animeCompleted)}</b> Completed${_fmtDeltaHtml(summary, summary.animeCompletedDelta)}<br>'
        'Mean <b>${_escHtml(animeMeanTxt)}</b> • ${formatCount(summary.animeDropped)} Dropped • ${formatCount(summary.animePaused)} Paused',
      );

      if (summary.topAnime.isNotEmpty) {
        _appendSpacer(buf);
        final shownAnime = summary.topAnime.take(5).toList();
        buf.writeln('#### ~~~**Top ${shownAnime.length} Anime**~~~');
        _appendCoverRow(
          buf,
          shownAnime,
          _coverWidthAttr(shownAnime.length),
          maxItems: 5,
        );
        final crown = shownAnime.firstOrNull;
        if (crown != null) {
          final scorePart = crown.normalizedScore > 0
              ? ' (${crown.normalizedScore.round()}%)'
              : '';
          _appendCenteredHtml(
            buf,
            '👑 <b>#1</b> • ${_htmlLinkedTitle(crown, titleLanguage)}$scorePart',
          );
        }
      }

      if (summary.year != null) {
        _appendPodiumSection(
          buf: buf,
          heading: 'Best New ${summary.year}',
          items: summary.topNewAnime,
          topReference: summary.topAnime,
          titleLanguage: titleLanguage,
        );
        _appendPodiumSection(
          buf: buf,
          heading: 'Rewatches ${summary.year}',
          items: summary.topRewatchAnime,
          topReference: summary.topAnime,
          titleLanguage: titleLanguage,
        );
      }
    }

    // Chapter 3 — Manga Showcase
    final hasManga = summary.chaptersRead > 0 ||
        summary.volumesRead > 0 ||
        summary.mangaCompleted > 0 ||
        summary.topManga.isNotEmpty;
    if (effectiveIncludeManga && (hasManga || isMangaOnly)) {
      _appendDivider(buf);
      buf.writeln('### ~~~**MANGA SHOWCASE**~~~');
      _appendCenteredHtml(
        buf,
        '<b>${formatCount(summary.chaptersRead)}</b> Chapters${_fmtDeltaHtml(summary, summary.chaptersDelta)} • '
        '<b>${formatCount(summary.volumesRead)}</b> Volumes • '
        '<b>${formatCount(summary.mangaCompleted)}</b> Completed${_fmtDeltaHtml(summary, summary.mangaCompletedDelta)}<br>'
        'Mean <b>${_escHtml(mangaMeanTxt)}</b> • ${formatCount(summary.mangaDropped)} Dropped • ${formatCount(summary.mangaPaused)} Paused',
      );

      if (summary.topManga.isNotEmpty) {
        _appendSpacer(buf);
        final shownManga = summary.topManga.take(5).toList();
        buf.writeln('#### ~~~**Top ${shownManga.length} Manga**~~~');
        _appendCoverRow(
          buf,
          shownManga,
          _coverWidthAttr(shownManga.length),
          maxItems: 5,
        );
        final crownManga = shownManga.firstOrNull;
        if (crownManga != null) {
          final scorePart = crownManga.normalizedScore > 0
              ? ' (${crownManga.normalizedScore.round()}%)'
              : '';
          _appendCenteredHtml(
            buf,
            '👑 <b>#1</b> • ${_htmlLinkedTitle(crownManga, titleLanguage)}$scorePart',
          );
        }
      }

      if (summary.year != null) {
        _appendPodiumSection(
          buf: buf,
          heading: 'New Manga ${summary.year}',
          items: summary.topNewManga,
          topReference: summary.topManga,
          titleLanguage: titleLanguage,
        );
        _appendPodiumSection(
          buf: buf,
          heading: 'Rereads ${summary.year}',
          items: summary.topRereadManga,
          topReference: summary.topManga,
          titleLanguage: titleLanguage,
        );
      }
    }

    // Chapter 4 — Standout Moments
    final first = summary.firstCompleted;
    final last = summary.lastCompleted;
    final ht = summary.hottestTake;
    if (first != null || last != null || ht != null) {
      _appendDivider(buf);
      buf.writeln('### ~~~**STANDOUT MOMENTS**~~~');
      if (first != null || last != null) {
        buf.writeln();
        buf.writeln('#### ~~~**First & Last Completed**~~~');
        final flCovers = [?first, ?last];
        _appendCoverRow(
          buf,
          flCovers,
          _coverWidthAttr(flCovers.length),
          maxItems: 2,
        );
        final flParts = <String>[];
        if (first != null) {
          flParts.add('<b>First:</b> ${_htmlLinkedTitle(first, titleLanguage)}');
        }
        if (last != null) {
          flParts.add('<b>Last:</b> ${_htmlLinkedTitle(last, titleLanguage)}');
        }
        _appendCenteredHtml(buf, flParts.join(' • '));
      }
      if (ht != null) {
        if (first != null || last != null) {
          _appendSpacer(buf);
        } else {
          buf.writeln();
        }
        buf.writeln('#### ~~~**Hottest Take**~~~');
        _appendCoverRow(buf, [ht.entry], _coverWidthAttr(1), maxItems: 1);
        final diffPrefix = ht.scoreDiff >= 0 ? '+' : '';
        _appendCenteredHtml(
          buf,
          '${_htmlLinkedTitle(ht.entry, titleLanguage)} • '
          '<b>$diffPrefix${ht.scoreDiff} vs Global</b><br>'
          '${ht.entry.normalizedScore.round()}% Rated vs ${ht.entry.globalAverageScore}% Global Avg',
        );
      }
    }

    // Chapter 5 — Taste & Analytics
    final genrePairs = <(String, double)>[];
    final genreLen = summary.radarAxes.length < summary.genreRadarCurrent.length
        ? summary.radarAxes.length
        : summary.genreRadarCurrent.length;
    for (int i = 0; i < genreLen; i++) {
      final score = summary.genreRadarCurrent[i];
      if (score > 0) {
        genrePairs.add((_expandGenreLabel(summary.radarAxes[i]), score));
      }
    }
    genrePairs.sort((a, b) => b.$2.compareTo(a.$2));

    final groupAMd = <String>[];
    final groupAHtml = <String>[];
    for (final g in genrePairs.take(4)) {
      groupAMd.add('**${g.$1}** `${_genreBar(g.$2)}` ${g.$2.round()}%');
      groupAHtml.add(
        '<b>${_escHtml(g.$1)}</b> <code>${_genreBar(g.$2)}</code> ${g.$2.round()}%',
      );
    }

    final groupBMd = <String>[];
    final groupBHtml = <String>[];
    final formatSlices = summary.formatBreakdown.where((s) => s.count > 0).take(3).toList();
    if (formatSlices.isNotEmpty) {
      final fmtTxt = formatSlices
          .map((s) => '${_formatFormatLabel(s.label)} ${s.percent.round()}%')
          .join(' • ');
      groupBMd.add('**Formats:** $fmtTxt');
      groupBHtml.add('<b>Formats:</b> ${_escHtml(fmtTxt)}');
    }

    final scoreParts = <String>[];
    if (summary.scoreHistogram.length >= 10) {
      final rankedBins = <(int, int)>[];
      for (int i = 9; i >= 0; i--) {
        final count = summary.scoreHistogram[i];
        if (count > 0) {
          rankedBins.add((i + 1, count));
        }
      }
      for (final bin in rankedBins.take(3)) {
        scoreParts.add('${bin.$1}★ (${formatCount(bin.$2)})');
      }
    }
    if (scoreParts.isNotEmpty) {
      final scoreTxt = scoreParts.join(' • ');
      groupBMd.add('**Scores:** $scoreTxt');
      groupBHtml.add('<b>Scores:</b> ${_escHtml(scoreTxt)}');
    }
    if (summary.peakMonthCount > 0 || summary.quietMonthCount > 0) {
      groupBMd.add(
        '**Peak:** ${summary.peakMonthLabel} (${formatCount(summary.peakMonthCount)}) • '
        '**Quiet:** ${summary.quietMonthLabel} (${formatCount(summary.quietMonthCount)})',
      );
      groupBHtml.add(
        '<b>Peak:</b> ${_escHtml(summary.peakMonthLabel)} (${formatCount(summary.peakMonthCount)}) • '
        '<b>Quiet:</b> ${_escHtml(summary.quietMonthLabel)} (${formatCount(summary.quietMonthCount)})',
      );
    }

    final groupCMd = <String>[];
    final groupCHtml = <String>[];
    if (summary.topTags.isNotEmpty) {
      final shownTags = summary.topTags.take(6).toList();
      final tagsJoined = shownTags.map((t) => t.name).join(' • ');
      groupCMd.add('**Tags:** $tagsJoined');
      groupCHtml.add('<b>Tags:</b> ${_escHtml(tagsJoined)}');
    }
    if (summary.topStudios.isNotEmpty) {
      final shownStudios = summary.topStudios.take(4).toList();
      final studiosJoined = shownStudios.join(' • ');
      groupCMd.add('**Studios:** $studiosJoined');
      groupCHtml.add('<b>Studios:</b> ${_escHtml(studiosJoined)}');
    }

    final groupDMd = <String>[];
    final groupDInnerHtml = <String>[];
    final fastest = summary.fastestBingeLabel.trim();
    if (fastest.isNotEmpty && fastest != '-') {
      groupDMd.add('⚡ **Fastest Binge:** $fastest');
      groupDInnerHtml.add('⚡ <b>Fastest Binge:</b> ${_escHtml(fastest)}');
    }
    final backlog = summary.backlogSurvivorLabel.trim();
    if (backlog.isNotEmpty && backlog != '-') {
      groupDMd.add('🐢 **Backlog Survivor:** $backlog');
      groupDInnerHtml.add('🐢 <b>Backlog Survivor:</b> ${_escHtml(backlog)}');
    }
    final oldest = summary.oldestTitleLabel.trim();
    final newest = summary.newestTitleLabel.trim();
    final hasOldest = oldest.isNotEmpty && oldest != '-';
    final hasNewest = newest.isNotEmpty && newest != '-';
    if (hasOldest || hasNewest) {
      final eraTxt = (hasOldest && hasNewest && oldest != newest)
          ? '$oldest → $newest'
          : (hasOldest ? oldest : newest);
      groupDMd.add('🕰️ **Era:** $eraTxt');
      groupDInnerHtml.add('🕰️ <b>Era:</b> ${_escHtml(eraTxt)}');
    }

    final allMd = [...groupAMd, ...groupBMd, ...groupCMd, ...groupDMd];
    if (allMd.isNotEmpty) {
      _appendDivider(buf);
      if (collapseAnalyticsInSpoiler) {
        buf.writeln('~! **📊 Taste & Analytics**');
        for (final line in allMd) {
          buf.writeln(line);
        }
        buf.writeln('!~');
      } else {
        buf.writeln('### ~~~**TASTE & ANALYTICS**~~~');
        final analyticsSections = <String>[
          if (groupAHtml.isNotEmpty) groupAHtml.join('<br>'),
          if (groupBHtml.isNotEmpty) groupBHtml.join('<br>'),
          if (groupCHtml.isNotEmpty) groupCHtml.join('<br>'),
          if (groupDInnerHtml.isNotEmpty) groupDInnerHtml.join('<br>'),
        ];
        if (analyticsSections.isNotEmpty) {
          _appendCenteredHtml(buf, analyticsSections.join('<br><br>'));
        }
      }
    }

    // Minimalist Footer
    _appendDivider(buf);
    buf.write(
      '<center>${profile.shareEmoji} <i>${_escHtml(profile.footerLinePrefix)} ${_escHtml(periodHeading)} • '
      '${_escHtml(summary.userName)} • ${_escHtml(profile.name)}</i></center>',
    );
    return buf.toString();
  }
}
