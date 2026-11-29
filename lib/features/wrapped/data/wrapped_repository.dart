import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import 'wrapped_models.dart';

final wrappedRepositoryProvider = Provider<WrappedRepository>((ref) {
  return WrappedRepository(ref.watch(apiClientProvider));
});

class WrappedRepository {
  final ApiClient _apiClient;
  final Map<int, WrappedRawData> _cache = {};

  WrappedRepository(this._apiClient);

  static const String _userHeaderQuery = r'''
    query WrappedUserHeader($userId: Int) {
      User(id: $userId) {
        id
        name
        avatar { large }
        bannerImage
        mediaListOptions { scoreFormat }
      }
    }
  ''';

  static const String _wrappedCollectionQuery = r'''
    query WrappedMediaCollection($userId: Int, $type: MediaType) {
      MediaListCollection(userId: $userId, type: $type) {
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
            }
          }
        }
      }
    }
  ''';

  static const String _wrappedActivitiesQuery = r'''
    query WrappedActivitiesQuery($userId: Int, $page: Int, $perPage: Int, $createdAfter: Int) {
      Page(page: $page, perPage: $perPage) {
        pageInfo { hasNextPage }
        activities(userId: $userId, createdAt_greater: $createdAfter, sort: ID_DESC) {
          __typename
          ... on ListActivity {
            id
            type
            createdAt
            replyCount
            likes { name }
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

  Future<WrappedRawData> fetchWrappedData({
    required int userId,
    String? fallbackUserName,
    String? fallbackAvatarUrl,
    String? fallbackBannerUrl,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cache.containsKey(userId)) {
      return _cache[userId]!;
    }

    // 1. User header + Anime & Manga collections in parallel
    final results = await Future.wait([
      _apiClient.postGraphQL(
        query: _userHeaderQuery,
        variables: {'userId': userId},
      ),
      _apiClient.postGraphQL(
        query: _wrappedCollectionQuery,
        variables: {'userId': userId, 'type': 'ANIME'},
      ),
      _apiClient.postGraphQL(
        query: _wrappedCollectionQuery,
        variables: {'userId': userId, 'type': 'MANGA'},
      ),
    ]);

    final userMap = results[0]['User'] as Map<String, dynamic>?;
    final userName = (userMap?['name'] as String?) ?? fallbackUserName ?? 'Hero';
    final avatarUrl = ((userMap?['avatar'] as Map<String, dynamic>?)?['large'] as String?) ??
        fallbackAvatarUrl;
    final bannerUrl = (userMap?['bannerImage'] as String?) ?? fallbackBannerUrl;
    final scoreFormat =
        ((userMap?['mediaListOptions'] as Map<String, dynamic>?)?['scoreFormat'] as String?) ??
            'POINT_100';

    final animeEntries = _parseEntries(
      results[1]['MediaListCollection'] as Map<String, dynamic>?,
      scoreFormat,
    );
    final mangaEntries = _parseEntries(
      results[2]['MediaListCollection'] as Map<String, dynamic>?,
      scoreFormat,
    );

    // 2. Fetch recent activities across up to 4 pages (current + previous year) best-effort
    final now = DateTime.now();
    final createdAfter =
        (DateTime(now.year - 1, 1, 1).millisecondsSinceEpoch / 1000).floor();
    final activities = <WrappedActivitySample>[];
    final seenActIds = <int>{};

    for (int page = 1; page <= 4; page++) {
      try {
        final actRes = await _apiClient.postGraphQL(
          query: _wrappedActivitiesQuery,
          variables: {
            'userId': userId,
            'page': page,
            'perPage': 50,
            'createdAfter': createdAfter,
          },
        );
        final pageMap = actRes['Page'] as Map<String, dynamic>?;
        final rawActs = (pageMap?['activities'] as List?) ?? const [];
        for (final item in rawActs) {
          if (item is! Map<String, dynamic>) continue;
          final id = item['id'] as int?;
          final ts = item['createdAt'] as int?;
          if (id == null || ts == null || !seenActIds.add(id)) continue;

          final typeStr = (item['type'] as String?) ?? '';
          final kind = typeStr.isNotEmpty
              ? typeStr
              : ((item['__typename'] as String?) == 'MessageActivity'
                  ? 'MESSAGE'
                  : (item['__typename'] as String?) == 'TextActivity'
                      ? 'TEXT'
                      : 'LIST');
          final likesRaw = (item['likes'] as List?) ?? const [];
          final likedNames = likesRaw
              .whereType<Map<String, dynamic>>()
              .map((l) => (l['name'] as String?) ?? '')
              .where((s) => s.isNotEmpty)
              .toList();

          activities.add(
            WrappedActivitySample(
              id: id,
              kind: kind,
              createdAt: DateTime.fromMillisecondsSinceEpoch(ts * 1000),
              replyCount: item['replyCount'] as int? ?? 0,
              likedByNames: likedNames,
            ),
          );
        }

        final hasNext =
            (pageMap?['pageInfo'] as Map<String, dynamic>?)?['hasNextPage'] == true;
        if (!hasNext) break;
      } catch (_) {
        // Activities are enrichment metrics; ignore partial failures cleanly.
        break;
      }
    }

    final rawData = WrappedRawData(
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      bannerUrl: bannerUrl,
      scoreFormat: scoreFormat,
      animeEntries: animeEntries,
      mangaEntries: mangaEntries,
      activities: activities,
    );
    _cache[userId] = rawData;
    return rawData;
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
            startedAt: WrappedCalculator.parseFuzzyDate(
              raw['startedAt'] as Map<String, dynamic>?,
            ),
            completedAt: WrappedCalculator.parseFuzzyDate(
              raw['completedAt'] as Map<String, dynamic>?,
            ),
            updatedAt: updatedAt,
            genres: ((media['genres'] as List?) ?? const []).whereType<String>().toList(),
            tags: tags,
            studios: studios,
          ),
        );
      }
    }

    return byMediaId.values.toList();
  }
}
