import 'dart:math' as math;

import '../../../core/constants/yuyuyu_assets.dart';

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
  final List<String> genres;
  final List<String> tags;
  final List<String> studios;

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
    required this.genres,
    required this.tags,
    required this.studios,
  });

  String preferredTitle(String lang) {
    final l = lang.toUpperCase();
    if (l == 'ENGLISH' && titleEnglish != null && titleEnglish!.trim().isNotEmpty) {
      return titleEnglish!.trim();
    }
    if (l == 'NATIVE' && titleNative != null && titleNative!.trim().isNotEmpty) {
      return titleNative!.trim();
    }
    return titleRomaji.isNotEmpty ? titleRomaji : (titleEnglish ?? titleNative ?? 'Untitled');
  }

  /// Primary timestamp used to attribute completion or activity to a calendar year.
  DateTime? get effectiveDate => completedAt ?? updatedAt ?? startedAt;
}

class WrappedActivitySample {
  final int id;
  final String kind; // 'TEXT', 'MESSAGE', 'ANIME_LIST', 'MANGA_LIST'
  final DateTime createdAt;
  final int replyCount;
  final List<String> likedByNames;

  const WrappedActivitySample({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.replyCount,
    required this.likedByNames,
  });
}

class WrappedRawData {
  final int userId;
  final String userName;
  final String? avatarUrl;
  final String? bannerUrl;
  final String scoreFormat;
  final List<WrappedMediaEntry> animeEntries;
  final List<WrappedMediaEntry> mangaEntries;
  final List<WrappedActivitySample> activities;

  const WrappedRawData({
    required this.userId,
    required this.userName,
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

class WrappedSummary {
  final int? year; // null => All-Time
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
  final String sociabilityLabel;
  final String purificationLabel;

  // Collections & picks
  final List<WrappedMediaEntry> topAnime;
  final List<WrappedMediaEntry> topManga;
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
    required this.sociabilityLabel,
    required this.purificationLabel,
    required this.topAnime,
    required this.topManga,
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

  static DateTime? parseFuzzyDate(Map<String, dynamic>? fuzzy) {
    if (fuzzy == null) return null;
    final y = fuzzy['year'] as int?;
    if (y == null || y <= 0) return null;
    final m = (fuzzy['month'] as int?) ?? 1;
    final d = (fuzzy['day'] as int?) ?? 1;
    return DateTime(y, m.clamp(1, 12), d.clamp(1, 28));
  }

  static List<int> extractAvailableYears(WrappedRawData raw, {int? currentYear}) {
    final nowY = currentYear ?? DateTime.now().year;
    final years = <int>{nowY, nowY - 1};
    for (final e in [...raw.animeEntries, ...raw.mangaEntries]) {
      final dt = e.effectiveDate;
      if (dt != null && dt.year >= 2005 && dt.year <= nowY + 1) {
        years.add(dt.year);
      }
    }
    for (final a in raw.activities) {
      if (a.createdAt.year >= 2005 && a.createdAt.year <= nowY + 1) {
        years.add(a.createdAt.year);
      }
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// Picks the smartest default year (prefers current year if user has activity/entries there,
  /// otherwise most recent year with data, falling back to current year).
  static int pickDefaultYear(WrappedRawData raw, {int? nowYear}) {
    final cy = nowYear ?? DateTime.now().year;
    final hasCurrent = _hasDataForYear(raw, cy);
    if (hasCurrent) return cy;
    final years = extractAvailableYears(raw, currentYear: cy);
    for (final y in years) {
      if (_hasDataForYear(raw, y)) return y;
    }
    return cy;
  }

  static bool _hasDataForYear(WrappedRawData raw, int y) {
    for (final e in [...raw.animeEntries, ...raw.mangaEntries]) {
      if (e.effectiveDate?.year == y) return true;
    }
    for (final a in raw.activities) {
      if (a.createdAt.year == y) return true;
    }
    return false;
  }

  static bool _matchesYear(WrappedMediaEntry e, int? targetYear) {
    if (targetYear == null) return true;
    return e.effectiveDate?.year == targetYear;
  }

  static bool _isFinishedStatus(WrappedMediaEntry e) =>
      e.listStatus == 'COMPLETED' || e.listStatus == 'REPEATING' || e.repeat > 0;

  static WrappedSummary compute(WrappedRawData raw, {int? year, int? referenceYear}) {
    final availableYears = extractAvailableYears(raw, currentYear: referenceYear);
    final animePeriod = raw.animeEntries.where((e) => _matchesYear(e, year)).toList();
    final mangaPeriod = raw.mangaEntries.where((e) => _matchesYear(e, year)).toList();

    final prevYear = year != null ? year - 1 : null;
    final animePrev = prevYear != null
        ? raw.animeEntries.where((e) => _matchesYear(e, prevYear)).toList()
        : const <WrappedMediaEntry>[];
    final mangaPrev = prevYear != null
        ? raw.mangaEntries.where((e) => _matchesYear(e, prevYear)).toList()
        : const <WrappedMediaEntry>[];

    // Anime stats
    final animeDone = animePeriod.where(_isFinishedStatus).toList();
    final animePrevDone = animePrev.where(_isFinishedStatus).toList();
    final animeEps = animePeriod.fold<int>(
      0,
      (sum, e) => sum + e.progress + (e.repeat * (e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress)),
    );
    final animePrevEps = animePrev.fold<int>(
      0,
      (sum, e) => sum + e.progress + (e.repeat * (e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress)),
    );
    final animeDropped = animePeriod.where((e) => e.listStatus == 'DROPPED').length;
    final animePaused = animePeriod.where((e) => e.listStatus == 'PAUSED').length;
    final animeScored = animePeriod.where((e) => e.normalizedScore > 0).toList();
    final animeMean = animeScored.isEmpty
        ? 0.0
        : animeScored.fold<double>(0, (s, e) => s + e.normalizedScore) / animeScored.length;
    final animeRewatches = animePeriod.fold<int>(0, (s, e) => s + e.repeat);

    final totalMinutes = animePeriod.fold<int>(0, (sum, e) {
      final mins = e.durationMinutes > 0 ? e.durationMinutes : 24;
      final watchedEps = e.progress + (e.repeat * (e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress));
      return sum + watchedEps * mins;
    });
    final hoursWatched = totalMinutes / 60.0;
    final daysWatched = hoursWatched / 24.0;

    // Manga stats
    final mangaDone = mangaPeriod.where(_isFinishedStatus).toList();
    final mangaPrevDone = mangaPrev.where(_isFinishedStatus).toList();
    final chaptersRead = mangaPeriod.fold<int>(
      0,
      (sum, e) => sum + e.progress + (e.repeat * (e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress)),
    );
    final chaptersPrev = mangaPrev.fold<int>(
      0,
      (sum, e) => sum + e.progress + (e.repeat * (e.totalEpisodesOrChapters > 0 ? e.totalEpisodesOrChapters : e.progress)),
    );
    final volumesRead = mangaPeriod.fold<int>(0, (s, e) => s + e.progressVolumes);
    final mangaDropped = mangaPeriod.where((e) => e.listStatus == 'DROPPED').length;
    final mangaPaused = mangaPeriod.where((e) => e.listStatus == 'PAUSED').length;
    final mangaScored = mangaPeriod.where((e) => e.normalizedScore > 0).toList();
    final mangaMean = mangaScored.isEmpty
        ? 0.0
        : mangaScored.fold<double>(0, (s, e) => s + e.normalizedScore) / mangaScored.length;
    final mangaRereads = mangaPeriod.fold<int>(0, (s, e) => s + e.repeat);

    // Top 5 Anime & Manga
    int rankCompare(WrappedMediaEntry a, WrappedMediaEntry b) {
      final s = b.normalizedScore.compareTo(a.normalizedScore);
      if (s != 0) return s;
      final r = b.repeat.compareTo(a.repeat);
      if (r != 0) return r;
      final g = b.globalAverageScore.compareTo(a.globalAverageScore);
      if (g != 0) return g;
      return b.progress.compareTo(a.progress);
    }

    final topAnimeList = [...animeDone.isNotEmpty ? animeDone : animePeriod]..sort(rankCompare);
    final topMangaList = [...mangaDone.isNotEmpty ? mangaDone : mangaPeriod]..sort(rankCompare);

    // Chronological First & Last Completed
    final combinedCompleted = [...animeDone, ...mangaDone]
      ..removeWhere((e) => e.effectiveDate == null)
      ..sort((a, b) => a.effectiveDate!.compareTo(b.effectiveDate!));
    final firstCompleted = combinedCompleted.isNotEmpty ? combinedCompleted.first : null;
    final lastCompleted = combinedCompleted.length > 1
        ? combinedCompleted.last
        : firstCompleted;

    // Hottest Take & Guilty Pleasure
    final allPeriod = [...animePeriod, ...mangaPeriod];
    WrappedHotTake? hottestTake;
    WrappedMediaEntry? guiltyPleasure;
    int maxAbsDiff = -1;
    int maxPosDiff = -1;
    for (final e in allPeriod) {
      if (e.normalizedScore <= 0 || e.globalAverageScore <= 0) continue;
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
    String fastestBinge = 'Steady Hero Pace';
    int bestEpsPerDay = 0;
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
      if (e.startedAt != null && e.completedAt != null) {
        final days = e.completedAt!.difference(e.startedAt!).inDays;
        if (days >= 0 && e.progress >= 6) {
          final span = math.max(1, days + 1);
          final pace = (e.progress / span).round();
          if (pace >= bestEpsPerDay && days <= 3) {
            bestEpsPerDay = pace;
            fastestBinge = '${e.titleRomaji} (${e.progress} ${e.type == 'MANGA' ? 'ch' : 'eps'} / ${span}d)';
          }
        }
        if (days > longestSpanDays) {
          longestSpanDays = days;
          backlogSurvivor = '${e.titleRomaji} (${days}d)';
        }
      }
    }

    // Activity & Social Pulse
    final actsCurr = raw.activities.where((a) => year == null || a.createdAt.year == year).toList();
    final actsPrev = prevYear != null
        ? raw.activities.where((a) => a.createdAt.year == prevYear).toList()
        : const <WrappedActivitySample>[];

    final activeDayCounts = <String, int>{};
    final activeDateLabels = <String, DateTime>{};
    int statusPosts = 0;
    int messagesRecv = 0;
    int listActs = 0;
    final fanCounts = <String, int>{};
    final selfLower = raw.userName.toLowerCase();

    for (final a in actsCurr) {
      final key = '${a.createdAt.year}-${a.createdAt.month}-${a.createdAt.day}';
      activeDayCounts[key] = (activeDayCounts[key] ?? 0) + 1;
      activeDateLabels[key] = a.createdAt;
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

    // Fallback active days from completed/updated dates if activity history window didn't cover everything
    if (activeDayCounts.isEmpty) {
      for (final e in allPeriod) {
        final dt = e.effectiveDate;
        if (dt != null) {
          final key = '${dt.year}-${dt.month}-${dt.day}';
          activeDayCounts[key] = (activeDayCounts[key] ?? 0) + 1;
          activeDateLabels[key] = dt;
        }
      }
      listActs = allPeriod.length;
    }

    String mostActiveDay = '-';
    int bestDayVal = 0;
    activeDayCounts.forEach((key, cnt) {
      if (cnt > bestDayVal) {
        bestDayVal = cnt;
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
        : (DateTime(year + 1, 1, 1).difference(DateTime(year, 1, 1)).inDays);
    final daysActive = activeDayCounts.length;

    final socialCount = statusPosts + messagesRecv;
    final sociability = socialCount >= 35
        ? 'Hero Club Idol'
        : socialCount >= 12
            ? 'Club Regular'
            : socialCount >= 3
                ? 'Warm Ally'
                : 'Quiet Strategist';

    final adultOrEcchiCount = allPeriod
        .where((e) => e.isAdult || e.genres.contains('Ecchi'))
        .length;
    final adultRatio = allPeriod.isEmpty ? 0.0 : adultOrEcchiCount / allPeriod.length;
    final purification = adultRatio == 0
        ? 'Pure Blossom 🌸'
        : adultRatio < 0.12
            ? 'Innocent ✨'
            : adultRatio < 0.30
                ? 'Cheeky Hero 👀'
                : 'Wild Jukai 🔥';

    // Monthly Activity Dual-Line (12 months)
    List<int> buildMonthly(List<WrappedMediaEntry> mediaList, List<WrappedActivitySample> actList) {
      final m = List<int>.filled(12, 0);
      if (actList.isNotEmpty) {
        for (final a in actList) {
          m[a.createdAt.month - 1] += 1;
        }
      } else {
        for (final e in mediaList) {
          final dt = e.effectiveDate;
          if (dt != null) m[dt.month - 1] += 1;
        }
      }
      return m;
    }

    final monthlyCurr = buildMonthly(allPeriod, actsCurr);
    final monthlyPrev = buildMonthly([...animePrev, ...mangaPrev], actsPrev);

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

    final genreCurr = buildRadar(allPeriod);
    final genrePrev = buildRadar([...animePrev, ...mangaPrev]);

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

    for (final e in allPeriod) {
      for (final t in e.tags) {
        tagCounts[t] = (tagCounts[t] ?? 0) + 1;
      }
      for (final s in e.studios) {
        studioCounts[s] = (studioCounts[s] ?? 0) + 1;
      }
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
    final totalDone = animeDone.length + mangaDone.length;
    final heroRank = totalDone >= 120
        ? 'SS'
        : totalDone >= 50
            ? 'S+'
            : totalDone >= 20
                ? 'S'
                : totalDone >= 8
                    ? 'A'
                    : 'B';

    // Determine dominant genre for persona matching
    final genreTally = <String, int>{};
    for (final e in allPeriod) {
      for (final g in e.genres) {
        genreTally[g] = (genreTally[g] ?? 0) + 1;
      }
    }
    final topGenreEntry = (genreTally.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
    final topGenre = topGenreEntry.isNotEmpty ? topGenreEntry.first.key : 'Slice of Life';

    String matchedHeroId;
    String personaTitle;
    String personaQuote;
    if (mangaDone.length > animeDone.length) {
      matchedHeroId = 'itsuki';
      personaTitle = 'Moonlight Page Turner';
      personaQuote = 'Lebih suka menyerap kisah chapter demi chapter dengan tenang di malam hari.';
    } else if (animeRewatches >= 5) {
      matchedHeroId = 'sonoko';
      personaTitle = 'Mankai Loyalty Keeper';
      personaQuote = 'Selalu setia menonton ulang judul kesayangan hingga hafal setiap adegannya!';
    } else if (topGenre == 'Comedy' || topGenre == 'Slice of Life') {
      matchedHeroId = 'fuu';
      personaTitle = 'Comfy Club President';
      personaQuote = 'Mengubah hari sibuk jadi santai penuh tawa bareng klub sekolah favorit.';
    } else if (topGenre == 'Action' || topGenre == 'Adventure') {
      matchedHeroId = 'wakaba';
      personaTitle = 'Vanguard Storm Striker';
      personaQuote = 'Selalu terdepan memburu aksi spektakuler dan pertarungan penuh tekad!';
    } else if (topGenre == 'Drama' || topGenre == 'Psychological') {
      matchedHeroId = 'mimori';
      personaTitle = 'Sakura Tactician';
      personaQuote = 'Menghargai cerita penuh emosi mendalam dengan penilaian super cermat.';
    } else if (topGenre == 'Fantasy' || topGenre == 'Mahou Shoujo') {
      matchedHeroId = 'yuuna';
      personaTitle = 'Full Bloom Storyteller';
      personaQuote = 'Penuh semangat menyelami dunia magis, persahabatan, dan keajaiban!';
    } else {
      matchedHeroId = 'akamine';
      personaTitle = 'Hero Club Explorer';
      personaQuote = 'Selalu siap mencoba berbagai genre baru sambil menikmati semangkuk udon!';
    }
    // Guarantee matchedHeroId always resolves cleanly in YuYuYuAssets
    matchedHeroId = YuYuYuAssets.byId(matchedHeroId).id;

    final udonBowls = math.max(1, (hoursWatched * 0.6).round());
    final udonFlights = math.max(1, (hoursWatched / 2.0).round());

    final rpgStats = [
      WrappedRpgStat(label: 'Binge Power', value: ((animeEps + chaptersRead) / 10).round().clamp(35, 100)),
      WrappedRpgStat(label: 'Udon Stamina', value: (udonBowls / 3).round().clamp(40, 100)),
      WrappedRpgStat(label: 'Rewatch Loyalty', value: (45 + animeRewatches * 8).clamp(40, 100)),
      WrappedRpgStat(label: 'Critic Precision', value: animeMean > 0 ? animeMean.round().clamp(45, 99) : 75),
      WrappedRpgStat(label: 'Zero-Drop Grit', value: (95 - animeDropped * 4).clamp(30, 100)),
    ];

    return WrappedSummary(
      year: year,
      availableYears: availableYears,
      userName: raw.userName,
      avatarUrl: raw.avatarUrl,
      bannerUrl: raw.bannerUrl,
      scoreFormat: raw.scoreFormat,
      animeCompleted: animeDone.length,
      animeCompletedDelta: animeDone.length - animePrevDone.length,
      episodesWatched: animeEps,
      episodesDelta: animeEps - animePrevEps,
      animeDropped: animeDropped,
      animePaused: animePaused,
      animeMeanScore: animeMean,
      hoursWatched: hoursWatched,
      daysWatched: daysWatched,
      animeRewatches: animeRewatches,
      mangaCompleted: mangaDone.length,
      mangaCompletedDelta: mangaDone.length - mangaPrevDone.length,
      chaptersRead: chaptersRead,
      chaptersDelta: chaptersRead - chaptersPrev,
      volumesRead: volumesRead,
      mangaDropped: mangaDropped,
      mangaPaused: mangaPaused,
      mangaMeanScore: mangaMean,
      mangaRereads: mangaRereads,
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
      sociabilityLabel: sociability,
      purificationLabel: purification,
      topAnime: topAnimeList.take(5).toList(),
      topManga: topMangaList.take(5).toList(),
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
}
