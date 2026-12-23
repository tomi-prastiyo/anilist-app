import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import 'wrapped_models.dart';

final wrappedRepositoryProvider = Provider<WrappedRepository>((ref) {
  return WrappedRepository(ref.watch(apiClientProvider));
});

class WrappedRepository {
  final ApiClient _apiClient;
  final Map<int, WrappedRawData> _baseCache = {};
  final Map<String, List<WrappedActivitySample>> _yearActivityCache = {};

  WrappedRepository(this._apiClient);

  static const String _userHeaderQuery = r'''
    query WrappedUserHeader($userId: Int) {
      User(id: $userId) {
        id
        name
        createdAt
        avatar { large }
        bannerImage
        mediaListOptions { scoreFormat }
        favourites {
          anime(perPage: 25) { nodes { id } }
          manga(perPage: 25) { nodes { id } }
        }
      }
    }
  ''';

  static const int _collectionPerChunk = 500;
  static const int _maxCollectionChunks = 20;

  static const String _wrappedCollectionQuery = r'''
    query WrappedMediaCollection($userId: Int, $type: MediaType, $chunk: Int, $perChunk: Int) {
      MediaListCollection(userId: $userId, type: $type, chunk: $chunk, perChunk: $perChunk) {
        hasNextChunk
        lists {
          entries {
            status
            score
            progress
            progressVolumes
            repeat
            startedAt { year month day }
            completedAt { year month day }
            updatedAt
            media {
              id
              title {
                romaji
                english
                native
                userPreferred
              }
              type
              format
              episodes
              chapters
              duration
              isAdult
              averageScore
              seasonYear
              startDate { year }
              genres
              tags {
                name
                rank
                isMediaSpoiler
              }
              studios(isMain: true) {
                nodes {
                  name
                }
              }
              coverImage {
                large
                medium
              }
              relations {
                edges {
                  relationType
                  node {
                    id
                    type
                  }
                }
              }
            }
          }
        }
      }
    }
  ''';

  static const String _wrappedYearActivitiesQuery = r'''
    query WrappedYearActivitiesQuery(
      $userId: Int,
      $page: Int,
      $perPage: Int,
      $startSec: Int,
      $endSec: Int
    ) {
      Page(page: $page, perPage: $perPage) {
        pageInfo { hasNextPage }
        activities(
          userId: $userId,
          createdAt_greater: $startSec,
          createdAt_lesser: $endSec,
          sort: ID_DESC
        ) {
          __typename
          ... on ListActivity {
            id
            type
            status
            progress
            createdAt
            replyCount
            likes { name }
            media {
              id
              type
              duration
            }
          }
          ... on TextActivity {
            id
            type
            createdAt
            replyCount
            likes { name }
          }
          ... on MessageActivity {
            id
            type
            createdAt
            replyCount
            likes { name }
          }
        }
      }
    }
  ''';

  static const String _wrappedAllTimeActivitiesQuery = r'''
    query WrappedAllTimeActivitiesQuery($userId: Int, $page: Int, $perPage: Int) {
      Page(page: $page, perPage: $perPage) {
        pageInfo { hasNextPage }
        activities(userId: $userId, sort: ID_DESC) {
          __typename
          ... on ListActivity {
            id
            type
            status
            progress
            createdAt
            replyCount
            likes { name }
            media {
              id
              type
              duration
            }
          }
          ... on TextActivity {
            id
            type
            createdAt
            replyCount
            likes { name }
          }
          ... on MessageActivity {
            id
            type
            createdAt
            replyCount
            likes { name }
          }
        }
      }
    }
  ''';

  final Set<int> _allTimeLoadedUsers = {};
  final Set<int> _allTimeCompleteUsers = {};
  final Map<int, List<WrappedActivitySample>> _allTimeActivityCache = {};

  bool hasActivitiesForYear(int userId, int year) =>
      _allTimeCompleteUsers.contains(userId) || _yearActivityCache.containsKey('$userId:$year');

  bool hasAllTimeActivitiesLoaded(int userId) => _allTimeLoadedUsers.contains(userId);

  Future<WrappedRawData> fetchWrappedData({
    required int userId,
    String? fallbackUserName,
    String? fallbackAvatarUrl,
    String? fallbackBannerUrl,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _baseCache.containsKey(userId)) {
      return _withMergedActivities(userId);
    }

    // 1. User header + Anime & Manga collections (all chunks) in parallel
    final results = await Future.wait([
      _apiClient.postGraphQL(
        query: _userHeaderQuery,
        variables: {'userId': userId},
      ),
      _fetchAllCollectionRawChunks(userId: userId, type: 'ANIME'),
      _fetchAllCollectionRawChunks(userId: userId, type: 'MANGA'),
    ]);

    final headerRes = results[0] as Map<String, dynamic>;
    final userMap = headerRes['User'] as Map<String, dynamic>?;
    final userName = (userMap?['name'] as String?) ?? fallbackUserName ?? 'Hero';
    final createdSec = userMap?['createdAt'] as int?;
    final userCreatedAt = createdSec != null && createdSec > 0
        ? DateTime.fromMillisecondsSinceEpoch(createdSec * 1000)
        : null;
    final avatarUrl = ((userMap?['avatar'] as Map<String, dynamic>?)?['large'] as String?) ??
        fallbackAvatarUrl;
    final bannerUrl = (userMap?['bannerImage'] as String?) ?? fallbackBannerUrl;
    final scoreFormat =
        ((userMap?['mediaListOptions'] as Map<String, dynamic>?)?['scoreFormat'] as String?) ??
            'POINT_100';

    List<int> parseFavIds(String key) {
      final favs = userMap?['favourites'] as Map<String, dynamic>?;
      final nodes = ((favs?[key] as Map<String, dynamic>?)?['nodes'] as List?) ?? const [];
      return nodes
          .whereType<Map<String, dynamic>>()
          .map((n) => n['id'] as int?)
          .whereType<int>()
          .toList();
    }

    final favAnimeIds = parseFavIds('anime');
    final favMangaIds = parseFavIds('manga');

    final animeEntries = _parseEntriesFromChunks(
      results[1] as List<Map<String, dynamic>>,
      scoreFormat,
    );
    final mangaEntries = _parseEntriesFromChunks(
      results[2] as List<Map<String, dynamic>>,
      scoreFormat,
    );

    final baseRaw = WrappedRawData(
      userId: userId,
      userName: userName,
      userCreatedAt: userCreatedAt,
      favouriteAnimeIds: favAnimeIds,
      favouriteMangaIds: favMangaIds,
      avatarUrl: avatarUrl,
      bannerUrl: bannerUrl,
      scoreFormat: scoreFormat,
      animeEntries: animeEntries,
      mangaEntries: mangaEntries,
      activities: const [],
    );
    _baseCache[userId] = baseRaw;

    // 2. Fetch year-bounded activities for current year & previous year in parallel
    final defaultYear = WrappedCalculator.pickDefaultYear(baseRaw);
    await Future.wait([
      ensureYearActivitiesLoaded(userId, defaultYear, forceRefresh: forceRefresh),
      ensureYearActivitiesLoaded(userId, defaultYear - 1, forceRefresh: forceRefresh),
    ]);

    return _withMergedActivities(userId);
  }

  /// Ensures activities for [year] (up to 30 pages = 1,500 items) and [year - 1]
  /// are fetched and cached, returning the refreshed [WrappedRawData].
  Future<WrappedRawData> ensureYearAndPrevLoaded(
    int userId,
    int? year, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    if (year != null) {
      int currCount = 0;
      int prevCount = 0;
      int currPage = 0;
      int prevPage = 0;
      void emitProgress() {
        if (isCancelled?.call() == true) return;
        onProgress?.call(currCount + prevCount, currPage + prevPage);
      }

      final tasks = <Future<void>>[
        ensureYearActivitiesLoaded(
          userId,
          year,
          forceRefresh: forceRefresh,
          isCancelled: isCancelled,
          onProgress: (count, page) {
            currCount = count;
            currPage = page;
            emitProgress();
          },
        ),
        ensureYearActivitiesLoaded(
          userId,
          year - 1,
          forceRefresh: forceRefresh,
          isCancelled: isCancelled,
          onProgress: (count, page) {
            prevCount = count;
            prevPage = page;
            emitProgress();
          },
        ),
      ];
      await Future.wait(tasks);
    }
    return _withMergedActivities(userId);
  }

  Future<WrappedRawData> ensureAllTimeActivitiesLoaded(
    int userId, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    if (!forceRefresh && _allTimeLoadedUsers.contains(userId)) {
      return _withMergedActivities(userId);
    }
    _allTimeCompleteUsers.remove(userId);

    final seenIds = <int>{};
    final allSamples = <WrappedActivitySample>[];
    final byYear = <int, List<WrappedActivitySample>>{};
    int totalCount = 0;
    bool reachedEnd = false;
    bool hadError = false;

    for (int page = 1; page <= 60; page++) {
      if (isCancelled?.call() == true) {
        return _withMergedActivities(userId);
      }
      try {
        final actRes = await _apiClient.postGraphQL(
          query: _wrappedAllTimeActivitiesQuery,
          variables: {
            'userId': userId,
            'page': page,
            'perPage': 50,
          },
        );
        if (isCancelled?.call() == true) {
          return _withMergedActivities(userId);
        }
        final pageMap = actRes['Page'] as Map<String, dynamic>?;
        final rawActs = (pageMap?['activities'] as List?) ?? const [];
        for (final item in rawActs) {
          if (item is! Map<String, dynamic>) continue;
          final sample = _parseActivitySample(item);
          if (sample == null || !seenIds.add(sample.id)) continue;
          allSamples.add(sample);
          final y = sample.createdAt.toLocal().year;
          byYear.putIfAbsent(y, () => []).add(sample);
          totalCount++;
        }

        onProgress?.call(totalCount, page);

        final hasNext =
            (pageMap?['pageInfo'] as Map<String, dynamic>?)?['hasNextPage'] == true;
        if (!hasNext) {
          reachedEnd = true;
          break;
        }

        if (page % 10 == 0) {
          await Future.delayed(const Duration(milliseconds: 400));
          if (isCancelled?.call() == true) {
            return _withMergedActivities(userId);
          }
        }
      } catch (_) {
        hadError = true;
        break;
      }
    }

    if (isCancelled?.call() == true) {
      return _withMergedActivities(userId);
    }

    _allTimeActivityCache[userId] = allSamples;
    int? oldestYear;
    for (final y in byYear.keys) {
      if (oldestYear == null || y < oldestYear) oldestYear = y;
    }

    for (final kv in byYear.entries) {
      // Only mark a year cache entry as complete if we paginated past it without error
      if (reachedEnd || (!hadError && oldestYear != null && kv.key > oldestYear)) {
        _yearActivityCache['$userId:${kv.key}'] = kv.value;
      }
    }
    _allTimeLoadedUsers.add(userId);
    if (reachedEnd) _allTimeCompleteUsers.add(userId);
    return _withMergedActivities(userId);
  }

  Future<void> ensureYearActivitiesLoaded(
    int userId,
    int year, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    final key = '$userId:$year';
    if (!forceRefresh && hasActivitiesForYear(userId, year)) {
      return;
    }

    final startSec =
        (DateTime(year, 1, 1).millisecondsSinceEpoch / 1000).floor() - 1;
    final endSec =
        (DateTime(year + 1, 1, 1).millisecondsSinceEpoch / 1000).floor();

    final collected = <WrappedActivitySample>[];
    final seenIds = <int>{};

    for (int page = 1; page <= 30; page++) {
      if (isCancelled?.call() == true) return;
      try {
        final actRes = await _apiClient.postGraphQL(
          query: _wrappedYearActivitiesQuery,
          variables: {
            'userId': userId,
            'page': page,
            'perPage': 50,
            'startSec': startSec,
            'endSec': endSec,
          },
        );
        if (isCancelled?.call() == true) return;
        final pageMap = actRes['Page'] as Map<String, dynamic>?;
        final rawActs = (pageMap?['activities'] as List?) ?? const [];
        for (final item in rawActs) {
          if (item is! Map<String, dynamic>) continue;
          final sample = _parseActivitySample(item);
          if (sample == null || !seenIds.add(sample.id)) continue;
          collected.add(sample);
        }

        onProgress?.call(collected.length, page);

        final hasNext =
            (pageMap?['pageInfo'] as Map<String, dynamic>?)?['hasNextPage'] == true;
        if (!hasNext) break;

        if (page % 10 == 0) {
          await Future.delayed(const Duration(milliseconds: 350));
          if (isCancelled?.call() == true) return;
        }
      } catch (_) {
        // Store whatever partial activities succeeded without breaking Wrapped UI
        break;
      }
    }

    if (isCancelled?.call() == true) return;
    _yearActivityCache[key] = collected;
  }

  WrappedActivitySample? _parseActivitySample(Map<String, dynamic> item) {
    final id = item['id'] as int?;
    final ts = item['createdAt'] as int?;
    if (id == null || ts == null) return null;

    final typeStr = (item['type'] as String?) ?? '';
    final typename = item['__typename'] as String?;
    final kind = typeStr.isNotEmpty
        ? typeStr
        : (typename == 'MessageActivity'
            ? 'MESSAGE'
            : (typename == 'TextActivity' ? 'TEXT' : 'LIST'));

    final likesRaw = (item['likes'] as List?) ?? const [];
    final likedNames = likesRaw
        .whereType<Map<String, dynamic>>()
        .map((l) => (l['name'] as String?) ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final mediaMap = item['media'] as Map<String, dynamic>?;
    return WrappedActivitySample(
      id: id,
      kind: kind,
      createdAt: DateTime.fromMillisecondsSinceEpoch(ts * 1000),
      replyCount: item['replyCount'] as int? ?? 0,
      likedByNames: likedNames,
      status: item['status'] as String?,
      progressText: item['progress'] as String?,
      mediaId: mediaMap?['id'] as int?,
      mediaType: mediaMap?['type'] as String?,
      mediaDuration: mediaMap?['duration'] as int?,
    );
  }

  WrappedRawData _withMergedActivities(int userId) {
    final base = _baseCache[userId]!;
    final merged = <int, WrappedActivitySample>{};
    for (final act in _allTimeActivityCache[userId] ?? const []) {
      merged[act.id] = act;
    }
    for (final entry in _yearActivityCache.entries) {
      if (!entry.key.startsWith('$userId:')) continue;
      for (final act in entry.value) {
        merged[act.id] = act;
      }
    }
    return WrappedRawData(
      userId: base.userId,
      userName: base.userName,
      userCreatedAt: base.userCreatedAt,
      favouriteAnimeIds: base.favouriteAnimeIds,
      favouriteMangaIds: base.favouriteMangaIds,
      avatarUrl: base.avatarUrl,
      bannerUrl: base.bannerUrl,
      scoreFormat: base.scoreFormat,
      animeEntries: base.animeEntries,
      mangaEntries: base.mangaEntries,
      activities: merged.values.toList(),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchAllCollectionRawChunks({
    required int userId,
    required String type,
  }) async {
    final chunks = <Map<String, dynamic>>[];
    for (var chunk = 1; chunk <= _maxCollectionChunks; chunk++) {
      final res = await _apiClient.postGraphQL(
        query: _wrappedCollectionQuery,
        variables: {
          'userId': userId,
          'type': type,
          'chunk': chunk,
          'perChunk': _collectionPerChunk,
        },
      );
      final collection = res['MediaListCollection'] as Map<String, dynamic>?;
      if (collection == null) break;
      chunks.add(collection);

      var chunkEntries = 0;
      final lists = (collection['lists'] as List?) ?? const [];
      for (final listObj in lists) {
        if (listObj is Map && listObj['entries'] is List) {
          chunkEntries += (listObj['entries'] as List).length;
        }
      }

      if (collection['hasNextChunk'] != true || chunkEntries == 0) {
        break;
      }
    }
    return chunks;
  }

  List<WrappedMediaEntry> _parseEntriesFromChunks(
    List<Map<String, dynamic>> chunks,
    String scoreFormat,
  ) {
    final byMediaId = <int, WrappedMediaEntry>{};
    for (final chunk in chunks) {
      for (final entry in _parseEntries(chunk, scoreFormat)) {
        byMediaId.putIfAbsent(entry.mediaId, () => entry);
      }
    }
    return byMediaId.values.toList();
  }

  List<WrappedMediaEntry> _parseEntries(
    Map<String, dynamic>? collection,
    String scoreFormat,
  ) {
    if (collection == null) return const [];
    final lists = (collection['lists'] as List?) ?? const [];
    final byMediaId = <int, WrappedMediaEntry>{};

    for (final listObj in lists) {
      if (listObj is! Map<String, dynamic>) continue;
      final rawEntries = (listObj['entries'] as List?) ?? const [];
      for (final raw in rawEntries) {
        if (raw is! Map<String, dynamic>) continue;
        final media = raw['media'] as Map<String, dynamic>?;
        if (media == null) continue;
        final mediaId = media['id'] as int?;
        if (mediaId == null) continue;

        final title = (media['title'] as Map<String, dynamic>?) ?? const {};
        final cover = (media['coverImage'] as Map<String, dynamic>?) ?? const {};
        final rawScore = (raw['score'] as num?)?.toDouble() ?? 0.0;
        final normScore = WrappedCalculator.normalizeScore(rawScore, scoreFormat);

        final updatedSec = raw['updatedAt'] as int?;
        final updatedAt = updatedSec != null && updatedSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(updatedSec * 1000)
            : null;

        final rawTags = (media['tags'] as List?) ?? const [];
        final tags = rawTags
            .whereType<Map<String, dynamic>>()
            .where((t) => t['isMediaSpoiler'] != true && ((t['rank'] as int? ?? 0) >= 40))
            .map((t) => (t['name'] as String?) ?? '')
            .where((s) => s.isNotEmpty)
            .take(8)
            .toList();

        final studioNodes =
            ((media['studios'] as Map<String, dynamic>?)?['nodes'] as List?) ?? const [];
        final studios = studioNodes
            .whereType<Map<String, dynamic>>()
            .map((s) => (s['name'] as String?) ?? '')
            .where((s) => s.isNotEmpty)
            .toList();

        final startDateMap = media['startDate'] as Map<String, dynamic>?;
        final releaseYear =
            (media['seasonYear'] as int?) ?? (startDateMap?['year'] as int?);

        final type = (media['type'] as String?) ?? 'ANIME';
        final totalCount = type == 'MANGA'
            ? (media['chapters'] as int? ?? 0)
            : (media['episodes'] as int? ?? 0);

        const franchiseRelationTypes = {
          'SEQUEL',
          'PREQUEL',
          'PARENT',
          'SIDE_STORY',
          'SUMMARY',
          'ALTERNATIVE',
          'SPIN_OFF',
        };
        final relationEdges =
            ((media['relations'] as Map<String, dynamic>?)?['edges'] as List?) ?? const [];
        final relatedIds = <int>{};
        for (final edge in relationEdges) {
          if (edge is! Map<String, dynamic>) continue;
          final relType = edge['relationType'] as String?;
          if (!franchiseRelationTypes.contains(relType)) continue;
          final node = edge['node'] as Map<String, dynamic>?;
          if (node == null || node['type'] != type) continue;
          final relId = node['id'] as int?;
          if (relId != null && relId != mediaId) {
            relatedIds.add(relId);
          }
        }

        final (startedDt, startedHasMonth) = WrappedCalculator.parseFuzzyDateWithPrecision(
          raw['startedAt'] as Map<String, dynamic>?,
        );
        final (completedDt, completedHasMonth) =
            WrappedCalculator.parseFuzzyDateWithPrecision(
          raw['completedAt'] as Map<String, dynamic>?,
        );

        byMediaId.putIfAbsent(
          mediaId,
          () => WrappedMediaEntry(
            mediaId: mediaId,
            type: type,
            format: (media['format'] as String?) ?? type,
            listStatus: (raw['status'] as String?) ?? 'COMPLETED',
            titleRomaji: (title['romaji'] as String?) ??
                (title['userPreferred'] as String?) ??
                'Untitled',
            titleEnglish: title['english'] as String?,
            titleNative: title['native'] as String?,
            coverUrl: (cover['large'] as String?) ?? (cover['medium'] as String?),
            rawScore: rawScore,
            normalizedScore: normScore,
            globalAverageScore: media['averageScore'] as int? ?? 0,
            progress: raw['progress'] as int? ?? 0,
            progressVolumes: raw['progressVolumes'] as int? ?? 0,
            totalEpisodesOrChapters: totalCount,
            durationMinutes: media['duration'] as int? ?? (type == 'MANGA' ? 0 : 24),
            repeat: raw['repeat'] as int? ?? 0,
            isAdult: media['isAdult'] == true,
            releaseYear: releaseYear,
            startedAt: startedDt,
            completedAt: completedDt,
            updatedAt: updatedAt,
            startedMonthKnown: startedHasMonth,
            completedMonthKnown: completedHasMonth,
            genres: ((media['genres'] as List?) ?? const []).whereType<String>().toList(),
            tags: tags,
            studios: studios,
            relatedMediaIds: relatedIds.toList(),
          ),
        );
      }
    }

    return byMediaId.values.toList();
  }
}
