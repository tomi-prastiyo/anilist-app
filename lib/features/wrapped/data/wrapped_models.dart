import 'dart:math' as math;

import '../../../core/constants/yuyuyu_assets.dart';

/// Selects which media types are included when computing and rendering Wrapped.
enum WrappedMediaScope {
  both,
  anime,
  manga;

  String get label => switch (this) {
        WrappedMediaScope.both => 'Both',
        WrappedMediaScope.anime => 'Anime',
        WrappedMediaScope.manga => 'Manga',
      };

  String get fileSlug => name;
  bool get includesAnime => this != WrappedMediaScope.manga;
  bool get includesManga => this != WrappedMediaScope.anime;
  bool get isAnimeOnly => this == WrappedMediaScope.anime;
  bool get isMangaOnly => this == WrappedMediaScope.manga;
}

class WrappedMediaEntry {
  final int mediaId;
  final String type; // 'ANIME' or 'MANGA'
  final String format; // 'TV', 'MOVIE', 'MANGA', 'NOVEL', etc.
  final String listStatus; // 'COMPLETED', 'CURRENT', 'PAUSED', 'DROPPED', etc.
  final String titleRomaji;
  final String? titleEnglish;
  final String? titleNative;
  final String? coverUrl;
  final double rawScore;
  final double normalizedScore; // 0..100
  final int globalAverageScore; // 0..100
  final int progress;
  final int progressVolumes;
  final int totalEpisodesOrChapters;
  final int durationMinutes; // per episode
  final int repeat;
  final bool isAdult;
  final int? releaseYear;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? updatedAt;
  final bool startedMonthKnown;
  final bool completedMonthKnown;
  final List<String> genres;
  final List<String> tags;
  final List<String> studios;
  final List<int> relatedMediaIds;

  const WrappedMediaEntry({
    required this.mediaId,
    required this.type,
    required this.format,
    required this.listStatus,
    required this.titleRomaji,
    this.titleEnglish,
    this.titleNative,
    this.coverUrl,
    required this.rawScore,
    required this.normalizedScore,
    required this.globalAverageScore,
    required this.progress,
    required this.progressVolumes,
    required this.totalEpisodesOrChapters,
    required this.durationMinutes,
    required this.repeat,
    required this.isAdult,
    this.releaseYear,
    this.startedAt,
    this.completedAt,
    this.updatedAt,
    this.startedMonthKnown = true,
    this.completedMonthKnown = true,
    required this.genres,
    required this.tags,
    required this.studios,
    this.relatedMediaIds = const [],
  });

  String preferredTitle(String lang) {
    final l = lang.toUpperCase();
    if (l == 'ENGLISH' && titleEnglish != null && titleEnglish!.trim().isNotEmpty) {
      return titleEnglish!.trim();
    }
    if (l == 'NATIVE' && titleNative != null && titleNative!.trim().isNotEmpty) {
      return titleNative!.trim();
    }
    return titleRomaji.isNotEmpty
        ? titleRomaji
        : (titleEnglish ?? titleNative ?? 'Untitled');
  }

  /// Primary timestamp used to attribute completion or activity chronologically.
  DateTime? get effectiveDate => completedAt ?? startedAt ?? updatedAt;
}

class WrappedActivitySample {
  final int id;
  final String kind; // 'TEXT', 'MESSAGE', 'ANIME_LIST', 'MANGA_LIST'
  final DateTime createdAt;
  final int replyCount;
  final List<String> likedByNames;
  final String? status;
  final String? progressText;
  final int? mediaId;
  final String? mediaType; // 'ANIME' or 'MANGA'
  final int? mediaDuration;

  const WrappedActivitySample({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.replyCount,
    required this.likedByNames,
    this.status,
    this.progressText,
    this.mediaId,
    this.mediaType,
    this.mediaDuration,
  });
}

class WrappedRawData {
  final int userId;
  final String userName;
  final DateTime? userCreatedAt;
  final List<int> favouriteAnimeIds;
  final List<int> favouriteMangaIds;
  final String? avatarUrl;
  final String? bannerUrl;
  final String scoreFormat;
  final List<WrappedMediaEntry> animeEntries;
  final List<WrappedMediaEntry> mangaEntries;
  final List<WrappedActivitySample> activities;

  const WrappedRawData({
    required this.userId,
    required this.userName,
    this.userCreatedAt,
    this.favouriteAnimeIds = const [],
    this.favouriteMangaIds = const [],
    this.avatarUrl,
    this.bannerUrl,
    required this.scoreFormat,
    required this.animeEntries,
    required this.mangaEntries,
    required this.activities,
  });
}

class WrappedHotTake {
  final WrappedMediaEntry entry;
  final int scoreDiff; // signed (user - global)

  const WrappedHotTake({
    required this.entry,
    required this.scoreDiff,
  });
}

class WrappedTagWeight {
  final String name;
  final int count;
  final int tier; // 1 = normal, 2 = medium, 3 = hero/large

  const WrappedTagWeight({
    required this.name,
    required this.count,
    required this.tier,
  });
}

class WrappedFormatSlice {
  final String label;
  final int count;
  final double percent;

  const WrappedFormatSlice({
    required this.label,
    required this.count,
    required this.percent,
  });
}

class WrappedRpgStat {
  final String label;
  final int value; // 0..100

  const WrappedRpgStat({required this.label, required this.value});
}

/// Result of deterministic auto-matching user telemetry against all 22 YuYuYu heroines.
class HeroinePersonaMatch {
  final String heroId;
  final String personaTitle;
  final String personaQuote;

  const HeroinePersonaMatch({
    required this.heroId,
    required this.personaTitle,
    required this.personaQuote,
  });
}

class WrappedSummary {
  final int? year; // null => All-Time
  final WrappedMediaScope mediaScope;
  final List<int> availableYears;
  final String userName;
  final String? avatarUrl;
  final String? bannerUrl;
  final String scoreFormat;

  // Headline & YoY anime/manga totals
  final int animeCompleted;
  final int animeCompletedDelta;
  final int episodesWatched;
  final int episodesDelta;
  final int animeDropped;
  final int animePaused;
  final double animeMeanScore;
  final double hoursWatched;
  final double daysWatched;
  final int animeRewatches;

  final int mangaCompleted;
  final int mangaCompletedDelta;
  final int chaptersRead;
  final int chaptersDelta;
  final int volumesRead;
  final int mangaDropped;
  final int mangaPaused;
  final double mangaMeanScore;
  final int mangaRereads;

  // Fun comparisons & highlights
  final int udonBowlsEquivalent;
  final int udonFlightsEquivalent;
  final String fastestBingeLabel;
  final String backlogSurvivorLabel;
  final String oldestTitleLabel;
  final String newestTitleLabel;

  // Activity & social pulse
  final int daysActive;
  final int totalDaysInPeriod;
  final String mostActiveDayLabel;
  final int statusPostsCount;
  final int messagesReceivedCount;
  final int listActivityCount;
  final String biggestFanName;
  final int biggestFanLikes;
  final String sociabilityLabel;
  final String purificationLabel;

  // Collections & picks
  final List<WrappedMediaEntry> topAnime;
  final List<WrappedMediaEntry> topNewAnime;
  final List<WrappedMediaEntry> topRewatchAnime;
  final List<WrappedMediaEntry> topManga;
  final List<WrappedMediaEntry> topNewManga;
  final List<WrappedMediaEntry> topRereadManga;
  final WrappedMediaEntry? firstCompleted;
  final WrappedMediaEntry? lastCompleted;
  final WrappedHotTake? hottestTake;
  final WrappedMediaEntry? guiltyPleasure;

  // Charts & breakdowns
  final List<int> monthlyActivityCurrent; // length 12
  final List<int> monthlyActivityPrev; // length 12
  final String peakMonthLabel;
  final int peakMonthCount;
  final String quietMonthLabel;
  final int quietMonthCount;

  final List<String> radarAxes; // length 12
  final List<String> topGenres;
  final List<double> genreRadarCurrent; // 0..100
  final List<double> genreRadarPrev; // 0..100
  final List<WrappedFormatSlice> formatBreakdown;
  final List<WrappedTagWeight> topTags;
  final List<String> topStudios;
  final List<int> scoreHistogram; // length 10 (1..10 buckets)
  final Map<String, int> releaseDecades;

  // Hero Club Persona & Theme Match
  final String heroRank;
  final String personaTitle;
  final String personaQuote;
  final String matchedHeroId;
  final List<WrappedRpgStat> rpgStats;

  const WrappedSummary({
    required this.year,
    this.mediaScope = WrappedMediaScope.both,
    required this.availableYears,
    required this.userName,
    this.avatarUrl,
    this.bannerUrl,
    required this.scoreFormat,
    required this.animeCompleted,
    required this.animeCompletedDelta,
    required this.episodesWatched,
    required this.episodesDelta,
    required this.animeDropped,
    required this.animePaused,
    required this.animeMeanScore,
    required this.hoursWatched,
    required this.daysWatched,
    required this.animeRewatches,
    required this.mangaCompleted,
    required this.mangaCompletedDelta,
    required this.chaptersRead,
    required this.chaptersDelta,
    required this.volumesRead,
    required this.mangaDropped,
    required this.mangaPaused,
    required this.mangaMeanScore,
    required this.mangaRereads,
    required this.udonBowlsEquivalent,
    required this.udonFlightsEquivalent,
    required this.fastestBingeLabel,
    required this.backlogSurvivorLabel,
    required this.oldestTitleLabel,
    required this.newestTitleLabel,
    required this.daysActive,
    required this.totalDaysInPeriod,
    required this.mostActiveDayLabel,
    required this.statusPostsCount,
    required this.messagesReceivedCount,
    required this.listActivityCount,
    required this.biggestFanName,
    this.biggestFanLikes = 0,
    required this.sociabilityLabel,
    required this.purificationLabel,
    required this.topAnime,
    this.topNewAnime = const [],
    this.topRewatchAnime = const [],
    required this.topManga,
    this.topNewManga = const [],
    this.topRereadManga = const [],
    this.firstCompleted,
    this.lastCompleted,
    this.hottestTake,
    this.guiltyPleasure,
    required this.monthlyActivityCurrent,
    required this.monthlyActivityPrev,
    required this.peakMonthLabel,
    required this.peakMonthCount,
    required this.quietMonthLabel,
    required this.quietMonthCount,
    required this.radarAxes,
    this.topGenres = const [],
    required this.genreRadarCurrent,
    required this.genreRadarPrev,
    required this.formatBreakdown,
    required this.topTags,
    required this.topStudios,
    required this.scoreHistogram,
    required this.releaseDecades,
    required this.heroRank,
    required this.personaTitle,
    required this.personaQuote,
    required this.matchedHeroId,
    required this.rpgStats,
  });

  String get periodLabel => year?.toString() ?? 'All-Time';
  String get prevPeriodLabel => year != null ? '${year! - 1}' : 'Avg';
  String get periodWithScopeLabel => mediaScope == WrappedMediaScope.both
      ? periodLabel
      : '$periodLabel • ${mediaScope.label}';
  double get primaryMeanScore => mediaScope.isMangaOnly
      ? mangaMeanScore
      : (animeMeanScore > 0 ? animeMeanScore : mangaMeanScore);

  /// Ranked full genre names (highest affinity first), expanding 3-letter
  /// [radarAxes] abbreviations if [topGenres] was not populated.
  List<String> get rankedTopGenres {
    if (topGenres.isNotEmpty) return topGenres;
    final ranked = <({String genre, double score})>[
      for (int i = 0;
          i < radarAxes.length && i < genreRadarCurrent.length;
          i++)
        (
          genre: WrappedCalculator.expandRadarAxis(radarAxes[i]),
          score: genreRadarCurrent[i],
        ),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return ranked.where((e) => e.score > 0).map((e) => e.genre).toList();
  }
}

class _PeriodEval {
  final List<WrappedMediaEntry> animeEntries;
  final List<WrappedMediaEntry> mangaEntries;
  final List<WrappedMediaEntry> animeCompletedEntries;
  final List<WrappedMediaEntry> mangaCompletedEntries;
  final int animeCompletedCount;
  final int mangaCompletedCount;
  final int episodesWatched;
  final int chaptersRead;
  final int animeRewatches;
  final int mangaRereads;
  final int totalMinutes;
  final Map<int, DateTime> firstActivityCompletedDates;
  final Map<int, DateTime> activityCompletedDates;
  final Set<int> droppedMediaIds;
  final Set<int> pausedMediaIds;
  final Set<int> activeMediaIds;
  final Set<int> firstWatchedMediaIds;
  final Set<int> rewatchedMediaIds;
  final Map<int, int> rewatchesInYearByMedia;

  const _PeriodEval({
    required this.animeEntries,
    required this.mangaEntries,
    required this.animeCompletedEntries,
    required this.mangaCompletedEntries,
    required this.animeCompletedCount,
    required this.mangaCompletedCount,
    required this.episodesWatched,
    required this.chaptersRead,
    required this.animeRewatches,
    required this.mangaRereads,
    required this.totalMinutes,
    this.firstActivityCompletedDates = const {},
    required this.activityCompletedDates,
    this.droppedMediaIds = const {},
    this.pausedMediaIds = const {},
    this.activeMediaIds = const {},
    this.firstWatchedMediaIds = const {},
    this.rewatchedMediaIds = const {},
    this.rewatchesInYearByMedia = const {},
  });
}

class WrappedCalculator {
  WrappedCalculator._();

  static const List<String> _monthShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> radarLabels = [
    'ACT', 'ADV', 'COM', 'DRA', 'ECH', 'FAN',
    'MAH', 'MUS', 'MYS', 'ROM', 'SCI', 'SOL',
  ];

  static const Map<String, String> _genreToAxis = {
    'Action': 'ACT',
    'Adventure': 'ADV',
    'Comedy': 'COM',
    'Drama': 'DRA',
    'Ecchi': 'ECH',
    'Fantasy': 'FAN',
    'Mahou Shoujo': 'MAH',
    'Music': 'MUS',
    'Mystery': 'MYS',
    'Romance': 'ROM',
    'Sci-Fi': 'SCI',
    'Slice of Life': 'SOL',
  };

  static const Map<String, String> axisToGenre = {
    'ACT': 'Action',
    'ADV': 'Adventure',
    'COM': 'Comedy',
    'DRA': 'Drama',
    'ECH': 'Ecchi',
    'FAN': 'Fantasy',
    'MAH': 'Mahou Shoujo',
    'MUS': 'Music',
    'MYS': 'Mystery',
    'ROM': 'Romance',
    'SCI': 'Sci-Fi',
    'SOL': 'Slice of Life',
  };

  /// Expands a 3-letter radar axis abbreviation (e.g. `'ACT'`) to its full
  /// AniList genre name (`'Action'`), leaving already-full names unchanged.
  static String expandRadarAxis(String axis) {
    return axisToGenre[axis.trim().toUpperCase()] ?? axis;
  }

  /// Converts an AniList score into a canonical 0..100 scale.
  static double normalizeScore(double rawScore, String scoreFormat) {
    if (rawScore <= 0) return 0;
    final fmt = scoreFormat.toUpperCase();
    switch (fmt) {
      case 'POINT_100':
        return rawScore.clamp(0, 100).toDouble();
      case 'POINT_10_DECIMAL':
      case 'POINT_10':
        if (rawScore > 10) return rawScore.clamp(0, 100).toDouble();
        return (rawScore * 10).clamp(0, 100).toDouble();
      case 'POINT_5':
        if (rawScore > 5) return rawScore.clamp(0, 100).toDouble();
        return (rawScore * 20).clamp(0, 100).toDouble();
      case 'POINT_3':
        if (rawScore > 3) return rawScore.clamp(0, 100).toDouble();
        return ((rawScore / 3.0) * 100).clamp(0, 100).toDouble();
      default:
        if (rawScore <= 10) return (rawScore * 10).clamp(0, 100).toDouble();
        return rawScore.clamp(0, 100).toDouble();
    }
  }

  /// Parses an AniList FuzzyDate map clamping days to the true end-of-month
  /// (supporting 30/31-day months and Feb 29 leap years) and reports whether
  /// the month was explicitly provided.
  static (DateTime?, bool) parseFuzzyDateWithPrecision(Map<String, dynamic>? fuzzy) {
    if (fuzzy == null) return (null, false);
    final y = fuzzy['year'] as int?;
    if (y == null || y <= 0) return (null, false);
    final rawMonth = fuzzy['month'] as int?;
    final hasMonth = rawMonth != null && rawMonth >= 1 && rawMonth <= 12;
    final m = hasMonth ? rawMonth : 1;
    final maxDay = DateTime(y, m + 1, 0).day;
    final d = ((fuzzy['day'] as int?) ?? 1).clamp(1, maxDay);
    return (DateTime(y, m, d), hasMonth);
  }

  static DateTime? parseFuzzyDate(Map<String, dynamic>? fuzzy) =>
      parseFuzzyDateWithPrecision(fuzzy).$1;

  /// Parses `(delta, endNum)` from AniList `ListActivity` progress strings such as
  /// `"1 - 12"`, `"5 - 7"`, or `"7"`. Returns `(0, null)` for planning or empty text.
  static (int, int?) parseActivityRange(String? status, String? progressText) {
    final st = (status ?? '').toLowerCase();
    if (st.contains('plans to')) return (0, null);
    if (progressText == null || progressText.trim().isEmpty) return (0, null);

    final trimmed = progressText.trim();
    final rangeMatch = RegExp(r'(\d+)\s*[-–]\s*(\d+)').firstMatch(trimmed);
    if (rangeMatch != null) {
      final start = int.parse(rangeMatch.group(1)!);
      final end = int.parse(rangeMatch.group(2)!);
      if (end >= start) {
        return ((end - start + 1).clamp(1, 5000), end);
      }
      return (1, end);
    }

    final singleMatch = RegExp(r'(\d+)').firstMatch(trimmed);
    if (singleMatch != null) {
      final single = int.parse(singleMatch.group(1)!);
      return (1, single);
    }
    return (0, null);
  }

  /// Parses episode/chapter progress deltas from AniList `ListActivity` strings
  /// such as `"1 - 12"`, `"5 - 7"`, or `"7"`.
  static int parseActivityProgressDelta(String? status, String? progressText) =>
      parseActivityRange(status, progressText).$1;

  static String _dayKey(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${local.month}-${local.day}';
  }

  /// Detects days with mass undated bulk-imports (`>= 15` undated entries sharing
  /// the exact same calendar `updatedAt` day) so they never pollute a single year.
  static Set<String> detectBulkImportDays(List<WrappedMediaEntry> entries) {
    final counts = <String, int>{};
    for (final e in entries) {
      if (e.completedAt == null && e.startedAt == null && e.updatedAt != null) {
        final key = _dayKey(e.updatedAt!);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    final bulk = <String>{};
    counts.forEach((k, v) {
      if (v >= 15) bulk.add(k);
    });
    return bulk;
  }

  static List<int> extractAvailableYears(WrappedRawData raw, {int? currentYear}) {
    final nowY = currentYear ?? DateTime.now().year;
    final accountStartYear = raw.userCreatedAt?.toLocal().year;
    final years = <int>{nowY};
    if (accountStartYear == null || nowY - 1 >= accountStartYear) {
      years.add(nowY - 1);
    }

    final completedByYear = <int, int>{};
    for (final e in [...raw.animeEntries, ...raw.mangaEntries]) {
      if (e.listStatus == 'PLANNING') continue;
      final cy = e.completedAt?.year;
      if (cy != null && cy >= 2005 && cy <= nowY + 1) {
        completedByYear[cy] = (completedByYear[cy] ?? 0) + 1;
      }
    }

    for (final e in [...raw.animeEntries, ...raw.mangaEntries]) {
      if (e.listStatus == 'PLANNING') continue;
      final dt = e.completedAt ?? e.startedAt;
      if (dt != null && dt.year >= 2005 && dt.year <= nowY + 1) {
        if (accountStartYear == null ||
            dt.year >= accountStartYear ||
            (completedByYear[dt.year] ?? 0) >= 3) {
          years.add(dt.year);
        }
      }
    }
    for (final a in raw.activities) {
      final y = a.createdAt.toLocal().year;
      if (y >= 2005 && y <= nowY + 1) {
        years.add(y);
      }
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// Picks the smartest default year (prefers current year if user has activity/entries there,
  /// otherwise most recent year with data, falling back to current year).
  static int pickDefaultYear(WrappedRawData raw, {int? nowYear}) {
    final cy = nowYear ?? DateTime.now().year;
    if (_hasDataForYear(raw, cy)) return cy;
    final years = extractAvailableYears(raw, currentYear: cy);
    for (final y in years) {
      if (_hasDataForYear(raw, y)) return y;
    }
    return cy;
  }

  static bool _hasDataForYear(WrappedRawData raw, int y) {
    for (final e in [...raw.animeEntries, ...raw.mangaEntries]) {
      if (e.listStatus == 'PLANNING') continue;
      if (e.completedAt?.year == y || (e.completedAt == null && e.startedAt?.year == y)) {
        return true;
      }
    }
    for (final a in raw.activities) {
      if (a.createdAt.toLocal().year == y) return true;
    }
    return false;
  }

  static _PeriodEval _evaluatePeriod(
    WrappedRawData raw, {
    required int? targetYear,
    required Set<String> bulkDays,
  }) {
    final mediaById = <int, WrappedMediaEntry>{
      for (final e in raw.animeEntries) e.mediaId: e,
      for (final e in raw.mangaEntries) e.mediaId: e,
    };

    final activeMediaIds = <int>{};
    final firstCompletedMediaDates = <int, DateTime>{};
    final completedMediaDates = <int, DateTime>{};
    final loggedProgressIds = <int>{};
    final droppedMediaIds = <int>{};
    final pausedMediaIds = <int>{};
    final firstWatchedMediaIds = <int>{};
    final rewatchedMediaIds = <int>{};
    final rewatchesInYearByMedia = <int, int>{};

    int actEps = 0;
    int actCh = 0;
    int actMinutes = 0;
    int actRewatchCount = 0;
    int actRereadCount = 0;
    int actAnimeCompletedEvents = 0;
    int actMangaCompletedEvents = 0;
    bool hasYearAnimeActs = false;
    bool hasYearMangaActs = false;

    int resolveDuration(WrappedActivitySample a, WrappedMediaEntry? entry) {
      if (a.mediaDuration != null && a.mediaDuration! > 0) return a.mediaDuration!;
      final entryDur = entry?.durationMinutes ?? 0;
      return entryDur > 0 ? entryDur : 24;
    }

    if (targetYear == null) {
      for (final a in raw.activities) {
        final st = (a.status ?? '').toLowerCase();
        final isList = a.kind.contains('LIST') || a.mediaId != null;
        if (!isList || st.contains('plans to')) continue;
        final mid = a.mediaId;
        if (mid != null) {
          activeMediaIds.add(mid);
          if (st.contains('completed') || st == 'rewatched' || st == 'reread') {
            final localDt = a.createdAt.toLocal();
            final prevFirst = firstCompletedMediaDates[mid];
            if (prevFirst == null || localDt.isBefore(prevFirst)) {
              firstCompletedMediaDates[mid] = localDt;
            }
            final prevLast = completedMediaDates[mid];
            if (prevLast == null || localDt.isAfter(prevLast)) {
              completedMediaDates[mid] = localDt;
            }
          }
        }
      }
    } else {
      // Index prior-year activity context to accurately handle cross-year finishes.
      final hasPrevYearActIds = <int>{};
      final prevYearMaxEndByMedia = <int, int>{};
      for (final a in raw.activities) {
        final y = a.createdAt.toLocal().year;
        if (y >= targetYear) continue;
        final st = (a.status ?? '').toLowerCase();
        if (!(a.kind.contains('LIST') || a.mediaId != null) || st.contains('plans to')) {
          continue;
        }
        final mid = a.mediaId;
        if (mid == null) continue;
        hasPrevYearActIds.add(mid);
        final (_, endNum) = parseActivityRange(a.status, a.progressText);
        if (endNum != null && endNum > (prevYearMaxEndByMedia[mid] ?? 0)) {
          prevYearMaxEndByMedia[mid] = endNum;
        }
      }

      // Sort targetYear activities strictly in ascending chronological order.
      final yearActs = raw.activities
          .where((a) => a.createdAt.toLocal().year == targetYear)
          .toList()
        ..sort((a, b) {
          final cmp = a.createdAt.compareTo(b.createdAt);
          if (cmp != 0) return cmp;
          return a.id.compareTo(b.id);
        });

      final actsByMedia = <int, List<WrappedActivitySample>>{};
      for (final a in yearActs) {
        final st = (a.status ?? '').toLowerCase();
        final isList = a.kind.contains('LIST') || a.mediaId != null;
        if (!isList || st.contains('plans to')) continue;
        final mid = a.mediaId;
        if (mid == null) {
          final isManga = a.mediaType == 'MANGA' || a.kind == 'MANGA_LIST';
          final (delta, _) = parseActivityRange(a.status, a.progressText);
          if (delta > 0) {
            if (isManga) {
              actCh += delta;
            } else {
              actEps += delta;
              actMinutes += delta * resolveDuration(a, null);
            }
          } else if (st.contains('rewatch')) {
            actRewatchCount++;
          } else if (st.contains('reread')) {
            actRereadCount++;
          }
          continue;
        }
        activeMediaIds.add(mid);
        actsByMedia.putIfAbsent(mid, () => []).add(a);
        final isMangaAct = a.mediaType == 'MANGA' ||
            a.kind == 'MANGA_LIST' ||
            mediaById[mid]?.type == 'MANGA';
        if (isMangaAct) {
          hasYearMangaActs = true;
        } else {
          hasYearAnimeActs = true;
        }
      }

      // Chronological per-media state machine for targetYear.
      actsByMedia.forEach((mid, acts) {
        final entry = mediaById[mid];
        final total = entry?.totalEpisodesOrChapters ?? 0;
        final first = acts.first;
        final isManga = first.mediaType == 'MANGA' ||
            first.kind == 'MANGA_LIST' ||
            entry?.type == 'MANGA';

        int loggedInRun = 0;
        int maxEndInRun = 0;
        bool sawRewatchInRun = false;
        bool completedOnceInYear = false;
        bool activeDrop = false;
        bool activePause = false;

        void creditProgress(int count, WrappedActivitySample a) {
          if (count <= 0) return;
          loggedProgressIds.add(mid);
          if (isManga) {
            actCh += count;
          } else {
            actEps += count;
            actMinutes += count * resolveDuration(a, entry);
          }
        }

        void markCompleted(DateTime localDt, {required bool asRewatch}) {
          firstCompletedMediaDates.putIfAbsent(mid, () => localDt);
          completedMediaDates[mid] = localDt;
          if (isManga) {
            actMangaCompletedEvents++;
          } else {
            actAnimeCompletedEvents++;
          }
          if (asRewatch) {
            rewatchedMediaIds.add(mid);
            rewatchesInYearByMedia[mid] = (rewatchesInYearByMedia[mid] ?? 0) + 1;
            if (isManga) {
              actRereadCount++;
            } else {
              actRewatchCount++;
            }
          } else {
            firstWatchedMediaIds.add(mid);
          }
          completedOnceInYear = true;
          sawRewatchInRun = false;
          loggedInRun = 0;
          maxEndInRun = 0;
        }

        for (final a in acts) {
          final st = (a.status ?? '').toLowerCase().trim();
          final local = a.createdAt.toLocal();

          if (st.contains('dropped')) {
            activeDrop = true;
            activePause = false;
            continue;
          }
          if (st.contains('paused')) {
            activePause = true;
            activeDrop = false;
            continue;
          }

          activeDrop = false;
          activePause = false;

          final isRewatchAct = st.contains('rewatch') || st.contains('reread');
          final isRewatchCompleteStatus = st == 'rewatched' || st == 'reread';
          final isCompletedAct = st.contains('completed');
          final (delta, endNum) = parseActivityRange(a.status, a.progressText);

          if (isRewatchCompleteStatus) {
            if (!sawRewatchInRun && loggedInRun > 0) {
              loggedInRun = 0;
              maxEndInRun = 0;
            }
            if (loggedInRun > 0) {
              final int missing;
              if (endNum != null && endNum > maxEndInRun) {
                missing = endNum - maxEndInRun;
              } else if (total > 0 && maxEndInRun < total) {
                missing = total - maxEndInRun;
              } else {
                missing = 0;
              }
              if (missing > 0) creditProgress(missing, a);
            } else {
              final full =
                  endNum ?? (total > 0 ? total : math.max(1, entry?.progress ?? 1));
              creditProgress(full, a);
            }
            markCompleted(local, asRewatch: true);
            continue;
          }

          if (isRewatchAct) {
            rewatchedMediaIds.add(mid);
            if ((!sawRewatchInRun && loggedInRun > 0) ||
                (endNum != null && maxEndInRun > 0 && endNum <= maxEndInRun)) {
              loggedInRun = 0;
              maxEndInRun = 0;
            }
            sawRewatchInRun = true;
            if (delta > 0) {
              creditProgress(delta, a);
              loggedInRun += delta;
              if (endNum != null && endNum > maxEndInRun) {
                maxEndInRun = endNum;
              }
              if (total > 0 && endNum != null && endNum >= total) {
                markCompleted(local, asRewatch: true);
              }
            }
            continue;
          }

          if (delta > 0) {
            if (sawRewatchInRun) {
              // Resuming standard progress clears any mid-series rewatch flag.
              sawRewatchInRun = false;
              loggedInRun = 0;
              maxEndInRun = 0;
            } else if (maxEndInRun > 0 && endNum != null && endNum < maxEndInRun) {
              loggedInRun = 0;
              maxEndInRun = 0;
            }
            creditProgress(delta, a);
            loggedInRun += delta;
            if (endNum != null && endNum > maxEndInRun) {
              maxEndInRun = endNum;
            }
            if (total > 0 && endNum != null && endNum >= total) {
              markCompleted(local, asRewatch: false);
            }
          }

          if (isCompletedAct) {
            completedMediaDates[mid] = local;
            if (loggedInRun > 0) {
              final int missing;
              if (total > 0) {
                missing = maxEndInRun < total ? (total - maxEndInRun) : 0;
              } else {
                missing = (entry != null && entry.progress > maxEndInRun) ? 1 : 0;
              }
              if (missing > 0) creditProgress(missing, a);
              // 'completed' is emitted by AniList strictly for first-time completions.
              markCompleted(local, asRewatch: false);
            } else if (delta == 0) {
              if (!completedOnceInYear && !sawRewatchInRun) {
                final prevMaxEnd = prevYearMaxEndByMedia[mid] ?? 0;
                final hadPriorStart = hasPrevYearActIds.contains(mid) ||
                    (entry?.startedAt != null && entry!.startedAt!.year < targetYear);
                final priorYearRepeat = entry?.completedAt != null &&
                    entry!.completedAt!.year < targetYear &&
                    entry.repeat > 0;

                if (priorYearRepeat) {
                  final full = total > 0 ? total : math.max(1, entry.progress);
                  creditProgress(full, a);
                  markCompleted(local, asRewatch: true);
                } else if (hadPriorStart) {
                  final rem = (total > 0 && prevMaxEnd > 0 && prevMaxEnd < total)
                      ? (total - prevMaxEnd)
                      : 1;
                  creditProgress(rem, a);
                  markCompleted(local, asRewatch: false);
                } else if (entry != null &&
                    (total <= 1 || entry.startedAt?.year == targetYear)) {
                  final full =
                      entry.progress > 0 ? entry.progress : math.max(1, total);
                  creditProgress(full, a);
                  markCompleted(local, asRewatch: false);
                } else {
                  creditProgress(1, a);
                  markCompleted(local, asRewatch: false);
                }
              } else if (sawRewatchInRun) {
                final full = total > 0 ? total : math.max(1, entry?.progress ?? 1);
                creditProgress(full, a);
                markCompleted(local, asRewatch: true);
              }
            }
          }
        }

        if (activeDrop) droppedMediaIds.add(mid);
        if (activePause) pausedMediaIds.add(mid);
      });
    }

    bool belongsToPeriod(WrappedMediaEntry e) {
      if (e.listStatus == 'PLANNING') return false;
      if (targetYear == null) return true;
      final hasActsForType = e.type == 'MANGA' ? hasYearMangaActs : hasYearAnimeActs;
      if (hasActsForType) {
        if (activeMediaIds.contains(e.mediaId)) return true;
        if (e.startedAt?.year == targetYear && e.completedAt?.year == targetYear) {
          return true;
        }
      } else {
        if (e.completedAt?.year == targetYear) return true;
        if (e.completedAt == null && e.startedAt?.year == targetYear) return true;
        if (activeMediaIds.contains(e.mediaId)) return true;
      }
      if ((e.listStatus == 'DROPPED' || e.listStatus == 'PAUSED') &&
          e.completedAt == null &&
          e.startedAt == null &&
          e.updatedAt != null &&
          e.updatedAt!.toLocal().year == targetYear &&
          !bulkDays.contains(_dayKey(e.updatedAt!))) {
        return true;
      }
      return false;
    }

    bool isCompletedInPeriod(WrappedMediaEntry e) {
      if (e.listStatus == 'PLANNING' || e.listStatus == 'DROPPED') return false;
      if (targetYear == null) {
        return e.listStatus == 'COMPLETED' || e.listStatus == 'REPEATING' || e.repeat > 0;
      }
      if (e.completedAt?.year == targetYear) return true;
      if (completedMediaDates.containsKey(e.mediaId)) return true;
      return false;
    }

    final animeList = raw.animeEntries.where(belongsToPeriod).toList();
    final mangaList = raw.mangaEntries.where(belongsToPeriod).toList();
    final animeDone = animeList.where(isCompletedInPeriod).toList();
    final mangaDone = mangaList.where(isCompletedInPeriod).toList();

    if (targetYear == null) {
      // All-Time uses canonical lifetime collection totals
      int allEps = 0;
      int allMin = 0;
      int allRewatch = 0;
      for (final e in animeList) {
        final totalPerRun =
            e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress;
        final eps = e.progress + e.repeat * totalPerRun;
        allEps += eps;
        allMin += eps * (e.durationMinutes > 0 ? e.durationMinutes : 24);
        allRewatch += e.repeat;
      }
      int allCh = 0;
      int allReread = 0;
      for (final e in mangaList) {
        final totalPerRun =
            e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress;
        allCh += e.progress + e.repeat * totalPerRun;
        allReread += e.repeat;
      }
      return _PeriodEval(
        animeEntries: animeList,
        mangaEntries: mangaList,
        animeCompletedEntries: animeDone,
        mangaCompletedEntries: mangaDone,
        animeCompletedCount: animeDone.length,
        mangaCompletedCount: mangaDone.length,
        episodesWatched: allEps,
        chaptersRead: allCh,
        animeRewatches: allRewatch,
        mangaRereads: allReread,
        totalMinutes: allMin,
        firstActivityCompletedDates: firstCompletedMediaDates,
        activityCompletedDates: completedMediaDates,
      );
    }

    // Specific year: start from exact chronological ListActivity deltas and top up
    // only silent entries (entries without any ListActivity logged in targetYear).
    int yearlyEps = actEps;
    int yearlyMin = actMinutes;
    int silentAnimeCompleted = 0;
    for (final e in animeList) {
      if (loggedProgressIds.contains(e.mediaId) || activeMediaIds.contains(e.mediaId)) {
        continue;
      }
      final silentCurrentSameYear =
          !hasYearAnimeActs &&
          e.listStatus == 'CURRENT' &&
          e.startedAt?.year == targetYear;
      final completedSilent = isCompletedInPeriod(e);
      if (!completedSilent && !silentCurrentSameYear) continue;
      if (completedSilent) {
        silentAnimeCompleted++;
        if (e.startedAt?.year == targetYear || e.repeat == 0) {
          firstWatchedMediaIds.add(e.mediaId);
        }
      }
      final crossYearSilentFinish =
          completedSilent &&
          e.startedAt != null &&
          e.startedAt!.year < targetYear &&
          e.totalEpisodesOrChapters > 1;
      final eps = crossYearSilentFinish
          ? 1
          : (e.progress > 0 ? e.progress : e.totalEpisodesOrChapters);
      yearlyEps += eps;
      yearlyMin += eps * (e.durationMinutes > 0 ? e.durationMinutes : 24);
    }

    int yearlyCh = actCh;
    int silentMangaCompleted = 0;
    for (final e in mangaList) {
      if (loggedProgressIds.contains(e.mediaId) || activeMediaIds.contains(e.mediaId)) {
        continue;
      }
      final silentCurrentSameYear =
          !hasYearMangaActs &&
          e.listStatus == 'CURRENT' &&
          e.startedAt?.year == targetYear;
      final completedSilent = isCompletedInPeriod(e);
      if (!completedSilent && !silentCurrentSameYear) continue;
      if (completedSilent) {
        silentMangaCompleted++;
        if (e.startedAt?.year == targetYear || e.repeat == 0) {
          firstWatchedMediaIds.add(e.mediaId);
        }
      }
      final crossYearSilentFinish =
          completedSilent &&
          e.startedAt != null &&
          e.startedAt!.year < targetYear &&
          e.totalEpisodesOrChapters > 1;
      yearlyCh += crossYearSilentFinish
          ? 1
          : (e.progress > 0 ? e.progress : e.totalEpisodesOrChapters);
    }

    return _PeriodEval(
      animeEntries: animeList,
      mangaEntries: mangaList,
      animeCompletedEntries: animeDone,
      mangaCompletedEntries: mangaDone,
      animeCompletedCount: hasYearAnimeActs
          ? (actAnimeCompletedEvents + silentAnimeCompleted)
          : animeDone.length,
      mangaCompletedCount: hasYearMangaActs
          ? (actMangaCompletedEvents + silentMangaCompleted)
          : mangaDone.length,
      episodesWatched: yearlyEps,
      chaptersRead: yearlyCh,
      animeRewatches: actRewatchCount,
      mangaRereads: actRereadCount,
      totalMinutes: yearlyMin,
      firstActivityCompletedDates: firstCompletedMediaDates,
      activityCompletedDates: completedMediaDates,
      droppedMediaIds: droppedMediaIds,
      pausedMediaIds: pausedMediaIds,
      activeMediaIds: activeMediaIds,
      firstWatchedMediaIds: firstWatchedMediaIds,
      rewatchedMediaIds: rewatchedMediaIds,
      rewatchesInYearByMedia: rewatchesInYearByMedia,
    );
  }

  static const int mangaMinutesPerChapter = 8;

  static WrappedRawData _filterRawByScope(
    WrappedRawData raw,
    WrappedMediaScope scope,
  ) {
    if (scope == WrappedMediaScope.both) return raw;
    if (scope.isAnimeOnly) {
      return WrappedRawData(
        userId: raw.userId,
        userName: raw.userName,
        userCreatedAt: raw.userCreatedAt,
        favouriteAnimeIds: raw.favouriteAnimeIds,
        favouriteMangaIds: const [],
        avatarUrl: raw.avatarUrl,
        bannerUrl: raw.bannerUrl,
        scoreFormat: raw.scoreFormat,
        animeEntries: raw.animeEntries,
        mangaEntries: const [],
        activities: raw.activities
            .where((a) => a.kind != 'MANGA_LIST' && a.mediaType != 'MANGA')
            .toList(),
      );
    }
    return WrappedRawData(
      userId: raw.userId,
      userName: raw.userName,
      userCreatedAt: raw.userCreatedAt,
      favouriteAnimeIds: const [],
      favouriteMangaIds: raw.favouriteMangaIds,
      avatarUrl: raw.avatarUrl,
      bannerUrl: raw.bannerUrl,
      scoreFormat: raw.scoreFormat,
      animeEntries: const [],
      mangaEntries: raw.mangaEntries,
      activities: raw.activities
          .where((a) => a.kind != 'ANIME_LIST' && a.mediaType != 'ANIME')
          .toList(),
    );
  }

  static WrappedSummary compute(
    WrappedRawData raw, {
    int? year,
    int? referenceYear,
    WrappedMediaScope scope = WrappedMediaScope.both,
  }) {
    final availableYears = extractAvailableYears(raw, currentYear: referenceYear);
    final scopedRaw = _filterRawByScope(raw, scope);
    final bulkDays = detectBulkImportDays([
      ...scopedRaw.animeEntries,
      ...scopedRaw.mangaEntries,
    ]);

    final currEval = _evaluatePeriod(scopedRaw, targetYear: year, bulkDays: bulkDays);
    final prevYear = year != null ? year - 1 : null;
    final prevEval = prevYear != null
        ? _evaluatePeriod(scopedRaw, targetYear: prevYear, bulkDays: bulkDays)
        : null;

    final animePeriod = currEval.animeEntries;
    final mangaPeriod = currEval.mangaEntries;
    final animeDone = currEval.animeCompletedEntries;
    final mangaDone = currEval.mangaCompletedEntries;

    final animeDropped = animePeriod
        .where((e) =>
            e.listStatus == 'DROPPED' || currEval.droppedMediaIds.contains(e.mediaId))
        .length;
    final animePaused = animePeriod
        .where((e) =>
            e.listStatus == 'PAUSED' || currEval.pausedMediaIds.contains(e.mediaId))
        .length;
    final animeScored = animePeriod.where((e) => e.normalizedScore > 0).toList();
    final animeMean = animeScored.isEmpty
        ? 0.0
        : animeScored.fold<double>(0, (s, e) => s + e.normalizedScore) / animeScored.length;

    final mangaDropped = mangaPeriod
        .where((e) =>
            e.listStatus == 'DROPPED' || currEval.droppedMediaIds.contains(e.mediaId))
        .length;
    final mangaPaused = mangaPeriod
        .where((e) =>
            e.listStatus == 'PAUSED' || currEval.pausedMediaIds.contains(e.mediaId))
        .length;
    final mangaScored = mangaPeriod.where((e) => e.normalizedScore > 0).toList();
    final mangaMean = mangaScored.isEmpty
        ? 0.0
        : mangaScored.fold<double>(0, (s, e) => s + e.normalizedScore) / mangaScored.length;
    final volumesRead = mangaPeriod.fold<int>(0, (s, e) => s + e.progressVolumes);

    final hoursWatched = scope.isMangaOnly
        ? (currEval.chaptersRead * mangaMinutesPerChapter) / 60.0
        : currEval.totalMinutes / 60.0;
    final daysWatched = hoursWatched / 24.0;

    // Top 5 Anime & Manga (prioritize completed/repeating, exclude dropped).
    // Favourites take priority on tied user scores, and TV/MANGA beat Movie/ONA/Specials.
    final favAnimeRank = <int, int>{
      for (int i = 0; i < scopedRaw.favouriteAnimeIds.length; i++)
        scopedRaw.favouriteAnimeIds[i]: i,
    };
    final favMangaRank = <int, int>{
      for (int i = 0; i < scopedRaw.favouriteMangaIds.length; i++)
        scopedRaw.favouriteMangaIds[i]: i,
    };

    int formatTier(String fmt) {
      switch (fmt.toUpperCase()) {
        case 'TV':
        case 'MANGA':
          return 3;
        case 'MOVIE':
        case 'ONA':
        case 'NOVEL':
          return 2;
        case 'OVA':
        case 'TV_SHORT':
        case 'ONE_SHOT':
          return 1;
        default:
          return 0;
      }
    }

    int Function(WrappedMediaEntry, WrappedMediaEntry) makeRankCompare(
      Map<int, int> favRank, {
      Map<int, int>? sameYearRewatches,
    }) {
      return (WrappedMediaEntry a, WrappedMediaEntry b) {
        final s = b.normalizedScore.compareTo(a.normalizedScore);
        if (s != 0) return s;
        final fa = favRank[a.mediaId];
        final fb = favRank[b.mediaId];
        if (fa != null && fb == null) return -1;
        if (fb != null && fa == null) return 1;
        if (fa != null && fb != null) {
          final fc = fa.compareTo(fb);
          if (fc != 0) return fc;
        }
        if (sameYearRewatches != null) {
          final ra = sameYearRewatches[a.mediaId] ?? 0;
          final rb = sameYearRewatches[b.mediaId] ?? 0;
          final rc = rb.compareTo(ra);
          if (rc != 0) return rc;
        }
        final ft = formatTier(b.format).compareTo(formatTier(a.format));
        if (ft != 0) return ft;
        final r = b.repeat.compareTo(a.repeat);
        if (r != 0) return r;
        final g = b.globalAverageScore.compareTo(a.globalAverageScore);
        if (g != 0) return g;
        return b.progress.compareTo(a.progress);
      };
    }

    List<WrappedMediaEntry> dedupByFranchise(
      List<WrappedMediaEntry> allTypeEntries,
      List<WrappedMediaEntry> sortedCandidates,
      int limit,
    ) {
      final parent = <int, int>{};
      int find(int x) {
        var cur = x;
        while ((parent[cur] ?? cur) != cur) {
          cur = parent[cur]!;
        }
        var node = x;
        while ((parent[node] ?? node) != cur) {
          final next = parent[node] ?? node;
          parent[node] = cur;
          node = next;
        }
        return cur;
      }

      void union(int a, int b) {
        final ra = find(a);
        final rb = find(b);
        if (ra != rb) parent[ra] = rb;
      }

      for (final e in allTypeEntries) {
        for (final relId in e.relatedMediaIds) {
          union(e.mediaId, relId);
        }
      }

      final seenRoots = <int>{};
      final out = <WrappedMediaEntry>[];
      for (final e in sortedCandidates) {
        final root = find(e.mediaId);
        if (seenRoots.add(root)) {
          out.add(e);
          if (out.length >= limit) break;
        }
      }
      return out;
    }

    List<WrappedMediaEntry> buildRankPool(
      List<WrappedMediaEntry> periodEntries,
      List<WrappedMediaEntry> doneEntries,
      Map<int, int> favRank,
    ) {
      final byId = <int, WrappedMediaEntry>{
        for (final e in doneEntries) e.mediaId: e,
      };
      if (byId.length < 5) {
        for (final e in periodEntries) {
          if (e.listStatus == 'DROPPED' || currEval.droppedMediaIds.contains(e.mediaId)) {
            continue;
          }
          if (e.normalizedScore > 0 &&
              (currEval.activeMediaIds.contains(e.mediaId) || e.progress > 0)) {
            byId.putIfAbsent(e.mediaId, () => e);
          }
        }
      }
      final pool = byId.isNotEmpty
          ? byId.values.toList()
          : periodEntries
              .where((e) =>
                  e.listStatus != 'DROPPED' && !currEval.droppedMediaIds.contains(e.mediaId))
              .toList();
      pool.sort(makeRankCompare(favRank));
      return pool;
    }

    final animeRankPool = buildRankPool(animePeriod, animeDone, favAnimeRank);
    final mangaRankPool = buildRankPool(mangaPeriod, mangaDone, favMangaRank);

    final topAnime = dedupByFranchise(scopedRaw.animeEntries, animeRankPool, 5);
    final topManga = dedupByFranchise(scopedRaw.mangaEntries, mangaRankPool, 5);

    final List<WrappedMediaEntry> topNewAnime;
    final List<WrappedMediaEntry> topRewatchAnime;
    final List<WrappedMediaEntry> topNewManga;
    final List<WrappedMediaEntry> topRereadManga;
    if (year != null) {
      final newAnimePool = animeRankPool
          .where((e) => currEval.firstWatchedMediaIds.contains(e.mediaId))
          .toList()
        ..sort(makeRankCompare(
          favAnimeRank,
          sameYearRewatches: currEval.rewatchesInYearByMedia,
        ));
      topNewAnime = dedupByFranchise(scopedRaw.animeEntries, newAnimePool, 5);

      final rewatchAnimePool = animeRankPool
          .where((e) =>
              !currEval.firstWatchedMediaIds.contains(e.mediaId) &&
              currEval.rewatchedMediaIds.contains(e.mediaId))
          .toList();
      topRewatchAnime = dedupByFranchise(scopedRaw.animeEntries, rewatchAnimePool, 5);

      final newMangaPool = mangaRankPool
          .where((e) =>
              currEval.firstWatchedMediaIds.contains(e.mediaId) ||
              (!currEval.rewatchedMediaIds.contains(e.mediaId) &&
                  currEval.activeMediaIds.contains(e.mediaId)))
          .toList()
        ..sort(makeRankCompare(
          favMangaRank,
          sameYearRewatches: currEval.rewatchesInYearByMedia,
        ));
      topNewManga = dedupByFranchise(scopedRaw.mangaEntries, newMangaPool, 5);

      final rereadMangaPool = mangaRankPool
          .where((e) =>
              !currEval.firstWatchedMediaIds.contains(e.mediaId) &&
              currEval.rewatchedMediaIds.contains(e.mediaId))
          .toList();
      topRereadManga = dedupByFranchise(scopedRaw.mangaEntries, rereadMangaPool, 5);
    } else {
      topNewAnime = const [];
      topRewatchAnime = const [];
      topNewManga = const [];
      topRereadManga = const [];
    }

    // Chronological First & Last Completed in period.
    // Keep explicit completedAt calendar day (so late score edits don't move completion date),
    // but break same-day ties with exact completion activity timestamp (or updatedAt within ±1 day
    // to tolerate UTC vs local timezone midnight rollover).
    bool withinOneCalendarDay(DateTime candidate, DateTime day) {
      final candidateDay = DateTime(candidate.year, candidate.month, candidate.day);
      return candidateDay.difference(day).inDays.abs() <= 1;
    }

    (DateTime effectiveDay, DateTime preciseTime, int mediaId)? resolveCompletedSortKey(
      WrappedMediaEntry e,
      DateTime? actDt,
    ) {
      final hasValidYearDate =
          e.completedMonthKnown && (year == null || e.completedAt?.year == year);
      final baseDate = (hasValidYearDate ? e.completedAt : null) ??
          actDt ??
          ((year == null || e.completedAt?.year == year) ? e.completedAt : null);
      if (baseDate == null) return null;
      final effectiveDay = DateTime(baseDate.year, baseDate.month, baseDate.day);
      final updatedLocal = e.updatedAt?.toLocal();
      final DateTime preciseTime;
      if (actDt != null && (!hasValidYearDate || withinOneCalendarDay(actDt, effectiveDay))) {
        preciseTime = actDt;
      } else if (updatedLocal != null && withinOneCalendarDay(updatedLocal, effectiveDay)) {
        preciseTime = updatedLocal;
      } else {
        preciseTime = effectiveDay;
      }
      return (effectiveDay, preciseTime, e.mediaId);
    }

    int compareCompletedKeys(
      (DateTime, DateTime, int) a,
      (DateTime, DateTime, int) b,
    ) {
      final dayCmp = a.$1.compareTo(b.$1);
      if (dayCmp != 0) return dayCmp;
      final timeCmp = a.$2.compareTo(b.$2);
      if (timeCmp != 0) return timeCmp;
      return a.$3.compareTo(b.$3);
    }

    final completedPool = [...animeDone, ...mangaDone];
    final firstCandidates = <(DateTime, DateTime, int, WrappedMediaEntry)>[];
    final lastCandidates = <(DateTime, DateTime, int, WrappedMediaEntry)>[];
    for (final e in completedPool) {
      final firstKey = resolveCompletedSortKey(e, currEval.firstActivityCompletedDates[e.mediaId]);
      if (firstKey != null) {
        firstCandidates.add((firstKey.$1, firstKey.$2, firstKey.$3, e));
      }
      final lastKey = resolveCompletedSortKey(e, currEval.activityCompletedDates[e.mediaId]);
      if (lastKey != null) {
        lastCandidates.add((lastKey.$1, lastKey.$2, lastKey.$3, e));
      }
    }
    firstCandidates.sort(
      (a, b) => compareCompletedKeys((a.$1, a.$2, a.$3), (b.$1, b.$2, b.$3)),
    );
    lastCandidates.sort(
      (a, b) => compareCompletedKeys((a.$1, a.$2, a.$3), (b.$1, b.$2, b.$3)),
    );
    final firstCompleted = firstCandidates.isNotEmpty ? firstCandidates.first.$4 : null;
    final lastCompleted = lastCandidates.length > 1
        ? lastCandidates.last.$4
        : firstCompleted;

    // Hottest Take & Guilty Pleasure (scored entries with progress or completed)
    final allPeriod = [...animePeriod, ...mangaPeriod];
    WrappedHotTake? hottestTake;
    WrappedMediaEntry? guiltyPleasure;
    int maxAbsDiff = -1;
    int maxPosDiff = -1;
    for (final e in allPeriod) {
      if (e.normalizedScore <= 0 || e.globalAverageScore <= 0) continue;
      if (e.progress == 0 && e.listStatus != 'COMPLETED') continue;
      final diff = (e.normalizedScore - e.globalAverageScore).round();
      if (diff.abs() > maxAbsDiff) {
        maxAbsDiff = diff.abs();
        hottestTake = WrappedHotTake(entry: e, scoreDiff: diff);
      }
      if (diff > maxPosDiff) {
        maxPosDiff = diff;
        guiltyPleasure = e;
      }
    }

    // Binge speed & Backlog survivor & oldest/newest release
    String fastestAnimeBinge = '';
    int bestAnimeEpsPerDay = 0;
    String fastestFallbackBinge = 'Steady Hero Pace';
    int bestFallbackPerDay = 0;
    String backlogSurvivor = 'Zero Backlog Delay';
    int longestSpanDays = -1;
    WrappedMediaEntry? oldestMedia;
    WrappedMediaEntry? newestMedia;

    for (final e in allPeriod) {
      if (e.releaseYear != null && e.releaseYear! > 1950) {
        if (oldestMedia == null || e.releaseYear! < (oldestMedia.releaseYear ?? 9999)) {
          oldestMedia = e;
        }
        if (newestMedia == null || e.releaseYear! > (newestMedia.releaseYear ?? 0)) {
          newestMedia = e;
        }
      }
      final completedInTargetYear = year == null || e.completedAt?.year == year;
      if (completedInTargetYear &&
          e.startedAt != null &&
          e.completedAt != null &&
          e.startedMonthKnown &&
          e.completedMonthKnown) {
        final days = e.completedAt!.difference(e.startedAt!).inDays;
        if (days >= 0 && e.progress >= 6) {
          final span = math.max(1, days + 1);
          final pace = (e.progress / span).round();
          if (days <= 3) {
            if (e.type == 'ANIME' && pace >= bestAnimeEpsPerDay) {
              bestAnimeEpsPerDay = pace;
              fastestAnimeBinge = '${e.titleRomaji} (${e.progress} eps / ${span}d)';
            } else if (pace >= bestFallbackPerDay) {
              bestFallbackPerDay = pace;
              fastestFallbackBinge =
                  '${e.titleRomaji} (${e.progress} ${e.type == 'MANGA' ? 'ch' : 'eps'} / ${span}d)';
            }
          }
        }
        if (days > longestSpanDays) {
          longestSpanDays = days;
          backlogSurvivor = '${e.titleRomaji} (${days}d)';
        }
      }
    }
    final fastestBinge =
        fastestAnimeBinge.isNotEmpty ? fastestAnimeBinge : fastestFallbackBinge;

    // Activity & Social Pulse (always local timezone)
    final actsCurr = scopedRaw.activities
        .where((a) => year == null || a.createdAt.toLocal().year == year)
        .toList();
    final actsPrev = prevYear != null
        ? scopedRaw.activities
            .where((a) => a.createdAt.toLocal().year == prevYear)
            .toList()
        : const <WrappedActivitySample>[];

    final activeDayCounts = <String, int>{};
    final activeDayProgress = <String, int>{};
    final activeDateLabels = <String, DateTime>{};
    int statusPosts = 0;
    int messagesRecv = 0;
    int listActs = 0;
    final fanCounts = <String, int>{};
    final selfLower = raw.userName.toLowerCase();

    for (final a in actsCurr) {
      final local = a.createdAt.toLocal();
      final key = _dayKey(local);
      activeDayCounts[key] = (activeDayCounts[key] ?? 0) + 1;
      final st = (a.status ?? '').toLowerCase();
      final (progDelta, _) = parseActivityRange(a.status, a.progressText);
      final dayProg = progDelta > 0
          ? progDelta
          : (st.contains('completed') || st == 'rewatched' || st == 'reread' ? 1 : 0);
      activeDayProgress[key] = (activeDayProgress[key] ?? 0) + dayProg;
      activeDateLabels[key] = local;
      if (a.kind == 'TEXT') {
        statusPosts++;
      } else if (a.kind == 'MESSAGE') {
        messagesRecv++;
      } else {
        listActs++;
      }
      for (final liker in a.likedByNames) {
        if (liker.toLowerCase() == selfLower) continue;
        fanCounts[liker] = (fanCounts[liker] ?? 0) + 1;
      }
    }

    // Fallback to explicit completedAt (with month known) only if no activities exist for period
    if (activeDayCounts.isEmpty) {
      for (final e in allPeriod) {
        final dt = (e.completedMonthKnown ? e.completedAt : null) ??
            (e.startedMonthKnown ? e.startedAt : null);
        if (dt != null) {
          final key = _dayKey(dt);
          activeDayCounts[key] = (activeDayCounts[key] ?? 0) + 1;
          activeDateLabels[key] = dt;
        }
      }
      listActs = allPeriod.length;
    }

    String mostActiveDay = '-';
    int bestDayVal = 0;
    int bestDayProg = -1;
    activeDayCounts.forEach((key, cnt) {
      final prog = activeDayProgress[key] ?? 0;
      if (prog > bestDayProg || (prog == bestDayProg && cnt > bestDayVal)) {
        bestDayVal = cnt;
        bestDayProg = prog;
        final dt = activeDateLabels[key]!;
        mostActiveDay = '${_monthShort[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}';
      }
    });

    String biggestFan = 'Solo Hero';
    int maxFanLikes = 0;
    fanCounts.forEach((name, cnt) {
      if (cnt > maxFanLikes) {
        maxFanLikes = cnt;
        biggestFan = name;
      }
    });

    final totalDays = year == null
        ? math.max(365, activeDayCounts.length)
        : DateTime(year + 1, 1, 1).difference(DateTime(year, 1, 1)).inDays;
    final daysActive = activeDayCounts.length;

    final socialCount = statusPosts + messagesRecv;
    final sociability = socialCount >= 35
        ? 'Hero Club Idol'
        : socialCount >= 12
            ? 'Club Regular'
            : socialCount >= 3
                ? 'Warm Ally'
                : 'Quiet Strategist';

    final adultOrEcchiCount =
        allPeriod.where((e) => e.isAdult || e.genres.contains('Ecchi')).length;
    final adultRatio = allPeriod.isEmpty ? 0.0 : adultOrEcchiCount / allPeriod.length;
    final purification = adultRatio == 0
        ? 'Pure Blossom 🌸'
        : adultRatio < 0.12
            ? 'Innocent ✨'
            : adultRatio < 0.30
                ? 'Cheeky Hero 👀'
                : 'Wild Jukai 🔥';

    // Monthly Activity Dual-Line (12 months) - avoid dumping partial {month: null} dates into Jan!
    List<int> buildMonthly(
      List<WrappedMediaEntry> mediaList,
      List<WrappedActivitySample> actList,
    ) {
      final m = List<int>.filled(12, 0);
      if (actList.isNotEmpty) {
        for (final a in actList) {
          m[a.createdAt.toLocal().month - 1] += 1;
        }
      } else {
        for (final e in mediaList) {
          final dt = (e.completedMonthKnown ? e.completedAt : null) ??
              (e.startedMonthKnown ? e.startedAt : null);
          if (dt != null) m[dt.month - 1] += 1;
        }
      }
      return m;
    }

    final monthlyCurr = buildMonthly(allPeriod, actsCurr);
    final monthlyPrev = prevEval != null
        ? buildMonthly([...prevEval.animeEntries, ...prevEval.mangaEntries], actsPrev)
        : List<int>.filled(12, 0);

    int peakIdx = 0, quietIdx = 0;
    for (int i = 1; i < 12; i++) {
      if (monthlyCurr[i] > monthlyCurr[peakIdx]) peakIdx = i;
      if (monthlyCurr[i] < monthlyCurr[quietIdx]) quietIdx = i;
    }

    // 12-axis Genre Spider Radar
    List<double> buildRadar(List<WrappedMediaEntry> entries) {
      final rawCounts = List<int>.filled(radarLabels.length, 0);
      for (final e in entries) {
        for (final g in e.genres) {
          final ax = _genreToAxis[g];
          if (ax != null) {
            final idx = radarLabels.indexOf(ax);
            if (idx >= 0) rawCounts[idx]++;
          }
        }
      }
      final maxG = rawCounts.reduce(math.max);
      if (maxG <= 0) return List<double>.filled(radarLabels.length, 0);
      return rawCounts.map((c) => ((c / maxG) * 100.0).clamp(0.0, 100.0)).toList();
    }

    final tastePeriodRaw = allPeriod
        .where((e) =>
            e.listStatus != 'DROPPED' && !currEval.droppedMediaIds.contains(e.mediaId))
        .toList();
    final tastePeriod = tastePeriodRaw.isNotEmpty ? tastePeriodRaw : allPeriod;

    final genreCurr = buildRadar(tastePeriod);
    final genrePrev = prevEval != null
        ? buildRadar(() {
            final allPrev = [...prevEval.animeEntries, ...prevEval.mangaEntries];
            final prevTaste = allPrev
                .where((e) =>
                    e.listStatus != 'DROPPED' &&
                    !prevEval.droppedMediaIds.contains(e.mediaId))
                .toList();
            return prevTaste.isNotEmpty ? prevTaste : allPrev;
          }())
        : List<double>.filled(radarLabels.length, 0);

    // Format breakdown
    final fmtCounts = <String, int>{};
    for (final e in allPeriod) {
      final lbl = e.format.isEmpty ? e.type : e.format;
      fmtCounts[lbl] = (fmtCounts[lbl] ?? 0) + 1;
    }
    final fmtSorted = fmtCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final totalPeriodCount = math.max(1, allPeriod.length);
    final formatSlices = fmtSorted.take(4).map((kv) {
      return WrappedFormatSlice(
        label: kv.key,
        count: kv.value,
        percent: (kv.value / totalPeriodCount) * 100,
      );
    }).toList();

    // Tag cloud + Studios + Score histogram + Release decades
    final tagCounts = <String, int>{};
    final studioCounts = <String, int>{};
    final hist = List<int>.filled(10, 0);
    final decades = <String, int>{
      '<2005': 0,
      '05–14': 0,
      '15–19': 0,
      '20–23': 0,
      '24+': 0,
    };

    for (final e in tastePeriod) {
      for (final t in e.tags) {
        tagCounts[t] = (tagCounts[t] ?? 0) + 1;
      }
      for (final s in e.studios) {
        studioCounts[s] = (studioCounts[s] ?? 0) + 1;
      }
    }

    for (final e in allPeriod) {
      if (e.normalizedScore > 0) {
        final bucket = ((e.normalizedScore / 10).ceil() - 1).clamp(0, 9);
        hist[bucket]++;
      }
      final ry = e.releaseYear;
      if (ry != null) {
        if (ry < 2005) {
          decades['<2005'] = (decades['<2005'] ?? 0) + 1;
        } else if (ry <= 2014) {
          decades['05–14'] = (decades['05–14'] ?? 0) + 1;
        } else if (ry <= 2019) {
          decades['15–19'] = (decades['15–19'] ?? 0) + 1;
        } else if (ry <= 2023) {
          decades['20–23'] = (decades['20–23'] ?? 0) + 1;
        } else {
          decades['24+'] = (decades['24+'] ?? 0) + 1;
        }
      }
    }

    final sortedTags = tagCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxTagVal = sortedTags.isEmpty ? 1 : math.max(1, sortedTags.first.value);
    final topTags = sortedTags.take(14).map((kv) {
      final ratio = kv.value / maxTagVal;
      final tier = ratio >= 0.7 ? 3 : ratio >= 0.35 ? 2 : 1;
      return WrappedTagWeight(name: kv.key, count: kv.value, tier: tier);
    }).toList();

    final sortedStudios = studioCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topStudios = sortedStudios.take(5).map((e) => e.key).toList();

    // Hero Club Rank + Matched YuYuYu Heroine + Persona
    final totalDone = currEval.animeCompletedCount + currEval.mangaCompletedCount;
    final heroRank = totalDone >= 120
        ? 'SS'
        : totalDone >= 50
            ? 'S+'
            : totalDone >= 20
                ? 'S'
                : totalDone >= 8
                    ? 'A'
                    : 'B';

    final genreTally = <String, int>{};
    for (final e in allPeriod) {
      for (final g in e.genres) {
        genreTally[g] = (genreTally[g] ?? 0) + 1;
      }
    }
    final topGenreEntry = genreTally.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topGenre = topGenreEntry.isNotEmpty ? topGenreEntry.first.key : 'Slice of Life';

    final tasteGenreTally = <String, int>{};
    for (final e in tastePeriod) {
      for (final g in e.genres) {
        final trimmed = g.trim();
        if (trimmed.isNotEmpty) {
          tasteGenreTally[trimmed] = (tasteGenreTally[trimmed] ?? 0) + 1;
        }
      }
    }
    final sortedTasteGenres = tasteGenreTally.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    final topGenres = sortedTasteGenres.map((e) => e.key).toList();

    final movieCount = fmtCounts['MOVIE'] ?? 0;
    final movieRatio = allPeriod.isEmpty ? 0.0 : movieCount / allPeriod.length;
    final classicCount = (decades['<2005'] ?? 0) + (decades['05–14'] ?? 0);
    final classicRatio = allPeriod.isEmpty ? 0.0 : classicCount / allPeriod.length;
    final activeAxesCount = genreCurr.where((v) => v >= 20.0).length;
    final udonBowls = math.max(1, (hoursWatched * 0.6).round());
    final udonFlights = math.max(1, (hoursWatched / 2.0).round());

    final personaMatch = matchHeroinePersona(
      animeCount: animeDone.length,
      mangaCount: mangaDone.length,
      episodesWatched: currEval.episodesWatched,
      chaptersRead: currEval.chaptersRead,
      animeRewatches: currEval.animeRewatches,
      mangaRereads: currEval.mangaRereads,
      animeDropped: animeDropped,
      animeMeanScore: animeMean,
      mangaDropped: mangaDropped,
      mangaMeanScore: mangaMean,
      scope: scope,
      daysActive: daysActive,
      maxFanLikes: maxFanLikes,
      statusPosts: statusPosts,
      hottestDiff: hottestTake?.scoreDiff ?? 0,
      topGenre: topGenre,
      genreDiversityCount: activeAxesCount,
      movieRatio: movieRatio,
      classicRatio: classicRatio,
      udonBowls: udonBowls,
      totalDone: totalDone,
    );
    final matchedHeroId = YuYuYuAssets.byId(personaMatch.heroId).id;
    final personaTitle = personaMatch.personaTitle;
    final personaQuote = personaMatch.personaQuote;

    final primaryMean = scope.isMangaOnly ? mangaMean : animeMean;
    final primaryDropped = scope.isMangaOnly ? mangaDropped : animeDropped;
    final primaryRewatches =
        scope.isMangaOnly ? currEval.mangaRereads : currEval.animeRewatches;
    final rpgStats = [
      WrappedRpgStat(
        label: 'Binge Power',
        value: ((currEval.episodesWatched + currEval.chaptersRead) / 10).round().clamp(35, 100),
      ),
      WrappedRpgStat(
        label: 'Udon Stamina',
        value: (udonBowls / 3).round().clamp(40, 100),
      ),
      WrappedRpgStat(
        label: scope.isMangaOnly ? 'Reread Loyalty' : 'Rewatch Loyalty',
        value: (45 + primaryRewatches * 8).clamp(40, 100),
      ),
      WrappedRpgStat(
        label: 'Critic Precision',
        value: primaryMean > 0 ? primaryMean.round().clamp(45, 99) : 75,
      ),
      WrappedRpgStat(
        label: 'Zero-Drop Grit',
        value: (95 - primaryDropped * 4).clamp(30, 100),
      ),
    ];

    return WrappedSummary(
      year: year,
      mediaScope: scope,
      availableYears: availableYears,
      userName: raw.userName,
      avatarUrl: raw.avatarUrl,
      bannerUrl: raw.bannerUrl,
      scoreFormat: raw.scoreFormat,
      animeCompleted: currEval.animeCompletedCount,
      animeCompletedDelta:
          prevEval != null ? currEval.animeCompletedCount - prevEval.animeCompletedCount : 0,
      episodesWatched: currEval.episodesWatched,
      episodesDelta: prevEval != null ? currEval.episodesWatched - prevEval.episodesWatched : 0,
      animeDropped: animeDropped,
      animePaused: animePaused,
      animeMeanScore: animeMean,
      hoursWatched: hoursWatched,
      daysWatched: daysWatched,
      animeRewatches: currEval.animeRewatches,
      mangaCompleted: currEval.mangaCompletedCount,
      mangaCompletedDelta:
          prevEval != null ? currEval.mangaCompletedCount - prevEval.mangaCompletedCount : 0,
      chaptersRead: currEval.chaptersRead,
      chaptersDelta: prevEval != null ? currEval.chaptersRead - prevEval.chaptersRead : 0,
      volumesRead: volumesRead,
      mangaDropped: mangaDropped,
      mangaPaused: mangaPaused,
      mangaMeanScore: mangaMean,
      mangaRereads: currEval.mangaRereads,
      udonBowlsEquivalent: udonBowls,
      udonFlightsEquivalent: udonFlights,
      fastestBingeLabel: fastestBinge,
      backlogSurvivorLabel: backlogSurvivor,
      oldestTitleLabel: oldestMedia != null
          ? '${oldestMedia.titleRomaji} (${oldestMedia.releaseYear})'
          : '-',
      newestTitleLabel: newestMedia != null
          ? '${newestMedia.titleRomaji} (${newestMedia.releaseYear})'
          : '-',
      daysActive: daysActive,
      totalDaysInPeriod: totalDays,
      mostActiveDayLabel: mostActiveDay,
      statusPostsCount: statusPosts,
      messagesReceivedCount: messagesRecv,
      listActivityCount: listActs,
      biggestFanName: biggestFan,
      biggestFanLikes: maxFanLikes,
      sociabilityLabel: sociability,
      purificationLabel: purification,
      topAnime: topAnime,
      topNewAnime: topNewAnime,
      topRewatchAnime: topRewatchAnime,
      topManga: topManga,
      topNewManga: topNewManga,
      topRereadManga: topRereadManga,
      firstCompleted: firstCompleted,
      lastCompleted: lastCompleted,
      hottestTake: hottestTake,
      guiltyPleasure: guiltyPleasure,
      monthlyActivityCurrent: monthlyCurr,
      monthlyActivityPrev: monthlyPrev,
      peakMonthLabel: _monthShort[peakIdx],
      peakMonthCount: monthlyCurr[peakIdx],
      quietMonthLabel: _monthShort[quietIdx],
      quietMonthCount: monthlyCurr[quietIdx],
      radarAxes: radarLabels,
      topGenres: topGenres,
      genreRadarCurrent: genreCurr,
      genreRadarPrev: genrePrev,
      formatBreakdown: formatSlices,
      topTags: topTags,
      topStudios: topStudios,
      scoreHistogram: hist,
      releaseDecades: decades,
      heroRank: heroRank,
      personaTitle: personaTitle,
      personaQuote: personaQuote,
      matchedHeroId: matchedHeroId,
      rpgStats: rpgStats,
    );
  }

  /// Evaluates user activity telemetry across all 22 YuYuYu heroines so every
  /// Hero theme can be naturally unlocked via authentic watch/read patterns.
  static HeroinePersonaMatch matchHeroinePersona({
    required int animeCount,
    required int mangaCount,
    required int episodesWatched,
    required int chaptersRead,
    required int animeRewatches,
    required int mangaRereads,
    required int animeDropped,
    required double animeMeanScore,
    int mangaDropped = 0,
    double mangaMeanScore = 0,
    WrappedMediaScope scope = WrappedMediaScope.both,
    required int daysActive,
    required int maxFanLikes,
    required int statusPosts,
    required int hottestDiff,
    required String topGenre,
    required int genreDiversityCount,
    required double movieRatio,
    required double classicRatio,
    required int udonBowls,
    required int totalDone,
  }) {
    final isMangaOnly = scope.isMangaOnly;
    final effectiveDropped = isMangaOnly ? mangaDropped : animeDropped;
    final effectiveMean = isMangaOnly ? mangaMeanScore : animeMeanScore;
    final effectiveRewatches = isMangaOnly ? mangaRereads : animeRewatches;
    final effectiveMarathon = isMangaOnly ? chaptersRead : episodesWatched;

    // Loyalty & Manga Archetypes (prioritized for clear defining traits).
    // In Manga-only mode, skip the manga > anime shortcut so all 22 personas stay unlockable.
    if (isMangaOnly
        ? mangaRereads >= 5
        : (mangaRereads >= 3 || (mangaCount > animeCount && chaptersRead >= 300))) {
      return const HeroinePersonaMatch(
        heroId: 'hinata',
        personaTitle: 'Shrine Archivist',
        personaQuote: 'Preserves cherished manga volumes and rereads every quiet memory.',
      );
    }
    if (!isMangaOnly && mangaCount > animeCount) {
      return const HeroinePersonaMatch(
        heroId: 'itsuki',
        personaTitle: 'Moonlight Page Turner',
        personaQuote: 'Prefers soaking in stories chapter by chapter on quiet nights.',
      );
    }
    if (!isMangaOnly && animeRewatches >= 5) {
      return const HeroinePersonaMatch(
        heroId: 'sonoko',
        personaTitle: 'Mankai Loyalty Keeper',
        personaQuote: 'Always loyal to rewatching favorite titles until every scene is memorized!',
      );
    }

    // Specific Behavioral & Style Archetypes (reachable across distinct user profiles)
    if (effectiveDropped >= 5 && (topGenre == 'Psychological' || topGenre == 'Horror' || topGenre == 'Action')) {
      return const HeroinePersonaMatch(
        heroId: 'chikage',
        personaTitle: 'Twilight Scythe Rebel',
        personaQuote: 'Carves a fierce path through dark worlds and drops anything less.',
      );
    }
    if (effectiveDropped >= 4 && daysActive < 60) {
      return const HeroinePersonaMatch(
        heroId: 'suzume',
        personaTitle: 'Steadfast Shieldbearer',
        personaQuote: 'Picks battles carefully and guards watchlist sanity at every turn.',
      );
    }
    if (hottestDiff >= 30 && effectiveMean >= 80) {
      return const HeroinePersonaMatch(
        heroId: 'yumiko',
        personaTitle: 'Noble Critic Connoisseur',
        personaQuote: 'Stands proudly behind refined taste even when global scores disagree.',
      );
    }
    if (hottestDiff <= -20 || (effectiveMean > 0 && effectiveMean < 65 && totalDone >= 10)) {
      return const HeroinePersonaMatch(
        heroId: 'karin',
        personaTitle: 'Crimson Perfectionist',
        personaQuote: 'Holds every series to uncompromising Hero standards—zero mercy!',
      );
    }
    if (classicRatio >= 0.45 && totalDone >= 10) {
      return const HeroinePersonaMatch(
        heroId: 'sumi',
        personaTitle: 'Shinju Marksman',
        personaQuote: 'Locking sights onto timeless classics that stood the test of eras.',
      );
    }
    if (!isMangaOnly && movieRatio >= 0.35 && totalDone >= 8) {
      return const HeroinePersonaMatch(
        heroId: 'shizuku',
        personaTitle: 'Wild Instinct Hunter',
        personaQuote: 'Chases high-impact theatrical features with razor-sharp focus.',
      );
    }
    if (maxFanLikes >= 15 || statusPosts >= 12) {
      return const HeroinePersonaMatch(
        heroId: 'aya',
        personaTitle: 'Gentle Tea-Time Curator',
        personaQuote: 'Shares heartfelt reviews and keeps Hero Club threads warm all year.',
      );
    }
    if (daysActive >= 240 && totalDone >= 80) {
      return const HeroinePersonaMatch(
        heroId: 'utano',
        personaTitle: 'Harvest Marathon Hero',
        personaQuote: 'Cultivates a bountiful year-round harvest of completed stories!',
      );
    }
    if (daysActive >= 180 && effectiveDropped == 0) {
      return const HeroinePersonaMatch(
        heroId: 'mito',
        personaTitle: 'Calm Waters Supporter',
        personaQuote: 'Steady daily consistency with zero dropped titles across the seasons.',
      );
    }
    if (udonBowls >= 400 || effectiveMarathon >= 1800) {
      return const HeroinePersonaMatch(
        heroId: 'takashima',
        personaTitle: 'Pioneer Dawn Striker',
        personaQuote: 'Charges through massive episode marathons with unstoppable Hero grit!',
      );
    }
    if (totalDone >= 70 && effectiveMarathon >= 800 && topGenre == 'Action') {
      return const HeroinePersonaMatch(
        heroId: 'mebuki',
        personaTitle: 'Sentinel Commander',
        personaQuote: 'Commands ambitious season lineups and brings every series home!',
      );
    }
    if (effectiveRewatches >= 2 && (topGenre == 'Action' || topGenre == 'Adventure')) {
      return const HeroinePersonaMatch(
        heroId: 'gin',
        personaTitle: 'Twin-Blade Vanguard',
        personaQuote: 'Dives headfirst into thrilling bouts and revisits proudest victories!',
      );
    }
    if (genreDiversityCount >= 8) {
      return const HeroinePersonaMatch(
        heroId: 'tamako',
        personaTitle: 'Iron-Hearted Protector',
        personaQuote: 'Embraces every genre with big-sister warmth and unstoppable curiosity!',
      );
    }

    // Genre-driven Core Heroines
    if (topGenre == 'Mystery' || topGenre == 'Sci-Fi' || topGenre == 'Thriller') {
      return const HeroinePersonaMatch(
        heroId: 'anzu',
        personaTitle: 'Quiet Strategist Scholar',
        personaQuote: 'Reads between every clue and unravels intricate mysteries calmly.',
      );
    }
    if (topGenre == 'Comedy' || topGenre == 'Slice of Life') {
      return const HeroinePersonaMatch(
        heroId: 'fuu',
        personaTitle: 'Comfy Club President',
        personaQuote: 'Turns busy days into cozy, laughter-filled moments with a favorite club.',
      );
    }
    if (topGenre == 'Action' || topGenre == 'Adventure' || topGenre == 'Sports') {
      return const HeroinePersonaMatch(
        heroId: 'wakaba',
        personaTitle: 'Vanguard Storm Striker',
        personaQuote: 'Always leading the charge for spectacular action and determined battles!',
      );
    }
    if (topGenre == 'Drama' || topGenre == 'Psychological' || topGenre == 'Romance') {
      return const HeroinePersonaMatch(
        heroId: 'mimori',
        personaTitle: 'Sakura Tactician',
        personaQuote: 'Appreciates deeply emotional stories with razor-sharp critical taste.',
      );
    }
    if (topGenre == 'Fantasy' || topGenre == 'Mahou Shoujo' || topGenre == 'Music') {
      return const HeroinePersonaMatch(
        heroId: 'yuuna',
        personaTitle: 'Full Bloom Storyteller',
        personaQuote: 'Full of energy diving into magical worlds, friendship, and wonder!',
      );
    }
    return const HeroinePersonaMatch(
      heroId: 'akamine',
      personaTitle: 'Bofuu Genre Explorer',
      personaQuote: 'Always ready to explore new genres over a warm bowl of curry udon!',
    );
  }
}
