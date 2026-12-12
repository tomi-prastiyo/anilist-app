import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/text_util.dart';
import '../../mal_addon/data/mal_api_client.dart';
import '../../mal_addon/data/mal_models.dart';
import '../../mal_addon/data/mal_sync_mapper.dart';

final animeSongsRepositoryProvider = Provider<AnimeSongsRepository>((ref) {
  return AnimeSongsRepository(
    ref.watch(apiClientProvider),
    malApiClient: ref.watch(malApiClientProvider),
  );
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
  difficultyDesc,
  difficultyAsc,
}

/// Complete client & server filter configuration aligned with AniSongDB `/api/search_request`.
class AniSongDbFilter {
  final bool searchAnime;
  final bool searchSong;
  final bool searchArtist;
  final bool searchComposer;
  final bool partialMatch;
  final bool matchCase;
  final bool ignoreDuplicate;
  final bool includeNormal;
  final bool includeRebroadcast;
  final bool includeDub;
  final Set<String> songCategories;
  final Set<String> animeTypes;
  final int? minDifficulty;
  final int? maxDifficulty;
  final int? minLengthSec;
  final int? maxLengthSec;
  final String mediaFilter; // 'any', 'audio', 'video'

  const AniSongDbFilter({
    this.searchAnime = true,
    this.searchSong = true,
    this.searchArtist = true,
    this.searchComposer = true,
    this.partialMatch = true,
    this.matchCase = false,
    this.ignoreDuplicate = false,
    this.includeNormal = true,
    this.includeRebroadcast = true,
    this.includeDub = true,
    this.songCategories = const {},
    this.animeTypes = const {},
    this.minDifficulty,
    this.maxDifficulty,
    this.minLengthSec,
    this.maxLengthSec,
    this.mediaFilter = 'any',
  });

  bool get hasAllSearchFields =>
      searchAnime && searchSong && searchArtist && searchComposer;

  bool get hasAnySearchField =>
      searchAnime || searchSong || searchArtist || searchComposer;

  List<String> get activeBroadcasts {
    final list = <String>[
      if (includeNormal) 'normal',
      if (includeRebroadcast) 'rebroadcast',
      if (includeDub) 'dub',
    ];
    return list.isEmpty ? const ['normal'] : list;
  }

  bool get hasDifficultyFilter =>
      minDifficulty != null || maxDifficulty != null;

  bool get hasLengthFilter =>
      minLengthSec != null || maxLengthSec != null;

  bool get hasNonDefaultFilters =>
      !hasAllSearchFields ||
      !partialMatch ||
      matchCase ||
      ignoreDuplicate ||
      !includeNormal ||
      !includeRebroadcast ||
      !includeDub ||
      songCategories.isNotEmpty ||
      animeTypes.isNotEmpty ||
      hasDifficultyFilter ||
      hasLengthFilter ||
      mediaFilter != 'any';

  String get cacheSignature {
    final cats = (songCategories.toList()..sort()).join(',');
    final types = (animeTypes.toList()..sort()).join(',');
    return [
      searchAnime ? '1' : '0',
      searchSong ? '1' : '0',
      searchArtist ? '1' : '0',
      searchComposer ? '1' : '0',
      partialMatch ? '1' : '0',
      matchCase ? '1' : '0',
      ignoreDuplicate ? '1' : '0',
      includeNormal ? '1' : '0',
      includeRebroadcast ? '1' : '0',
      includeDub ? '1' : '0',
      cats,
      types,
      minDifficulty?.toString() ?? '',
      maxDifficulty?.toString() ?? '',
      minLengthSec?.toString() ?? '',
      maxLengthSec?.toString() ?? '',
      mediaFilter,
    ].join('|');
  }

  AniSongDbFilter copyWith({
    bool? searchAnime,
    bool? searchSong,
    bool? searchArtist,
    bool? searchComposer,
    bool? partialMatch,
    bool? matchCase,
    bool? ignoreDuplicate,
    bool? includeNormal,
    bool? includeRebroadcast,
    bool? includeDub,
    Set<String>? songCategories,
    Set<String>? animeTypes,
    int? minDifficulty,
    int? maxDifficulty,
    bool clearDifficulty = false,
    int? minLengthSec,
    int? maxLengthSec,
    bool clearLength = false,
    String? mediaFilter,
  }) {
    return AniSongDbFilter(
      searchAnime: searchAnime ?? this.searchAnime,
      searchSong: searchSong ?? this.searchSong,
      searchArtist: searchArtist ?? this.searchArtist,
      searchComposer: searchComposer ?? this.searchComposer,
      partialMatch: partialMatch ?? this.partialMatch,
      matchCase: matchCase ?? this.matchCase,
      ignoreDuplicate: ignoreDuplicate ?? this.ignoreDuplicate,
      includeNormal: includeNormal ?? this.includeNormal,
      includeRebroadcast: includeRebroadcast ?? this.includeRebroadcast,
      includeDub: includeDub ?? this.includeDub,
      songCategories: songCategories ?? this.songCategories,
      animeTypes: animeTypes ?? this.animeTypes,
      minDifficulty: clearDifficulty ? null : (minDifficulty ?? this.minDifficulty),
      maxDifficulty: clearDifficulty ? null : (maxDifficulty ?? this.maxDifficulty),
      minLengthSec: clearLength ? null : (minLengthSec ?? this.minLengthSec),
      maxLengthSec: clearLength ? null : (maxLengthSec ?? this.maxLengthSec),
      mediaFilter: mediaFilter ?? this.mediaFilter,
    );
  }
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
  final int? malId;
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
  final String? composer;
  final String? arranger;
  final String? songCategory;
  final String? animeType;
  final double? difficulty;
  final bool isDub;
  final bool isRebroadcast;
  final int? songLengthSeconds;
  final List<String> audioUrls;
  final List<String> videoUrls;

  const AnimeSongItem({
    required this.trackId,
    this.anilistId,
    this.malId,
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
    this.composer,
    this.arranger,
    this.songCategory,
    this.animeType,
    this.difficulty,
    this.isDub = false,
    this.isRebroadcast = false,
    this.songLengthSeconds,
    required this.audioUrls,
    required this.videoUrls,
  });

  bool get hasAudio => audioUrls.isNotEmpty;
  bool get hasVideo => videoUrls.isNotEmpty;

  bool matchesQuery(String rawQuery, {AniSongDbFilter? filter}) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return true;
    final matchCase = filter?.matchCase ?? false;
    final partial = filter?.partialMatch ?? true;
    final q = matchCase ? trimmed : trimmed.toLowerCase();

    bool matchField(String? value) {
      final raw = value?.trim() ?? '';
      if (raw.isEmpty) return false;
      final candidate = matchCase ? raw : raw.toLowerCase();
      return partial ? candidate.contains(q) : candidate == q;
    }

    final checkAnime = filter?.searchAnime ?? true;
    final checkSong = filter?.searchSong ?? true;
    final checkArtist = filter?.searchArtist ?? true;
    final checkComposer = filter?.searchComposer ?? true;

    if (checkAnime &&
        (matchField(animeTitle) ||
            matchField(animeJpName) ||
            matchField(animeEnName))) {
      return true;
    }
    if (checkSong &&
        (matchField(songName) || (filter == null && matchField(shortBadge)))) {
      return true;
    }
    if (checkArtist && matchField(artist)) {
      return true;
    }
    if (checkComposer && (matchField(composer) || matchField(arranger))) {
      return true;
    }
    return false;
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
      malId: malId,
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
      composer: composer,
      arranger: arranger,
      songCategory: songCategory,
      animeType: animeType,
      difficulty: difficulty,
      isDub: isDub,
      isRebroadcast: isRebroadcast,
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

class ExploreSongsPage {
  final List<AnimeSongItem> items;
  final int currentPage;
  final bool hasNextPage;

  const ExploreSongsPage({
    required this.items,
    this.currentPage = 1,
    this.hasNextPage = false,
  });
}

class AnimeSongsRepository {
  final ApiClient _apiClient;
  final MalApiClient? _malApiClient;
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
  final Map<int, List<Map<String, dynamic>>> _rawByMalId = {};
  final Map<int, String?> _coverCache = {};
  final Map<int, String?> _malCoverCache = {};
  final Map<String, AnimeSongsSearchResult> _exploreSearchCache = {};
  final Map<String, ExploreSongsPage> _exploreTrendingPageCache = {};
  final Map<String, ExploreSongsPage> _exploreFilterCache = {};

  AnimeSongsRepository(this._apiClient, {MalApiClient? malApiClient})
      : _malApiClient = malApiClient;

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
    query TrendingAnimeForSongs($page: Int = 1) {
      Page(page: $page, perPage: 15) {
        pageInfo {
          currentPage
          hasNextPage
        }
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
    query ExploreAnimeBySeasonForSongs($season: MediaSeason, $seasonYear: Int, $page: Int = 1) {
      Page(page: $page, perPage: 20) {
        pageInfo {
          currentPage
          hasNextPage
        }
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
      case AnimeSongSort.difficultyDesc:
      case AnimeSongSort.difficultyAsc:
        final descending = sort == AnimeSongSort.difficultyDesc;
        copy.sort((a, b) {
          final da = a.difficulty;
          final db = b.difficulty;
          if (da == null && db == null) return compareSongsWithinAnime(a, b);
          if (da == null) return 1;
          if (db == null) return -1;
          final diffCmp = descending ? db.compareTo(da) : da.compareTo(db);
          if (diffCmp != 0) return diffCmp;
          return compareSongsWithinAnime(a, b);
        });
        return copy;
    }
  }

  static String? _formatAniSongSeasonBound(String? seasonFilter, int year) {
    final norm = seasonFilter?.trim().toUpperCase();
    final label = switch (norm) {
      'WINTER' => 'Winter',
      'SPRING' => 'Spring',
      'SUMMER' => 'Summer',
      'FALL' || 'AUTUMN' => 'Fall',
      _ => null,
    };
    return label == null ? null : '$label $year';
  }

  /// Builds AniSongDB `SongFilterOptions` matching `https://anisongdb.com/openapi.json`.
  static Map<String, dynamic> buildAniSongDbFiltersPayload(
    AniSongDbFilter filter, {
    AnimeSongCategory category = AnimeSongCategory.all,
    String? seasonFilter,
    int? yearFilter,
  }) {
    final songTypes = switch (category) {
      AnimeSongCategory.opening => const ['opening'],
      AnimeSongCategory.ending => const ['ending'],
      AnimeSongCategory.insert => const ['insert'],
      AnimeSongCategory.all => const ['opening', 'ending', 'insert'],
    };

    final Map<String, dynamic> out = {
      'song_types': songTypes,
      'broadcasts': filter.activeBroadcasts,
    };

    if (filter.songCategories.isNotEmpty) {
      out['song_categories'] = filter.songCategories.toList()..sort();
    }
    if (filter.animeTypes.isNotEmpty) {
      out['anime_types'] = filter.animeTypes.toList()..sort();
    }
    if (yearFilter != null) {
      final specific = _formatAniSongSeasonBound(seasonFilter, yearFilter);
      out['season'] = specific != null
          ? {'start': specific, 'end': specific}
          : {'start': 'Winter $yearFilter', 'end': 'Fall $yearFilter'};
    }
    if (filter.hasDifficultyFilter) {
      out['difficulty'] = {
        'start': (filter.minDifficulty ?? 0).clamp(0, 100),
        'end': (filter.maxDifficulty ?? 100).clamp(0, 100),
        'include_no_difficulty': false,
      };
    }
    if (filter.hasLengthFilter) {
      out['song_length'] = {
        'start': (filter.minLengthSec ?? 0).clamp(0, 600),
        'end': (filter.maxLengthSec ?? 300).clamp(0, 600),
        'include_no_length': false,
      };
    }
    if (filter.mediaFilter == 'audio') {
      out['media_links'] = {
        'require_any': ['audio'],
      };
    } else if (filter.mediaFilter == 'video') {
      out['media_links'] = {
        'require_any': ['hq', 'mq'],
      };
    }
    return out;
  }

  /// Applies AniSongDB broadcast, category, anime type, difficulty, length & media filters locally.
  static List<AnimeSongItem> applyAniSongFilter(
    List<AnimeSongItem> items,
    AniSongDbFilter filter,
  ) {
    final restrictBroadcast =
        !filter.includeNormal || !filter.includeRebroadcast || !filter.includeDub;
    return [
      for (final item in items)
        if ((!restrictBroadcast ||
                (item.isDub
                    ? filter.includeDub
                    : (item.isRebroadcast
                        ? filter.includeRebroadcast
                        : filter.includeNormal))) &&
            (filter.songCategories.isEmpty ||
                (item.songCategory != null &&
                    filter.songCategories
                        .contains(item.songCategory!.trim().toLowerCase()))) &&
            (filter.animeTypes.isEmpty ||
                (item.animeType != null &&
                    filter.animeTypes
                        .contains(item.animeType!.trim().toLowerCase()))) &&
            (!filter.hasDifficultyFilter ||
                (item.difficulty != null &&
                    item.difficulty! >= (filter.minDifficulty ?? 0) &&
                    item.difficulty! <= (filter.maxDifficulty ?? 100))) &&
            (!filter.hasLengthFilter ||
                (item.songLengthSeconds != null &&
                    item.songLengthSeconds! >= (filter.minLengthSec ?? 0) &&
                    item.songLengthSeconds! <= (filter.maxLengthSec ?? 300))) &&
            (filter.mediaFilter == 'any' ||
                (filter.mediaFilter == 'audio' && item.hasAudio) ||
                (filter.mediaFilter == 'video' && item.hasVideo)))
          item,
    ];
  }

  /// Parses raw AniSongDB rows into [AnimeSongItem]s, filtering dubs (unless [includeDub]),
  /// empty assets, duplicates, and applying category filtering.
  static List<AnimeSongItem> parseRawSongs(
    List<dynamic> rawItems, {
    String titleLanguage = 'ROMAJI',
    Map<int, AnimeListMeta> metaByAnilistId = const {},
    Map<int, AnimeListMeta> metaByMalId = const {},
    Map<int, String?> coverFallback = const {},
    Map<int, String?> malCoverFallback = const {},
    AnimeSongCategory filterCategory = AnimeSongCategory.all,
    bool includeDub = false,
  }) {
    final List<AnimeSongItem> results = [];
    final Set<String> seenKeys = {};
    final bool preferEnglish = titleLanguage.toUpperCase() == 'ENGLISH';

    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final isDub = item['isDub'] == true;
      if (isDub && !includeDub) continue;
      final isRebroadcast = item['isRebroadcast'] == true;

      final linked = item['linked_ids'];
      final anilistId = linked is Map ? (linked['anilist'] as num?)?.toInt() : null;
      final malId = linked is Map ? (linked['myanimelist'] as num?)?.toInt() : null;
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
      final dedupSuffix = includeDub ? '|dub=$isDub|reb=$isRebroadcast' : '';
      final idTag = anilistId?.toString() ?? (malId != null ? 'mal$malId' : '0');
      final dedupKey =
          '$idTag|$lowerType|${songName.toLowerCase()}|${artist.toLowerCase()}$dedupSuffix';
      if (!seenKeys.add(dedupKey)) continue;

      final numMatch = RegExp(r'\d+').firstMatch(songType);
      final numSuffix = numMatch != null ? ' ${numMatch.group(0)}' : '';
      final shortBadge = isOpening
          ? 'OP$numSuffix'
          : (isEnding ? 'ED$numSuffix' : 'IN$numSuffix');

      final jpName = (item['animeJPName'] as String? ?? '').trim();
      final enName = (item['animeENName'] as String? ?? '').trim();
      final meta = (anilistId != null ? metaByAnilistId[anilistId] : null) ??
          (malId != null ? metaByMalId[malId] : null);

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

      final coverUrl = meta?.coverUrl ??
          (anilistId != null ? coverFallback[anilistId] : null) ??
          (malId != null ? malCoverFallback[malId] : null);
      final vintageStr = (item['animeVintage'] as String?)?.trim();
      final (vintageSeason, vintageYear) = parseAnimeVintage(vintageStr);
      final resolvedSeason = meta?.season?.toUpperCase() ?? vintageSeason;
      final resolvedYear = meta?.seasonYear ?? vintageYear;
      final rawComposer = (item['songComposer'] as String?)?.trim();
      final rawArranger = (item['songArranger'] as String?)?.trim();
      final rawSongCategory = (item['songCategory'] as String?)?.trim();
      final rawAnimeType = (item['animeType'] as String?)?.trim();
      final difficulty = (item['songDifficulty'] as num?)?.toDouble();

      results.add(
        AnimeSongItem(
          trackId:
              'songs:$idTag:$shortBadge:$songName:$artist${isDub ? ':dub' : ''}',
          anilistId: anilistId,
          malId: malId,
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
          composer: rawComposer?.isNotEmpty == true ? rawComposer : null,
          arranger: rawArranger?.isNotEmpty == true ? rawArranger : null,
          songCategory:
              rawSongCategory?.isNotEmpty == true ? rawSongCategory : null,
          animeType: rawAnimeType?.isNotEmpty == true ? rawAnimeType : null,
          difficulty: difficulty,
          isDub: isDub,
          isRebroadcast: isRebroadcast,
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
          'ignore_duplicate': true,
          'filters': {
            'song_types': ['opening', 'ending', 'insert'],
            'broadcasts': ['normal', 'dub', 'rebroadcast'],
          },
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

  Future<void> _enrichMalCovers(List<int> malIds) async {
    final missing = malIds
        .where((id) => id > 0 && !_malCoverCache.containsKey(id))
        .toSet()
        .take(25)
        .toList();
    if (missing.isEmpty) return;

    try {
      if (_malApiClient != null) {
        final fetched = await _malApiClient.fetchAnimeCovers(missing);
        fetched.forEach((id, url) {
          if (url != null && url.isNotEmpty) {
            _malCoverCache[id] = url;
          }
        });
        return;
      }

      for (final id in missing) {
        try {
          final res = await _dio.get(
            '${ApiConstants.malApiBaseUrl}/anime/$id',
            queryParameters: const {'fields': 'id,main_picture'},
            options: Options(
              headers: {'X-MAL-CLIENT-ID': ApiConstants.malClientId},
            ),
          );
          final data = res.data is Map
              ? Map<String, dynamic>.from(res.data as Map)
              : const <String, dynamic>{};
          final pic = data['main_picture'] is Map
              ? Map<String, dynamic>.from(data['main_picture'] as Map)
              : null;
          final url = (pic?['large'] as String?)?.trim() ??
              (pic?['medium'] as String?)?.trim();
          _malCoverCache[id] = (url != null && url.isNotEmpty) ? url : null;
        } catch (_) {
          _malCoverCache.putIfAbsent(id, () => null);
        }
      }
    } catch (_) {
      // MAL cover enrichment is best-effort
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
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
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
        includeDub: anisongFilter.includeDub,
      );
      parsed.sort(compareSongsWithinAnime);
      combined.addAll(parsed);
    }

    final filtered = applyAniSongFilter(
      filterBySeasonAndYear(
        combined,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
    );
    final sorted = sortSongs(filtered, sort);

    return MyListSongsPage(
      items: sorted,
      loadedAnimeCount: baseCount.clamp(0, scopedMetas.length),
      totalAnimeCount: scopedMetas.length,
    );
  }

  Future<void> _ensureAniSongDbCachedForMalIds(List<int> malIds) async {
    final missing = <int>[
      for (final id in malIds)
        if (id > 0 && !_rawByMalId.containsKey(id)) id,
    ];
    if (missing.isEmpty) return;

    for (var i = 0; i < missing.length; i += 40) {
      final chunk = missing.sublist(
        i,
        (i + 40).clamp(0, missing.length),
      );
      try {
        final res = await _dio.post(
          'https://anisongdb.com/api/mal_ids_request',
          data: {
            'mal_ids': chunk,
            'opening_filter': true,
            'ending_filter': true,
            'insert_filter': true,
            'ignore_duplicate': true,
          },
        );
        for (final id in chunk) {
          _rawByMalId.putIfAbsent(id, () => []);
        }
        if (res.data is List) {
          for (final raw in res.data as List) {
            if (raw is! Map) continue;
            final item = Map<String, dynamic>.from(raw);
            final linked = item['linked_ids'];
            final mid = linked is Map
                ? (linked['myanimelist'] as num?)?.toInt()
                : null;
            if (mid != null) {
              _rawByMalId.putIfAbsent(mid, () => []).add(item);
            }
          }
        }
      } catch (_) {}
    }
  }

  /// Fetches OP/ED/Insert songs from AniSongDB for MAL-only anime entries
  /// (titles absent from the user's AniList list, such as Gensou Mangekyou).
  Future<List<AnimeSongItem>> fetchSongsForMalEntries({
    required List<MalListEntry> malOnlyEntries,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    if (malOnlyEntries.isEmpty) return const [];
    final upperFilter = statusFilter.toUpperCase();
    final scopedEntries = <MalListEntry>[];

    for (final entry in malOnlyEntries) {
      if (entry.malId <= 0 || entry.isManga) continue;
      final mappedStatus = MalSyncMapper.mapMalStatusToAniList(
        entry.listStatus,
        isRepeating: entry.isRepeating,
      );
      if (upperFilter != 'ALL') {
        if (upperFilter == 'CURRENT') {
          if (mappedStatus != 'CURRENT' && mappedStatus != 'REPEATING') continue;
        } else if (mappedStatus != upperFilter) {
          continue;
        }
      }
      if (yearFilter != null &&
          entry.startYear != null &&
          entry.startYear != yearFilter) {
        continue;
      }
      scopedEntries.add(entry);
    }

    if (scopedEntries.isEmpty) return const [];

    for (final e in scopedEntries) {
      final pic = e.pictureUrl?.trim();
      if (e.malId > 0 && pic != null && pic.isNotEmpty) {
        _malCoverCache[e.malId] = pic;
      }
    }

    final missingPicMalIds = scopedEntries
        .where((e) => e.pictureUrl == null || e.pictureUrl!.trim().isEmpty)
        .map((e) => e.malId)
        .toList();
    if (missingPicMalIds.isNotEmpty) {
      await _enrichMalCovers(missingPicMalIds);
    }

    final metaByMalId = <int, AnimeListMeta>{
      for (final e in scopedEntries)
        e.malId: AnimeListMeta(
          anilistId: 0,
          preferredTitle: e.title,
          coverUrl: (e.pictureUrl != null && e.pictureUrl!.trim().isNotEmpty)
              ? e.pictureUrl
              : _malCoverCache[e.malId],
          listStatus: MalSyncMapper.mapMalStatusToAniList(
            e.listStatus,
            isRepeating: entryIsRepeating(e),
          ),
          seasonYear: e.startYear,
        ),
    };

    final targetIds = scopedEntries.map((e) => e.malId).toList();
    await _ensureAniSongDbCachedForMalIds(targetIds);

    final combined = <AnimeSongItem>[];
    for (final id in targetIds) {
      final raw = _rawByMalId[id];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByMalId: metaByMalId,
        malCoverFallback: _malCoverCache,
        includeDub: anisongFilter.includeDub,
      );
      parsed.sort(compareSongsWithinAnime);
      combined.addAll(parsed);
    }

    return applyAniSongFilter(
      filterBySeasonAndYear(
        combined,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
    );
  }

  static bool entryIsRepeating(MalListEntry e) => e.isRepeating;

  List<MalListEntry> _scopeAndSortMalEntries(
    List<MalListEntry> malEntries, {
    String statusFilter = 'ALL',
    int? yearFilter,
    AnimeSongSort sort = AnimeSongSort.defaultOrder,
  }) {
    final upperFilter = statusFilter.toUpperCase();
    final filtered = <MalListEntry>[];
    for (final entry in malEntries) {
      if (entry.malId <= 0 || entry.isManga) continue;
      final mappedStatus = MalSyncMapper.mapMalStatusToAniList(
        entry.listStatus,
        isRepeating: entry.isRepeating,
      );
      if (upperFilter != 'ALL') {
        if (upperFilter == 'CURRENT') {
          if (mappedStatus != 'CURRENT' && mappedStatus != 'REPEATING') continue;
        } else if (mappedStatus != upperFilter) {
          continue;
        }
      }
      if (yearFilter != null &&
          entry.startYear != null &&
          entry.startYear != yearFilter) {
        continue;
      }
      filtered.add(entry);
    }

    // Order by watch priority (CURRENT -> COMPLETED -> PLANNING -> PAUSED -> DROPPED)
    int statusOrder(MalListEntry e) {
      final mapped = MalSyncMapper.mapMalStatusToAniList(
        e.listStatus,
        isRepeating: e.isRepeating,
      );
      final idx = _statusPriority.indexOf(mapped);
      return idx >= 0 ? idx : _statusPriority.length;
    }

    filtered.sort((a, b) {
      if (sort == AnimeSongSort.animeTitleAsc) {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      if (sort == AnimeSongSort.seasonYearDesc ||
          sort == AnimeSongSort.seasonYearAsc) {
        final ya = a.startYear;
        final yb = b.startYear;
        if (ya != null && yb != null && ya != yb) {
          return sort == AnimeSongSort.seasonYearDesc
              ? yb.compareTo(ya)
              : ya.compareTo(yb);
        }
        if (ya != null && yb == null) return -1;
        if (ya == null && yb != null) return 1;
      }
      return statusOrder(a).compareTo(statusOrder(b));
    });
    return filtered;
  }

  /// Fetches paginated theme songs for any MAL user's public Anime List.
  Future<MyListSongsPage> fetchMalUserSongsPage({
    required List<MalListEntry> malEntries,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AnimeSongSort sort = AnimeSongSort.defaultOrder,
    int limit = 30,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    final scoped = _scopeAndSortMalEntries(
      malEntries,
      statusFilter: statusFilter,
      yearFilter: yearFilter,
      sort: sort,
    );
    if (scoped.isEmpty) {
      return const MyListSongsPage(
        items: [],
        loadedAnimeCount: 0,
        totalAnimeCount: 0,
      );
    }

    final pageSlice = scoped.take(limit).toList();
    final items = await fetchSongsForMalEntries(
      malOnlyEntries: pageSlice,
      titleLanguage: titleLanguage,
      statusFilter: statusFilter,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
      anisongFilter: anisongFilter,
    );
    return MyListSongsPage(
      items: sortSongs(items, sort),
      loadedAnimeCount: pageSlice.length,
      totalAnimeCount: scoped.length,
    );
  }

  /// Searches across a MAL user's Anime List by anime title, song name, artist, or composer.
  Future<AnimeSongsSearchResult> searchMalUserSongs({
    required String query,
    required List<MalListEntry> malEntries,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    final scoped = _scopeAndSortMalEntries(
      malEntries,
      statusFilter: statusFilter,
      yearFilter: yearFilter,
    );
    if (scoped.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    for (final e in scoped) {
      final pic = e.pictureUrl?.trim();
      if (e.malId > 0 && pic != null && pic.isNotEmpty) {
        _malCoverCache[e.malId] = pic;
      }
    }

    final metaByMalId = <int, AnimeListMeta>{
      for (final e in scoped)
        e.malId: AnimeListMeta(
          anilistId: 0,
          preferredTitle: e.title,
          coverUrl: (e.pictureUrl != null && e.pictureUrl!.trim().isNotEmpty)
              ? e.pictureUrl
              : _malCoverCache[e.malId],
          listStatus: MalSyncMapper.mapMalStatusToAniList(
            e.listStatus,
            isRepeating: e.isRepeating,
          ),
          seasonYear: e.startYear,
        ),
    };

    final lower = trimmed.toLowerCase();
    final titleMatches = anisongFilter.searchAnime
        ? scoped
            .where((e) => e.title.toLowerCase().contains(lower))
            .take(25)
            .toList()
        : const <MalListEntry>[];

    if (titleMatches.isNotEmpty) {
      await _ensureAniSongDbCachedForMalIds(
        titleMatches.map((e) => e.malId).toList(),
      );
    }

    final merged = <AnimeSongItem>[];
    final seenTrackIds = <String>{};
    void addAllUnique(Iterable<AnimeSongItem> items) {
      for (final item in items) {
        if (seenTrackIds.add(item.trackId)) {
          merged.add(item);
        }
      }
    }

    for (final e in titleMatches) {
      final raw = _rawByMalId[e.malId];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByMalId: metaByMalId,
        malCoverFallback: _malCoverCache,
        includeDub: anisongFilter.includeDub,
      );
      parsed.sort(compareSongsWithinAnime);
      addAllUnique(parsed);
    }

    bool rankedTimeFallback = false;
    List<dynamic> rawSearchRows = const [];
    final hasRemoteTextFilters = anisongFilter.searchSong ||
        anisongFilter.searchArtist ||
        anisongFilter.searchComposer;
    if (hasRemoteTextFilters) {
      try {
        final payload = <String, dynamic>{
          'and_logic': false,
          'ignore_duplicate': anisongFilter.ignoreDuplicate,
          'filters': buildAniSongDbFiltersPayload(
            anisongFilter,
            seasonFilter: seasonFilter,
            yearFilter: yearFilter,
          ),
          if (anisongFilter.searchSong)
            'song_name_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
            },
          if (anisongFilter.searchArtist)
            'artist_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
            },
          if (anisongFilter.searchComposer)
            'composer_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
              'arrangement': true,
            },
        };
        final res = await _dio.post(
          'https://anisongdb.com/api/search_request',
          data: payload,
        );
        if (res.data is List) rawSearchRows = res.data as List;
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        if (code == 400 ||
            code == 422 ||
            code == 500 ||
            code == 502 ||
            code == 503) {
          rankedTimeFallback = true;
        }
      }
    }

    if (rawSearchRows.isNotEmpty) {
      final intersectedRaw = [
        for (final row in rawSearchRows)
          if (row is Map &&
              row['linked_ids'] is Map &&
              metaByMalId.containsKey(
                ((row['linked_ids'] as Map)['myanimelist'] as num?)?.toInt(),
              ))
            row,
      ];
      final parsedSongs = _sortGroupedWithinAnime(
        parseRawSongs(
          intersectedRaw,
          titleLanguage: titleLanguage,
          metaByMalId: metaByMalId,
          malCoverFallback: _malCoverCache,
          includeDub: anisongFilter.includeDub,
        ),
      );
      addAllUnique(parsedSongs);
    }

    for (final e in scoped) {
      final raw = _rawByMalId[e.malId];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByMalId: metaByMalId,
        malCoverFallback: _malCoverCache,
        includeDub: anisongFilter.includeDub,
      );
      addAllUnique(
        parsed.where((s) => s.matchesQuery(trimmed, filter: anisongFilter)),
      );
    }

    final filtered = applyAniSongFilter(
      filterBySeasonAndYear(
        merged,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
    );

    return AnimeSongsSearchResult(
      items: filtered,
      isRankedTimeFallback: rankedTimeFallback,
    );
  }

  /// Searches across ALL songs in a user's anime list by anime title, song name, artist, or composer.
  Future<AnimeSongsSearchResult> searchMyListSongs({
    required String query,
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    List<int> priorityAnilistIds = const [],
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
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
    final titleMatchIds = anisongFilter.searchAnime
        ? _findMatchingAnimeIdsInRawList(
            rawMediaLists,
            trimmed,
            scopedMetaById.keys.toSet(),
          )
        : const <int>[];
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
        includeDub: anisongFilter.includeDub,
      );
      parsed.sort(compareSongsWithinAnime);
      addAllUnique(parsed);
    }

    // Path B: AniSongDB song title, artist & composer search intersected with user's list IDs
    bool rankedTimeFallback = false;
    List<dynamic> rawSearchRows = const [];
    final hasRemoteTextFilters = anisongFilter.searchSong ||
        anisongFilter.searchArtist ||
        anisongFilter.searchComposer;
    if (hasRemoteTextFilters) {
      try {
        final payload = <String, dynamic>{
          'and_logic': false,
          'ignore_duplicate': anisongFilter.ignoreDuplicate,
          'filters': buildAniSongDbFiltersPayload(
            anisongFilter,
            seasonFilter: seasonFilter,
            yearFilter: yearFilter,
          ),
          if (anisongFilter.searchSong)
            'song_name_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
            },
          if (anisongFilter.searchArtist)
            'artist_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
            },
          if (anisongFilter.searchComposer)
            'composer_search_filter': {
              'search': trimmed,
              'partial_match': anisongFilter.partialMatch,
              'match_case': anisongFilter.matchCase,
              'arrangement': true,
            },
        };
        final res = await _dio.post(
          'https://anisongdb.com/api/search_request',
          data: payload,
        );
        if (res.data is List) rawSearchRows = res.data as List;
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        if (code == 400 || code == 422 || code == 500 || code == 502 || code == 503) {
          rankedTimeFallback = true;
        } else if (titleMatchIds.isEmpty) {
          final hasAnyCached = scopedMetaById.keys.any(_rawByAnilistId.containsKey);
          if (!hasAnyCached) rethrow;
        }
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
          includeDub: anisongFilter.includeDub,
        ),
      );
      addAllUnique(parsedSongs);
    }

    // Path C: Scan already cached anime in scopedMetaById for song/artist/composer matches
    for (final meta in scopedMetas) {
      final raw = _rawByAnilistId[meta.anilistId];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: scopedMetaById,
        includeDub: anisongFilter.includeDub,
      );
      addAllUnique(
        parsed.where((s) => s.matchesQuery(trimmed, filter: anisongFilter)),
      );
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
            includeDub: anisongFilter.includeDub,
          );
          addAllUnique(
            parsed.where((s) => s.matchesQuery(trimmed, filter: anisongFilter)),
          );
        }
      }
    }

    final filtered = applyAniSongFilter(
      filterBySeasonAndYear(
        merged,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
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
    bool includeDub = true,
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
        includeDub: includeDub,
      );
      parsed.sort(compareSongsWithinAnime);
      songs.addAll(maxPerAnime != null ? parsed.take(maxPerAnime) : parsed);
    }
    return songs;
  }

  Future<ExploreSongsPage> fetchTrendingExploreSongsPage({
    required String titleLanguage,
    int page = 1,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final cacheKey = '${titleLanguage.toUpperCase()}|$safePage';
    final cached = _exploreTrendingPageCache[cacheKey];
    if (cached != null) return cached;

    final res = await _apiClient.postGraphQL(
      query: _trendingAnimeQuery,
      variables: {'page': safePage},
    );
    final pageMap = res['Page'] as Map<String, dynamic>?;
    final pageInfo = pageMap?['pageInfo'] as Map<String, dynamic>?;
    final hasNextPage = pageInfo?['hasNextPage'] == true;
    final currentPage = (pageInfo?['currentPage'] as num?)?.toInt() ?? safePage;
    final mediaList =
        (pageMap?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final songs = await _fetchSongsFromMediaList(
      mediaList,
      titleLanguage,
      'TRENDING',
      maxPerAnime: 4,
    );
    final result = ExploreSongsPage(
      items: songs,
      currentPage: currentPage,
      hasNextPage: hasNextPage,
    );
    _exploreTrendingPageCache[cacheKey] = result;
    return result;
  }

  Future<List<AnimeSongItem>> fetchTrendingExploreSongs({
    required String titleLanguage,
  }) async {
    final page = await fetchTrendingExploreSongsPage(
      titleLanguage: titleLanguage,
      page: 1,
    );
    return page.items;
  }

  /// Fetches popular anime songs on Explore scoped by optional [season] and [year].
  Future<ExploreSongsPage> fetchExploreSongsByFilterPage({
    required String titleLanguage,
    String? season,
    int? year,
    int page = 1,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final rawSeason = season?.trim().toUpperCase();
    final normSeason = (rawSeason == null || rawSeason.isEmpty || rawSeason == 'ALL')
        ? null
        : (rawSeason == 'AUTUMN' ? 'FALL' : rawSeason);
    if (normSeason == null && year == null) {
      return fetchTrendingExploreSongsPage(
        titleLanguage: titleLanguage,
        page: safePage,
      );
    }

    final cacheKey =
        '${titleLanguage.toUpperCase()}|${normSeason ?? "ALL"}|${year ?? "ALL"}|$safePage';
    final cached = _exploreFilterCache[cacheKey];
    if (cached != null) return cached;

    final variables = <String, dynamic>{
      'season': ?normSeason,
      'seasonYear': ?year,
      'page': safePage,
    };
    final res = await _apiClient.postGraphQL(
      query: _exploreBySeasonQuery,
      variables: variables,
    );
    final pageMap = res['Page'] as Map<String, dynamic>?;
    final pageInfo = pageMap?['pageInfo'] as Map<String, dynamic>?;
    final hasNextPage = pageInfo?['hasNextPage'] == true;
    final currentPage = (pageInfo?['currentPage'] as num?)?.toInt() ?? safePage;
    final mediaList =
        (pageMap?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final songs = await _fetchSongsFromMediaList(
      mediaList,
      titleLanguage,
      'SEASONAL',
      maxPerAnime: 4,
    );
    final result = ExploreSongsPage(
      items: songs,
      currentPage: currentPage,
      hasNextPage: hasNextPage,
    );
    _exploreFilterCache[cacheKey] = result;
    return result;
  }

  /// Fetches popular anime songs on Explore scoped by optional [season] and [year].
  Future<List<AnimeSongItem>> fetchExploreSongsByFilter({
    required String titleLanguage,
    String? season,
    int? year,
  }) async {
    final page = await fetchExploreSongsByFilterPage(
      titleLanguage: titleLanguage,
      season: season,
      year: year,
      page: 1,
    );
    return page.items;
  }

  Future<List<AnimeSongItem>> _fallbackSearchViaAniList(
    String trimmed,
    String titleLanguage, {
    bool includeDub = true,
  }) async {
    final res = await _apiClient.postGraphQL(
      query: _searchAnimeIdsQuery,
      variables: {'search': trimmed},
    );
    final mediaList =
        (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return _fetchSongsFromMediaList(
      mediaList,
      titleLanguage,
      'SEARCH',
      includeDub: includeDub,
    );
  }

  Future<AnimeSongsSearchResult> searchExploreSongs({
    required String query,
    required String titleLanguage,
    AnimeSongCategory category = AnimeSongCategory.all,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
    String? seasonFilter,
    int? yearFilter,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const AnimeSongsSearchResult(items: []);
    }

    final filtersPayload = buildAniSongDbFiltersPayload(
      anisongFilter,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
    );
    final cacheKey =
        '${titleLanguage.toUpperCase()}::${trimmed.toLowerCase()}::${anisongFilter.cacheSignature}::${seasonFilter ?? ""}|${yearFilter ?? ""}';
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
    final effectiveAnime =
        anisongFilter.hasAnySearchField ? anisongFilter.searchAnime : true;

    try {
      final payload = <String, dynamic>{
        'and_logic': false,
        'ignore_duplicate': anisongFilter.ignoreDuplicate,
        'filters': filtersPayload,
        if (effectiveAnime)
          'anime_search_filter': {
            'search': trimmed,
            'partial_match': anisongFilter.partialMatch,
            'match_case': anisongFilter.matchCase,
          },
        if (anisongFilter.searchSong)
          'song_name_search_filter': {
            'search': trimmed,
            'partial_match': anisongFilter.partialMatch,
            'match_case': anisongFilter.matchCase,
          },
        if (anisongFilter.searchArtist)
          'artist_search_filter': {
            'search': trimmed,
            'partial_match': anisongFilter.partialMatch,
            'match_case': anisongFilter.matchCase,
          },
        if (anisongFilter.searchComposer)
          'composer_search_filter': {
            'search': trimmed,
            'partial_match': anisongFilter.partialMatch,
            'match_case': anisongFilter.matchCase,
            'arrangement': true,
          },
      };
      final res = await _dio.post(
        'https://anisongdb.com/api/search_request',
        data: payload,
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
        // AMQ disables song/artist/composer search during ranked time; fall back to anime search
        rankedTimeFallback = true;
        try {
          final res = await _dio.post(
            'https://anisongdb.com/api/search_request',
            data: {
              'and_logic': false,
              'ignore_duplicate': anisongFilter.ignoreDuplicate,
              'filters': filtersPayload,
              'anime_search_filter': {
                'search': trimmed,
                'partial_match': anisongFilter.partialMatch,
                'match_case': anisongFilter.matchCase,
              },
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
        malCoverFallback: _malCoverCache,
        includeDub: anisongFilter.includeDub,
      ),
    );

    if (parsed.isEmpty) {
      try {
        final fallback = await _fallbackSearchViaAniList(
          trimmed,
          titleLanguage,
          includeDub: anisongFilter.includeDub,
        );
        if (fallback.isNotEmpty) {
          parsed = applyAniSongFilter(
            filterBySeasonAndYear(
              fallback,
              seasonFilter: seasonFilter,
              yearFilter: yearFilter,
            ),
            anisongFilter,
          );
          primaryError = null;
        } else if (primaryError != null) {
          throw primaryError;
        }
      } catch (fallbackErr) {
        if (primaryError != null) throw primaryError;
        rethrow;
      }
    } else {
      parsed = applyAniSongFilter(
        filterBySeasonAndYear(
          parsed,
          seasonFilter: seasonFilter,
          yearFilter: yearFilter,
        ),
        anisongFilter,
      );
      final idsForCovers = parsed
          .map((e) => e.anilistId)
          .whereType<int>()
          .toSet()
          .toList();
      if (idsForCovers.isNotEmpty) {
        await _enrichCovers(idsForCovers);
        parsed = [
          for (final item in parsed)
            if ((item.coverUrl == null || item.coverUrl!.isEmpty) &&
                item.anilistId != null &&
                _coverCache[item.anilistId!] != null)
              item.copyWith(coverUrl: _coverCache[item.anilistId!])
            else
              item,
        ];
      }
      final malIdsForCovers = parsed
          .where((e) => (e.coverUrl == null || e.coverUrl!.isEmpty) && e.malId != null && e.malId! > 0)
          .map((e) => e.malId!)
          .toSet()
          .toList();
      if (malIdsForCovers.isNotEmpty) {
        await _enrichMalCovers(malIdsForCovers);
        parsed = [
          for (final item in parsed)
            if ((item.coverUrl == null || item.coverUrl!.isEmpty) &&
                item.malId != null &&
                _malCoverCache[item.malId!] != null)
              item.copyWith(coverUrl: _malCoverCache[item.malId!])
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
