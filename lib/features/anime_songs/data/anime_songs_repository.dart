import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/text_util.dart';

final animeSongsRepositoryProvider = Provider<AnimeSongsRepository>((ref) {
  return AnimeSongsRepository(ref.watch(apiClientProvider));
});

enum AnimeSongCategory {
  all,
  opening,
  ending,
  insert,
}

enum AnimeSongSort {
  defaultOrder,
  seasonYearDesc,
  seasonYearAsc,
  animeTitleAsc,
  songTitleAsc,
}

class AnimeListMeta {
  final int anilistId;
  final String preferredTitle;
  final String? coverUrl;
  final String listStatus;
  final String? season;
  final int? seasonYear;

  const AnimeListMeta({
    required this.anilistId,
    required this.preferredTitle,
    this.coverUrl,
    required this.listStatus,
    this.season,
    this.seasonYear,
  });
}

class AnimeSongItem {
  final String trackId;
  final int? anilistId;
  final String animeTitle;
  final String animeJpName;
  final String animeEnName;
  final String? animeVintage;
  final String? season;
  final int? seasonYear;
  final String? coverUrl;
  final String? listStatus;
  final String songType;
  final String shortBadge;
  final AnimeSongCategory category;
  final String songName;
  final String artist;
  final int? songLengthSeconds;
  final List<String> audioUrls;
  final List<String> videoUrls;

  const AnimeSongItem({
    required this.trackId,
    this.anilistId,
    required this.animeTitle,
    required this.animeJpName,
    required this.animeEnName,
    this.animeVintage,
    this.season,
    this.seasonYear,
    this.coverUrl,
    this.listStatus,
    required this.songType,
    required this.shortBadge,
    required this.category,
    required this.songName,
    required this.artist,
    this.songLengthSeconds,
    required this.audioUrls,
    required this.videoUrls,
  });

  bool get hasAudio => audioUrls.isNotEmpty;
  bool get hasVideo => videoUrls.isNotEmpty;

  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return animeTitle.toLowerCase().contains(q) ||
        animeJpName.toLowerCase().contains(q) ||
        animeEnName.toLowerCase().contains(q) ||
        songName.toLowerCase().contains(q) ||
        artist.toLowerCase().contains(q) ||
        shortBadge.toLowerCase().contains(q);
  }

  AnimeSongItem copyWith({
    String? coverUrl,
    String? animeTitle,
    String? listStatus,
    String? season,
    int? seasonYear,
  }) {
    return AnimeSongItem(
      trackId: trackId,
      anilistId: anilistId,
      animeTitle: animeTitle ?? this.animeTitle,
      animeJpName: animeJpName,
      animeEnName: animeEnName,
      animeVintage: animeVintage,
      season: season ?? this.season,
      seasonYear: seasonYear ?? this.seasonYear,
      coverUrl: coverUrl ?? this.coverUrl,
      listStatus: listStatus ?? this.listStatus,
      songType: songType,
      shortBadge: shortBadge,
      category: category,
      songName: songName,
      artist: artist,
      songLengthSeconds: songLengthSeconds,
      audioUrls: audioUrls,
      videoUrls: videoUrls,
    );
  }
}

class AnimeSongsSearchResult {
  final List<AnimeSongItem> items;
  final bool isRankedTimeFallback;

  const AnimeSongsSearchResult({
    required this.items,
    this.isRankedTimeFallback = false,
  });
}

class MyListSongsPage {
  final List<AnimeSongItem> items;
  final int loadedAnimeCount;
  final int totalAnimeCount;
  final bool isRankedTimeFallback;

  const MyListSongsPage({
    required this.items,
    required this.loadedAnimeCount,
    required this.totalAnimeCount,
    this.isRankedTimeFallback = false,
  });
}

class AnimeSongsRepository {
  final ApiClient _apiClient;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  final Map<int, List<Map<String, dynamic>>> _rawByAnilistId = {};
  final Map<int, String?> _coverCache = {};
  final Map<String, AnimeSongsSearchResult> _exploreSearchCache = {};
  final Map<String, List<AnimeSongItem>> _exploreFilterCache = {};

  AnimeSongsRepository(this._apiClient);

  static const String _searchAnimeIdsQuery = r'''
    query SearchAnimeForSongs($search: String) {
      Page(page: 1, perPage: 8) {
        media(search: $search, type: ANIME, isAdult: false) {
          id
          title {
            romaji
            english
            native
            userPreferred
          }
          coverImage {
            large
            medium
          }
          season
          seasonYear
          startDate {
            year
          }
        }
      }
    }
  ''';

  static const String _trendingAnimeQuery = r'''
    query TrendingAnimeForSongs {
      Page(page: 1, perPage: 15) {
        media(type: ANIME, sort: [TRENDING_DESC, POPULARITY_DESC], isAdult: false) {
          id
          title {
            romaji
            english
            native
            userPreferred
          }
          coverImage {
            large
            medium
          }
          season
          seasonYear
          startDate {
            year
          }
        }
      }
    }
  ''';

  static const String _exploreBySeasonQuery = r'''
    query ExploreAnimeBySeasonForSongs($season: MediaSeason, $seasonYear: Int) {
      Page(page: 1, perPage: 20) {
        media(season: $season, seasonYear: $seasonYear, type: ANIME, sort: [POPULARITY_DESC, TRENDING_DESC], isAdult: false) {
          id
          title {
            romaji
            english
            native
            userPreferred
          }
          coverImage {
            large
            medium
          }
          season
          seasonYear
          startDate {
            year
          }
        }
      }
    }
  ''';

  static const String _userLookupQuery = r'''
    query LookupUserForAnimeSongs($name: String) {
      User(name: $name) {
        id
        name
        avatar {
          large
          medium
        }
      }
    }
  ''';

  static const String _batchAnimeCoversQuery = r'''
    query BatchAnimeCovers($ids: [Int]) {
      Page(page: 1, perPage: 50) {
        media(id_in: $ids, type: ANIME) {
          id
          coverImage {
            medium
            large
          }
        }
      }
    }
  ''';

  static const List<String> _statusPriority = [
    'CURRENT',
    'REPEATING',
    'COMPLETED',
    'PLANNING',
    'PAUSED',
    'DROPPED',
  ];

  static List<String> buildCdnUrls(String? asset) {
    final trimmed = asset?.trim() ?? '';
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return [trimmed];
    }
    return [
      'https://eudist.animemusicquiz.com/$trimmed',
      'https://naedist.animemusicquiz.com/$trimmed',
    ];
  }

  static int _categoryOrder(AnimeSongCategory c) {
    switch (c) {
      case AnimeSongCategory.opening:
        return 0;
      case AnimeSongCategory.ending:
        return 1;
      case AnimeSongCategory.insert:
        return 2;
      case AnimeSongCategory.all:
        return 3;
    }
  }

  static int _extractThemeNumber(String songType) {
    final m = RegExp(r'\d+').firstMatch(songType);
    return m != null ? (int.tryParse(m.group(0)!) ?? 999) : 999;
  }

  static int compareSongsWithinAnime(AnimeSongItem a, AnimeSongItem b) {
    final catCmp = _categoryOrder(a.category).compareTo(_categoryOrder(b.category));
    if (catCmp != 0) return catCmp;
    final numCmp = _extractThemeNumber(a.songType).compareTo(_extractThemeNumber(b.songType));
    if (numCmp != 0) return numCmp;
    return a.songName.toLowerCase().compareTo(b.songName.toLowerCase());
  }

  static final RegExp _vintageRegex = RegExp(
    r'^(WINTER|SPRING|SUMMER|FALL|AUTUMN)\s+(\d{4})$',
    caseSensitive: false,
  );

  /// Parses AniSongDB vintage strings like `"Fall 2023"` or `"Autumn 2022"` into `('FALL', 2023)`.
  static (String?, int?) parseAnimeVintage(String? vintage) {
    final trimmed = vintage?.trim() ?? '';
    if (trimmed.isEmpty) return (null, null);
    final match = _vintageRegex.firstMatch(trimmed);
    if (match == null) return (null, null);
    var season = match.group(1)!.toUpperCase();
    if (season == 'AUTUMN') season = 'FALL';
    final year = int.tryParse(match.group(2)!);
    return (season, year);
  }

  static int seasonRank(String? season) {
    switch (season?.trim().toUpperCase()) {
      case 'WINTER':
        return 0;
      case 'SPRING':
        return 1;
      case 'SUMMER':
        return 2;
      case 'FALL':
      case 'AUTUMN':
        return 3;
      default:
        return -1;
    }
  }

  static int seasonYearSortKey(String? season, int? year) {
    if (year == null) return 0;
    final rank = seasonRank(season);
    return year * 10 + (rank >= 0 ? rank : 0);
  }

  static int compareSeasonYear(
    String? seasonA,
    int? yearA,
    String? seasonB,
    int? yearB, {
    required bool descending,
  }) {
    if (yearA == null && yearB == null) return 0;
    if (yearA == null) return 1;
    if (yearB == null) return -1;
    final yearCmp = descending ? yearB.compareTo(yearA) : yearA.compareTo(yearB);
    if (yearCmp != 0) return yearCmp;
    final rankA = seasonRank(seasonA);
    final rankB = seasonRank(seasonB);
    if (rankA < 0 && rankB < 0) return 0;
    if (rankA < 0) return 1;
    if (rankB < 0) return -1;
    return descending ? rankB.compareTo(rankA) : rankA.compareTo(rankB);
  }

  /// Filters song items by optional [seasonFilter] (`WINTER`..`FALL`) and [yearFilter].
  static List<AnimeSongItem> filterBySeasonAndYear(
    List<AnimeSongItem> items, {
    String? seasonFilter,
    int? yearFilter,
  }) {
    final rawSeason = seasonFilter?.trim().toUpperCase();
    final normSeason = (rawSeason == null || rawSeason.isEmpty || rawSeason == 'ALL')
        ? null
        : (rawSeason == 'AUTUMN' ? 'FALL' : rawSeason);
    if (normSeason == null && yearFilter == null) {
      return List<AnimeSongItem>.from(items);
    }
    return [
      for (final item in items)
        if ((normSeason == null || item.season?.toUpperCase() == normSeason) &&
            (yearFilter == null || item.seasonYear == yearFilter))
          item,
    ];
  }

  /// Returns a sorted copy of [items] according to [sort].
  static List<AnimeSongItem> sortSongs(
    List<AnimeSongItem> items,
    AnimeSongSort sort,
  ) {
    final copy = List<AnimeSongItem>.from(items);
    switch (sort) {
      case AnimeSongSort.defaultOrder:
        return copy;
      case AnimeSongSort.seasonYearDesc:
      case AnimeSongSort.seasonYearAsc:
        final descending = sort == AnimeSongSort.seasonYearDesc;
        copy.sort((a, b) {
          final syCmp = compareSeasonYear(
            a.season,
            a.seasonYear,
            b.season,
            b.seasonYear,
            descending: descending,
          );
          if (syCmp != 0) return syCmp;
          final titleCmp =
              a.animeTitle.toLowerCase().compareTo(b.animeTitle.toLowerCase());
          if (titleCmp != 0) return titleCmp;
          return compareSongsWithinAnime(a, b);
        });
        return copy;
      case AnimeSongSort.animeTitleAsc:
        copy.sort((a, b) {
          final titleCmp =
              a.animeTitle.toLowerCase().compareTo(b.animeTitle.toLowerCase());
          if (titleCmp != 0) return titleCmp;
          return compareSongsWithinAnime(a, b);
        });
        return copy;
      case AnimeSongSort.songTitleAsc:
        copy.sort((a, b) {
          final songCmp =
              a.songName.toLowerCase().compareTo(b.songName.toLowerCase());
          if (songCmp != 0) return songCmp;
          final titleCmp =
              a.animeTitle.toLowerCase().compareTo(b.animeTitle.toLowerCase());
          if (titleCmp != 0) return titleCmp;
          return compareSongsWithinAnime(a, b);
        });
        return copy;
    }
  }

  /// Parses raw AniSongDB rows into [AnimeSongItem]s, filtering dubs, empty assets,
  /// duplicates, and applying category filtering.
  static List<AnimeSongItem> parseRawSongs(
    List<dynamic> rawItems, {
    String titleLanguage = 'ROMAJI',
    Map<int, AnimeListMeta> metaByAnilistId = const {},
    Map<int, String?> coverFallback = const {},
    AnimeSongCategory filterCategory = AnimeSongCategory.all,
  }) {
    final List<AnimeSongItem> results = [];
    final Set<String> seenKeys = {};
    final bool preferEnglish = titleLanguage.toUpperCase() == 'ENGLISH';

    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      if (item['isDub'] == true) continue;

      final linked = item['linked_ids'];
      final anilistId = linked is Map ? (linked['anilist'] as num?)?.toInt() : null;
      final songType = (item['songType'] as String? ?? 'Theme').trim();
      final lowerType = songType.toLowerCase();
      final isOpening = lowerType.startsWith('opening');
      final isEnding = lowerType.startsWith('ending');

      final AnimeSongCategory category = isOpening
          ? AnimeSongCategory.opening
          : (isEnding ? AnimeSongCategory.ending : AnimeSongCategory.insert);
      if (filterCategory != AnimeSongCategory.all && category != filterCategory) {
        continue;
      }

      final audioUrls = buildCdnUrls(item['audio'] as String?);
      final hqUrls = buildCdnUrls(item['HQ'] as String?);
      final videoUrls = hqUrls.isNotEmpty ? hqUrls : buildCdnUrls(item['MQ'] as String?);
      if (audioUrls.isEmpty && videoUrls.isEmpty) continue;

      final songName = (item['songName'] as String? ?? 'Unknown Title').trim();
      final artist = (item['songArtist'] as String? ?? 'Unknown Artist').trim();
      final dedupKey =
          '${anilistId ?? 0}|$lowerType|${songName.toLowerCase()}|${artist.toLowerCase()}';
      if (!seenKeys.add(dedupKey)) continue;

      final numMatch = RegExp(r'\d+').firstMatch(songType);
      final numSuffix = numMatch != null ? ' ${numMatch.group(0)}' : '';
      final shortBadge = isOpening
          ? 'OP$numSuffix'
          : (isEnding ? 'ED$numSuffix' : 'IN$numSuffix');

      final jpName = (item['animeJPName'] as String? ?? '').trim();
      final enName = (item['animeENName'] as String? ?? '').trim();
      final meta = anilistId != null ? metaByAnilistId[anilistId] : null;

      String animeTitle = meta?.preferredTitle ?? '';
      if (animeTitle.isEmpty) {
        if (preferEnglish && enName.isNotEmpty) {
          animeTitle = enName;
        } else if (jpName.isNotEmpty) {
          animeTitle = jpName;
        } else if (enName.isNotEmpty) {
          animeTitle = enName;
        } else {
          animeTitle = 'Unknown Anime';
        }
      }

      final coverUrl =
          meta?.coverUrl ?? (anilistId != null ? coverFallback[anilistId] : null);
      final vintageStr = (item['animeVintage'] as String?)?.trim();
      final (vintageSeason, vintageYear) = parseAnimeVintage(vintageStr);
      final resolvedSeason = meta?.season?.toUpperCase() ?? vintageSeason;
      final resolvedYear = meta?.seasonYear ?? vintageYear;

      results.add(
        AnimeSongItem(
          trackId: 'songs:${anilistId ?? 0}:$shortBadge:$songName:$artist',
          anilistId: anilistId,
          animeTitle: animeTitle,
          animeJpName: jpName,
          animeEnName: enName,
          animeVintage: vintageStr,
          season: resolvedSeason,
          seasonYear: resolvedYear,
          coverUrl: coverUrl,
          listStatus: meta?.listStatus,
          songType: songType,
          shortBadge: shortBadge,
          category: category,
          songName: songName,
          artist: artist,
          songLengthSeconds: (item['songLength'] as num?)?.round(),
          audioUrls: audioUrls,
          videoUrls: videoUrls,
        ),
      );
    }

    return results;
  }

  /// Extracts unique anime entries from user's AniList groups ordered by watch priority.
  List<AnimeListMeta> extractOrderedAnimeMetas(
    List<Map<String, dynamic>> rawMediaLists,
    String titleLanguage,
  ) {
    final Map<String, List<Map<String, dynamic>>> groupedByStatus = {};
    for (final group in rawMediaLists) {
      final status = (group['status'] as String?)?.toUpperCase() ?? 'OTHER';
      final entries = (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      groupedByStatus.putIfAbsent(status, () => []).addAll(entries);
    }

    final List<String> orderedKeys = [
      for (final s in _statusPriority)
        if (groupedByStatus.containsKey(s)) s,
      for (final s in groupedByStatus.keys)
        if (!_statusPriority.contains(s)) s,
    ];

    final List<AnimeListMeta> metas = [];
    final Set<int> seenIds = {};

    for (final statusKey in orderedKeys) {
      final entries = groupedByStatus[statusKey] ?? const [];
      for (final entry in entries) {
        final media = entry['media'] as Map<String, dynamic>?;
        final id = media?['id'] as int?;
        if (id == null || !seenIds.add(id)) continue;

        final titleMap = media?['title'] as Map<String, dynamic>?;
        final title = TextUtil.getPreferredTitle(titleMap, preference: titleLanguage);
        final cover = media?['coverImage'] as Map<String, dynamic>?;
        final coverUrl =
            (cover?['large'] as String?) ?? (cover?['medium'] as String?);
        if (coverUrl != null && coverUrl.isNotEmpty) {
          _coverCache[id] = coverUrl;
        }
        final rawSeason = (media?['season'] as String?)?.trim().toUpperCase();
        final seasonYear = (media?['seasonYear'] as num?)?.toInt() ??
            ((media?['startDate'] as Map?)?['year'] as num?)?.toInt();

        metas.add(
          AnimeListMeta(
            anilistId: id,
            preferredTitle: title,
            coverUrl: coverUrl,
            listStatus: (entry['status'] as String? ?? statusKey).toUpperCase(),
            season: rawSeason?.isNotEmpty == true ? rawSeason : null,
            seasonYear: seasonYear,
          ),
        );
      }
    }

    return metas;
  }

  Future<void> _ensureAniSongDbCachedForIds(List<int> anilistIds) async {
    final missing = [
      for (final id in anilistIds)
        if (!_rawByAnilistId.containsKey(id)) id,
    ];
    if (missing.isEmpty) return;

    const int chunkSize = 30;
    for (int i = 0; i < missing.length; i += chunkSize) {
      final chunk = missing.sublist(i, (i + chunkSize).clamp(0, missing.length));
      final res = await _dio.post(
        'https://anisongdb.com/api/anilist_ids_request',
        data: {
          'anilist_ids': chunk,
          'opening_filter': true,
          'ending_filter': true,
          'insert_filter': true,
          'ignore_duplicate': true,
        },
      );
      if (res.data is List) {
        for (final id in chunk) {
          _rawByAnilistId.putIfAbsent(id, () => []);
        }
        for (final raw in res.data as List) {
          if (raw is! Map) continue;
          final item = Map<String, dynamic>.from(raw);
          final linked = item['linked_ids'];
          final anilistId = linked is Map ? (linked['anilist'] as num?)?.toInt() : null;
          if (anilistId != null) {
            _rawByAnilistId.putIfAbsent(anilistId, () => []).add(item);
          }
        }
      }
    }
  }

  Future<void> _enrichCovers(List<int> anilistIds) async {
    final missing = anilistIds
        .where((id) => id > 0 && !_coverCache.containsKey(id))
        .take(35)
        .toList();
    if (missing.isEmpty) return;

    try {
      final res = await _apiClient.postGraphQL(
        query: _batchAnimeCoversQuery,
        variables: {'ids': missing},
      );
      final mediaList =
          (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final id in missing) {
        _coverCache.putIfAbsent(id, () => null);
      }
      for (final m in mediaList) {
        final id = m['id'] as int?;
        if (id == null) continue;
        final cover = m['coverImage'] as Map<String, dynamic>?;
        final url = (cover?['large'] as String?) ?? (cover?['medium'] as String?);
        if (url != null && url.isNotEmpty) {
          _coverCache[id] = url;
        }
      }
    } catch (_) {
      // Cover enrichment is best-effort
    }
  }

  /// Filters [extractOrderedAnimeMetas] by status, optional [seasonFilter], and optional [yearFilter].
  List<AnimeListMeta> extractAnimeMetasForStatus(
    List<Map<String, dynamic>> rawMediaLists,
    String titleLanguage,
    String statusFilter, {
    String? seasonFilter,
    int? yearFilter,
  }) {
    final ordered = extractOrderedAnimeMetas(rawMediaLists, titleLanguage);
    final upper = statusFilter.toUpperCase();
    final rawSeason = seasonFilter?.trim().toUpperCase();
    final normSeason = (rawSeason == null || rawSeason.isEmpty || rawSeason == 'ALL')
        ? null
        : (rawSeason == 'AUTUMN' ? 'FALL' : rawSeason);

    return [
      for (final m in ordered)
        if ((upper == 'ALL' ||
                upper.isEmpty ||
                (upper == 'CURRENT'
                    ? (m.listStatus == 'CURRENT' || m.listStatus == 'REPEATING')
                    : m.listStatus == upper)) &&
            (normSeason == null || m.season?.toUpperCase() == normSeason) &&
            (yearFilter == null || m.seasonYear == yearFilter))
          m,
    ];
  }

  /// Extracts unique AniList IDs in `rawMediaLists` whose romaji/english/native/preferred titles match [query].
  List<int> _findMatchingAnimeIdsInRawList(
    List<Map<String, dynamic>> rawMediaLists,
    String query,
    Set<int> allowedIds,
  ) {
    final lower = query.trim().toLowerCase();
    if (lower.isEmpty) return const [];
    final List<int> matches = [];
    final Set<int> seen = {};
    for (final group in rawMediaLists) {
      final entries = (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final entry in entries) {
        final media = entry['media'] as Map<String, dynamic>?;
        final id = media?['id'] as int?;
        if (id == null || !allowedIds.contains(id) || seen.contains(id)) continue;
        final title = media?['title'] as Map<String, dynamic>?;
        final values = [
          title?['romaji'],
          title?['english'],
          title?['native'],
          title?['userPreferred'],
        ];
        final matched = values.any(
          (v) => v is String && v.toLowerCase().contains(lower),
        );
        if (matched) {
          seen.add(id);
          matches.add(id);
        }
      }
    }
    return matches;
  }

  /// Sorts tracks cleanly while grouping tracks from the same anime together in appearance order.
  static List<AnimeSongItem> _sortGroupedWithinAnime(List<AnimeSongItem> items) {
    if (items.length <= 1) return items;
    final Map<int, List<AnimeSongItem>> grouped = {};
    final List<int> order = [];
    for (final item in items) {
      final key = item.anilistId ?? item.animeTitle.hashCode;
      if (!grouped.containsKey(key)) {
        order.add(key);
      }
      grouped.putIfAbsent(key, () => []).add(item);
    }
    final List<AnimeSongItem> sorted = [];
    for (final key in order) {
      final group = grouped[key]!..sort(compareSongsWithinAnime);
      sorted.addAll(group);
    }
    return sorted;
  }

  static List<AnimeListMeta> _sortMetasForFetch(
    List<AnimeListMeta> metas,
    AnimeSongSort sort,
  ) {
    if (sort == AnimeSongSort.defaultOrder || sort == AnimeSongSort.songTitleAsc) {
      return metas;
    }
    final copy = List<AnimeListMeta>.from(metas);
    if (sort == AnimeSongSort.animeTitleAsc) {
      copy.sort(
        (a, b) => a.preferredTitle.toLowerCase().compareTo(b.preferredTitle.toLowerCase()),
      );
      return copy;
    }
    final descending = sort == AnimeSongSort.seasonYearDesc;
    copy.sort((a, b) {
      final cmp = compareSeasonYear(
        a.season,
        a.seasonYear,
        b.season,
        b.seasonYear,
        descending: descending,
      );
      if (cmp != 0) return cmp;
      return a.preferredTitle.toLowerCase().compareTo(b.preferredTitle.toLowerCase());
    });
    return copy;
  }

  Future<MyListSongsPage> fetchMyListSongs({
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AnimeSongSort sort = AnimeSongSort.defaultOrder,
    int limit = 30,
    List<int> priorityAnilistIds = const [],
  }) async {
    final allOrderedMetas = extractOrderedAnimeMetas(rawMediaLists, titleLanguage);
    final scopedMetas = _sortMetasForFetch(
      extractAnimeMetasForStatus(
        rawMediaLists,
        titleLanguage,
        statusFilter,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      sort,
    );
    if (allOrderedMetas.isEmpty || scopedMetas.isEmpty) {
      return const MyListSongsPage(
        items: [],
        loadedAnimeCount: 0,
        totalAnimeCount: 0,
      );
    }

    final Map<int, AnimeListMeta> metaById = {
      for (final m in scopedMetas) m.anilistId: m,
    };

    final Set<int> targetIds = {};
    final List<int> orderedTargetIds = [];
    int baseCount = 0;
    for (final m in scopedMetas) {
      if (baseCount >= limit) break;
      if (targetIds.add(m.anilistId)) {
        orderedTargetIds.add(m.anilistId);
        baseCount++;
      }
    }
    for (final id in priorityAnilistIds) {
      if (metaById.containsKey(id) && targetIds.add(id)) {
        orderedTargetIds.add(id);
      }
    }

    if (targetIds.isEmpty) {
      return MyListSongsPage(
        items: const [],
        loadedAnimeCount: 0,
        totalAnimeCount: scopedMetas.length,
      );
    }

    await _ensureAniSongDbCachedForIds(orderedTargetIds);

    final List<AnimeSongItem> combined = [];
    for (final id in orderedTargetIds) {
      final raw = _rawByAnilistId[id];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: metaById,
      );
      parsed.sort(compareSongsWithinAnime);
      combined.addAll(parsed);
    }

    final filtered = filterBySeasonAndYear(
      combined,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
    );
    final sorted = sortSongs(filtered, sort);

    return MyListSongsPage(
      items: sorted,
      loadedAnimeCount: baseCount.clamp(0, scopedMetas.length),
      totalAnimeCount: scopedMetas.length,
    );
  }

  /// Searches across ALL songs in a user's anime list by anime title, song name, or artist.
  Future<AnimeSongsSearchResult> searchMyListSongs({
    required String query,
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    List<int> priorityAnilistIds = const [],
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    final scopedMetas = extractAnimeMetasForStatus(
      rawMediaLists,
      titleLanguage,
      statusFilter,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
    );
    if (scopedMetas.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    final Map<int, AnimeListMeta> scopedMetaById = {
      for (final m in scopedMetas) m.anilistId: m,
    };

    // Path A: Anime titles matching query in user's scoped list
    final titleMatchIds = _findMatchingAnimeIdsInRawList(
      rawMediaLists,
      trimmed,
      scopedMetaById.keys.toSet(),
    );
    if (titleMatchIds.isNotEmpty) {
      await _ensureAniSongDbCachedForIds(titleMatchIds);
    }

    final List<AnimeSongItem> merged = [];
    final Set<String> seenTrackIds = {};
    void addAllUnique(Iterable<AnimeSongItem> items) {
      for (final item in items) {
        if (seenTrackIds.add(item.trackId)) {
          merged.add(item);
        }
      }
    }

    for (final id in titleMatchIds) {
      final raw = _rawByAnilistId[id];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: scopedMetaById,
      );
      parsed.sort(compareSongsWithinAnime);
      addAllUnique(parsed);
    }

    // Path B: AniSongDB song title & artist search intersected with user's list IDs
    bool rankedTimeFallback = false;
    List<dynamic> rawSearchRows = const [];
    try {
      final res = await _dio.post(
        'https://anisongdb.com/api/search_request',
        data: {
          'and_logic': false,
          'ignore_duplicate': true,
          'opening_filter': true,
          'ending_filter': true,
          'insert_filter': true,
          'song_name_search_filter': {'search': trimmed, 'partial_match': true},
          'artist_search_filter': {'search': trimmed, 'partial_match': true},
        },
      );
      if (res.data is List) rawSearchRows = res.data as List;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 400 || code == 422 || code == 500 || code == 502 || code == 503) {
        rankedTimeFallback = true;
      } else if (titleMatchIds.isEmpty) {
        // Fallback to cached songs if offline/transient error when cached items exist
        final hasAnyCached = scopedMetaById.keys.any(_rawByAnilistId.containsKey);
        if (!hasAnyCached) rethrow;
      }
    }

    if (rawSearchRows.isNotEmpty) {
      final intersectedRaw = [
        for (final row in rawSearchRows)
          if (row is Map &&
              row['linked_ids'] is Map &&
              scopedMetaById.containsKey(
                ((row['linked_ids'] as Map)['anilist'] as num?)?.toInt(),
              ))
            row,
      ];
      final parsedSongs = _sortGroupedWithinAnime(
        parseRawSongs(
          intersectedRaw,
          titleLanguage: titleLanguage,
          metaByAnilistId: scopedMetaById,
        ),
      );
      addAllUnique(parsedSongs);
    }

    // Path C: Scan already cached anime in scopedMetaById for song/artist matches (especially during ranked time)
    for (final meta in scopedMetas) {
      final raw = _rawByAnilistId[meta.anilistId];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: scopedMetaById,
      );
      addAllUnique(parsed.where((s) => s.matchesQuery(trimmed)));
    }

    // Also include priorityAnilistIds at the end if they matched locally and aren't in merged yet
    if (priorityAnilistIds.isNotEmpty) {
      final missingPriority = [
        for (final id in priorityAnilistIds)
          if (scopedMetaById.containsKey(id) && !_rawByAnilistId.containsKey(id)) id,
      ];
      if (missingPriority.isNotEmpty) {
        await _ensureAniSongDbCachedForIds(missingPriority);
        for (final id in missingPriority) {
          final raw = _rawByAnilistId[id];
          if (raw == null || raw.isEmpty) continue;
          final parsed = parseRawSongs(
            raw,
            titleLanguage: titleLanguage,
            metaByAnilistId: scopedMetaById,
          );
          addAllUnique(parsed.where((s) => s.matchesQuery(trimmed)));
        }
      }
    }

    final filtered = filterBySeasonAndYear(
      merged,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
    );

    return AnimeSongsSearchResult(
      items: filtered,
      isRankedTimeFallback: rankedTimeFallback,
    );
  }

  Future<({int id, String name, String? avatarUrl})?> lookupUserByName(
    String username,
  ) async {
    final trimmed = username.trim();
    if (trimmed.isEmpty) return null;
    try {
      final res = await _apiClient.postGraphQL(
        query: _userLookupQuery,
        variables: {'name': trimmed},
      );
      final user = res['User'] as Map<String, dynamic>?;
      final id = (user?['id'] as num?)?.toInt();
      final name = user?['name'] as String?;
      if (id == null || name == null || name.isEmpty) return null;
      final avatar = user?['avatar'] as Map<String, dynamic>?;
      final avatarUrl =
          (avatar?['large'] as String?) ?? (avatar?['medium'] as String?);
      return (id: id, name: name, avatarUrl: avatarUrl);
    } on ApiException catch (e) {
      if (e.message.toLowerCase().contains('not found')) {
        return null;
      }
      rethrow;
    }
  }

  Future<(List<int>, Map<int, AnimeListMeta>)> _collectMetasFromMediaList(
    List<Map<String, dynamic>> mediaList,
    String titleLanguage,
    String listStatus,
  ) async {
    final Map<int, AnimeListMeta> metaMap = {};
    final List<int> ids = [];
    for (final m in mediaList) {
      final id = m['id'] as int?;
      if (id == null) continue;
      ids.add(id);
      final title = TextUtil.getPreferredTitle(
        m['title'] as Map<String, dynamic>?,
        preference: titleLanguage,
      );
      final cover = m['coverImage'] as Map<String, dynamic>?;
      final coverUrl =
          (cover?['large'] as String?) ?? (cover?['medium'] as String?);
      if (coverUrl != null && coverUrl.isNotEmpty) {
        _coverCache[id] = coverUrl;
      }
      final rawSeason = (m['season'] as String?)?.trim().toUpperCase();
      final seasonYear = (m['seasonYear'] as num?)?.toInt() ??
          ((m['startDate'] as Map?)?['year'] as num?)?.toInt();
      metaMap[id] = AnimeListMeta(
        anilistId: id,
        preferredTitle: title,
        coverUrl: coverUrl,
        listStatus: listStatus,
        season: rawSeason?.isNotEmpty == true ? rawSeason : null,
        seasonYear: seasonYear,
      );
    }
    return (ids, metaMap);
  }

  Future<List<AnimeSongItem>> _fetchSongsFromMediaList(
    List<Map<String, dynamic>> mediaList,
    String titleLanguage,
    String listStatus, {
    int? maxPerAnime,
  }) async {
    if (mediaList.isEmpty) return const [];
    final (ids, metaMap) =
        await _collectMetasFromMediaList(mediaList, titleLanguage, listStatus);
    if (ids.isEmpty) return const [];

    await _ensureAniSongDbCachedForIds(ids);

    final List<AnimeSongItem> songs = [];
    for (final id in ids) {
      final raw = _rawByAnilistId[id];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: metaMap,
        coverFallback: _coverCache,
      );
      parsed.sort(compareSongsWithinAnime);
      songs.addAll(maxPerAnime != null ? parsed.take(maxPerAnime) : parsed);
    }
    return songs;
  }

  Future<List<AnimeSongItem>> fetchTrendingExploreSongs({
    required String titleLanguage,
  }) async {
    final res = await _apiClient.postGraphQL(query: _trendingAnimeQuery);
    final mediaList =
        (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return _fetchSongsFromMediaList(
      mediaList,
      titleLanguage,
      'TRENDING',
      maxPerAnime: 4,
    );
  }

  /// Fetches popular anime songs on Explore scoped by optional [season] and [year].
  Future<List<AnimeSongItem>> fetchExploreSongsByFilter({
    required String titleLanguage,
    String? season,
    int? year,
  }) async {
    final rawSeason = season?.trim().toUpperCase();
    final normSeason = (rawSeason == null || rawSeason.isEmpty || rawSeason == 'ALL')
        ? null
        : (rawSeason == 'AUTUMN' ? 'FALL' : rawSeason);
    if (normSeason == null && year == null) {
      return fetchTrendingExploreSongs(titleLanguage: titleLanguage);
    }

    final cacheKey =
        '${titleLanguage.toUpperCase()}|${normSeason ?? "ALL"}|${year ?? "ALL"}';
    final cached = _exploreFilterCache[cacheKey];
    if (cached != null) return cached;

    final variables = <String, dynamic>{
      'season': ?normSeason,
      'seasonYear': ?year,
    };
    final res = await _apiClient.postGraphQL(
      query: _exploreBySeasonQuery,
      variables: variables,
    );
    final mediaList =
        (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final songs = await _fetchSongsFromMediaList(
      mediaList,
      titleLanguage,
      'SEASONAL',
      maxPerAnime: 4,
    );
    _exploreFilterCache[cacheKey] = songs;
    return songs;
  }

  Future<List<AnimeSongItem>> _fallbackSearchViaAniList(
    String trimmed,
    String titleLanguage,
  ) async {
    final res = await _apiClient.postGraphQL(
      query: _searchAnimeIdsQuery,
      variables: {'search': trimmed},
    );
    final mediaList =
        (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return _fetchSongsFromMediaList(mediaList, titleLanguage, 'SEARCH');
  }

  Future<AnimeSongsSearchResult> searchExploreSongs({
    required String query,
    required String titleLanguage,
    AnimeSongCategory category = AnimeSongCategory.all,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    final cacheKey = '${titleLanguage.toUpperCase()}::${trimmed.toLowerCase()}';
    final cached = _exploreSearchCache[cacheKey];
    if (cached != null) {
      final filtered = category == AnimeSongCategory.all
          ? cached.items
          : cached.items.where((e) => e.category == category).toList();
      return AnimeSongsSearchResult(
        items: filtered,
        isRankedTimeFallback: cached.isRankedTimeFallback,
      );
    }

    List<dynamic> rawList = const [];
    bool rankedTimeFallback = false;
    DioException? primaryError;

    try {
      final res = await _dio.post(
        'https://anisongdb.com/api/search_request',
        data: {
          'and_logic': false,
          'ignore_duplicate': true,
          'opening_filter': true,
          'ending_filter': true,
          'insert_filter': true,
          'anime_search_filter': {'search': trimmed, 'partial_match': true},
          'song_name_search_filter': {'search': trimmed, 'partial_match': true},
          'artist_search_filter': {'search': trimmed, 'partial_match': true},
        },
      );
      if (res.data is List) rawList = res.data as List;
    } on DioException catch (e) {
      primaryError = e;
      final statusCode = e.response?.statusCode;
      if (statusCode == 400 ||
          statusCode == 422 ||
          statusCode == 500 ||
          statusCode == 502 ||
          statusCode == 503) {
        // AMQ disables song/artist search during ranked time (returns 400/422/503); fall back to anime title search
        rankedTimeFallback = true;
        try {
          final res = await _dio.post(
            'https://anisongdb.com/api/search_request',
            data: {
              'and_logic': false,
              'ignore_duplicate': true,
              'opening_filter': true,
              'ending_filter': true,
              'insert_filter': true,
              'anime_search_filter': {'search': trimmed, 'partial_match': true},
            },
          );
          if (res.data is List) {
            rawList = res.data as List;
            primaryError = null;
          }
        } on DioException catch (fallbackErr) {
          primaryError = fallbackErr;
        }
      }
    }

    var parsed = _sortGroupedWithinAnime(
      parseRawSongs(
        rawList,
        titleLanguage: titleLanguage,
        coverFallback: _coverCache,
      ),
    );

    if (parsed.isEmpty) {
      try {
        final fallback = await _fallbackSearchViaAniList(trimmed, titleLanguage);
        if (fallback.isNotEmpty) {
          parsed = fallback;
          primaryError = null;
        } else if (primaryError != null) {
          throw primaryError;
        }
      } catch (fallbackErr) {
        if (primaryError != null) throw primaryError;
        rethrow;
      }
    } else {
      final idsForCovers = parsed
          .map((e) => e.anilistId)
          .whereType<int>()
          .toSet()
          .toList();
      if (idsForCovers.isNotEmpty) {
        await _enrichCovers(idsForCovers);
        parsed = [
          for (final item in parsed)
            if (item.coverUrl == null &&
                item.anilistId != null &&
                _coverCache[item.anilistId!] != null)
              item.copyWith(coverUrl: _coverCache[item.anilistId!])
            else
              item,
        ];
      }
    }

    final fullResult = AnimeSongsSearchResult(
      items: parsed,
      isRankedTimeFallback: rankedTimeFallback,
    );
    _exploreSearchCache[cacheKey] = fullResult;

    final filtered = category == AnimeSongCategory.all
        ? parsed
        : parsed.where((e) => e.category == category).toList();
    return AnimeSongsSearchResult(
      items: filtered,
      isRankedTimeFallback: rankedTimeFallback,
    );
  }
}
