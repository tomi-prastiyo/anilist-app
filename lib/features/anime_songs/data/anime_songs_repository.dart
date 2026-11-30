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

class AnimeListMeta {
  final int anilistId;
  final String preferredTitle;
  final String? coverUrl;
  final String listStatus;

  const AnimeListMeta({
    required this.anilistId,
    required this.preferredTitle,
    this.coverUrl,
    required this.listStatus,
  });
}

class AnimeSongItem {
  final String trackId;
  final int? anilistId;
  final String animeTitle;
  final String animeJpName;
  final String animeEnName;
  final String? animeVintage;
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
  }) {
    return AnimeSongItem(
      trackId: trackId,
      anilistId: anilistId,
      animeTitle: animeTitle ?? this.animeTitle,
      animeJpName: animeJpName,
      animeEnName: animeEnName,
      animeVintage: animeVintage,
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

  const MyListSongsPage({
    required this.items,
    required this.loadedAnimeCount,
    required this.totalAnimeCount,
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

  AnimeSongsRepository(this._apiClient);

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

      results.add(
        AnimeSongItem(
          trackId: 'songs:${anilistId ?? 0}:$shortBadge:$songName:$artist',
          anilistId: anilistId,
          animeTitle: animeTitle,
          animeJpName: jpName,
          animeEnName: enName,
          animeVintage: (item['animeVintage'] as String?)?.trim(),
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

        metas.add(
          AnimeListMeta(
            anilistId: id,
            preferredTitle: title,
            coverUrl: coverUrl,
            listStatus: (entry['status'] as String? ?? statusKey).toUpperCase(),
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

  Future<MyListSongsPage> fetchMyListSongs({
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    int limit = 30,
    List<int> priorityAnilistIds = const [],
  }) async {
    final orderedMetas = extractOrderedAnimeMetas(rawMediaLists, titleLanguage);
    if (orderedMetas.isEmpty) {
      return const MyListSongsPage(
        items: [],
        loadedAnimeCount: 0,
        totalAnimeCount: 0,
      );
    }

    final Map<int, AnimeListMeta> metaById = {
      for (final m in orderedMetas) m.anilistId: m,
    };

    final Set<int> targetIds = {};
    int baseCount = 0;
    for (final m in orderedMetas) {
      if (baseCount >= limit) break;
      if (targetIds.add(m.anilistId)) baseCount++;
    }
    for (final id in priorityAnilistIds) {
      if (metaById.containsKey(id)) {
        targetIds.add(id);
      }
    }

    await _ensureAniSongDbCachedForIds(targetIds.toList());

    final List<AnimeSongItem> combined = [];
    for (final meta in orderedMetas) {
      if (!targetIds.contains(meta.anilistId)) continue;
      final raw = _rawByAnilistId[meta.anilistId];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: metaById,
      );
      parsed.sort(compareSongsWithinAnime);
      combined.addAll(parsed);
    }

    return MyListSongsPage(
      items: combined,
      loadedAnimeCount: baseCount.clamp(0, orderedMetas.length),
      totalAnimeCount: orderedMetas.length,
    );
  }

  Future<List<AnimeSongItem>> fetchTrendingExploreSongs({
    required String titleLanguage,
  }) async {
    final res = await _apiClient.postGraphQL(query: _trendingAnimeQuery);
    final mediaList =
        (res['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    if (mediaList.isEmpty) return const [];

    final Map<int, AnimeListMeta> trendingMeta = {};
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
      trendingMeta[id] = AnimeListMeta(
        anilistId: id,
        preferredTitle: title,
        coverUrl: coverUrl,
        listStatus: 'TRENDING',
      );
    }

    await _ensureAniSongDbCachedForIds(ids);

    final List<AnimeSongItem> songs = [];
    for (final id in ids) {
      final raw = _rawByAnilistId[id];
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRawSongs(
        raw,
        titleLanguage: titleLanguage,
        metaByAnilistId: trendingMeta,
        coverFallback: _coverCache,
      );
      parsed.sort(compareSongsWithinAnime);
      songs.addAll(parsed.take(4));
    }

    return songs;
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

    final bool wantOp =
        category == AnimeSongCategory.all || category == AnimeSongCategory.opening;
    final bool wantEd =
        category == AnimeSongCategory.all || category == AnimeSongCategory.ending;
    final bool wantIn =
        category == AnimeSongCategory.all || category == AnimeSongCategory.insert;

    List<dynamic> rawList = const [];
    bool rankedTimeFallback = false;

    try {
      final res = await _dio.post(
        'https://anisongdb.com/api/search_request',
        data: {
          'and_logic': false,
          'ignore_duplicate': true,
          'opening_filter': wantOp,
          'ending_filter': wantEd,
          'insert_filter': wantIn,
          'anime_search_filter': {'search': trimmed, 'partial_match': true},
          'song_name_search_filter': {'search': trimmed, 'partial_match': true},
          'artist_search_filter': {'search': trimmed, 'partial_match': true},
        },
      );
      if (res.data is List) rawList = res.data as List;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 400 ||
          statusCode == 422 ||
          statusCode == 500 ||
          statusCode == 502 ||
          statusCode == 503) {
        // AMQ disables song/artist search during ranked time (returns 400/422/503); fall back to anime title search
        rankedTimeFallback = true;
        final res = await _dio.post(
          'https://anisongdb.com/api/search_request',
          data: {
            'and_logic': false,
            'ignore_duplicate': true,
            'opening_filter': wantOp,
            'ending_filter': wantEd,
            'insert_filter': wantIn,
            'anime_search_filter': {'search': trimmed, 'partial_match': true},
          },
        );
        if (res.data is List) rawList = res.data as List;
      } else {
        rethrow;
      }
    }

    var parsed = parseRawSongs(
      rawList,
      titleLanguage: titleLanguage,
      coverFallback: _coverCache,
      filterCategory: category,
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
          if (item.coverUrl == null &&
              item.anilistId != null &&
              _coverCache[item.anilistId!] != null)
            item.copyWith(coverUrl: _coverCache[item.anilistId!])
          else
            item,
      ];
    }

    return AnimeSongsSearchResult(
      items: parsed,
      isRankedTimeFallback: rankedTimeFallback,
    );
  }
}
