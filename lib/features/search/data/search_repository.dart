import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SearchRepository(apiClient);
});

final mediaTagCollectionProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(searchRepositoryProvider).fetchMediaTags();
});

class SearchRepository {
  final ApiClient _apiClient;
  List<Map<String, dynamic>>? _cachedTags;

  SearchRepository(this._apiClient);

  static const List<Map<String, dynamic>> defaultMediaTags = [
    {'name': 'Isekai', 'category': 'Setting-Universe', 'isAdult': false},
    {'name': 'School', 'category': 'Setting-Scene', 'isAdult': false},
    {'name': 'Magic', 'category': 'Theme-Fantasy', 'isAdult': false},
    {'name': 'Female Protagonist', 'category': 'Cast-Main Cast', 'isAdult': false},
    {'name': 'Male Protagonist', 'category': 'Cast-Main Cast', 'isAdult': false},
    {'name': 'Time Manipulation', 'category': 'Theme-Sci-Fi', 'isAdult': false},
    {'name': 'Yuri', 'category': 'Theme-Romance', 'isAdult': false},
    {'name': 'Shounen', 'category': 'Demographic', 'isAdult': false},
    {'name': 'Seinen', 'category': 'Demographic', 'isAdult': false},
    {'name': 'Shoujo', 'category': 'Demographic', 'isAdult': false},
    {'name': 'Josei', 'category': 'Demographic', 'isAdult': false},
    {'name': 'Cute Girls Doing Cute Things', 'category': 'Theme-Slice of Life', 'isAdult': false},
    {'name': 'Revenge', 'category': 'Theme-Drama', 'isAdult': false},
    {'name': 'Tragedy', 'category': 'Theme-Drama', 'isAdult': false},
    {'name': 'Idol', 'category': 'Theme-Arts-Music', 'isAdult': false},
    {'name': 'Cyberpunk', 'category': 'Theme-Sci-Fi', 'isAdult': false},
    {'name': 'Post-Apocalyptic', 'category': 'Setting-Universe', 'isAdult': false},
    {'name': 'Martial Arts', 'category': 'Theme-Action', 'isAdult': false},
    {'name': 'Super Power', 'category': 'Theme-Action', 'isAdult': false},
    {'name': 'Demons', 'category': 'Cast-Traits', 'isAdult': false},
    {'name': 'Vampire', 'category': 'Cast-Traits', 'isAdult': false},
    {'name': 'Harem', 'category': 'Theme-Romance', 'isAdult': false},
    {'name': 'Love Triangle', 'category': 'Theme-Romance', 'isAdult': false},
    {'name': 'Coming of Age', 'category': 'Theme-Drama', 'isAdult': false},
    {'name': 'Iyashikei', 'category': 'Theme-Slice of Life', 'isAdult': false},
    {'name': 'Parody', 'category': 'Theme-Comedy', 'isAdult': false},
    {'name': 'Gore', 'category': 'Theme-Other', 'isAdult': false},
    {'name': 'Space', 'category': 'Setting-Universe', 'isAdult': false},
    {'name': 'Survival', 'category': 'Theme-Action', 'isAdult': false},
    {'name': 'Video Games', 'category': 'Theme-Game', 'isAdult': false},
    {'name': 'Ensemble Cast', 'category': 'Cast-Main Cast', 'isAdult': false},
    {'name': 'Time Skip', 'category': 'Setting-Time', 'isAdult': false},
    {'name': 'Alternate Universe', 'category': 'Setting-Universe', 'isAdult': false},
    {'name': 'Mythology', 'category': 'Theme-Fantasy', 'isAdult': false},
    {'name': 'Conspiracy', 'category': 'Theme-Drama', 'isAdult': false},
    {'name': 'Work', 'category': 'Setting-Scene', 'isAdult': false},
    {'name': 'Historical', 'category': 'Setting-Time', 'isAdult': false},
    {'name': 'Urban Fantasy', 'category': 'Setting-Universe', 'isAdult': false},
    {'name': 'Found Family', 'category': 'Theme-Slice of Life', 'isAdult': false},
    {'name': 'Primarily Female Cast', 'category': 'Cast-Main Cast', 'isAdult': false},
  ];

  static const String mediaTagCollectionQuery = r'''
    query MediaTagCollectionQuery {
      MediaTagCollection {
        name
        category
        isAdult
      }
    }
  ''';

  static const String searchMediaQuery = r'''
    query SearchMediaQuery(
      $page: Int,
      $perPage: Int,
      $search: String,
      $type: MediaType,
      $sort: [MediaSort],
      $genreIn: [String],
      $genreNotIn: [String],
      $tagIn: [String],
      $tagNotIn: [String],
      $formatIn: [MediaFormat],
      $statusIn: [MediaStatus],
      $season: MediaSeason,
      $seasonYear: Int,
      $isAdult: Boolean
    ) {
      Page(page: $page, perPage: $perPage) {
        pageInfo {
          currentPage
          hasNextPage
          lastPage
        }
        media(
          search: $search,
          type: $type,
          sort: $sort,
          genre_in: $genreIn,
          genre_not_in: $genreNotIn,
          tag_in: $tagIn,
          tag_not_in: $tagNotIn,
          format_in: $formatIn,
          status_in: $statusIn,
          season: $season,
          seasonYear: $seasonYear,
          isAdult: $isAdult
        ) {
          id
          isAdult
          title {
            romaji
            english
            native
            userPreferred
          }
          type
          format
          status
          episodes
          chapters
          nextAiringEpisode {
            airingAt
            episode
            timeUntilAiring
          }
          averageScore
          genres
          seasonYear
          season
          startDate {
            year
            month
            day
          }
          bannerImage
          coverImage {
            extraLarge
            large
            medium
          }
        }
      }
    }
  ''';

  static const String searchCharacterQuery = r'''
    query SearchCharacterQuery($page: Int, $perPage: Int, $search: String) {
      Page(page: $page, perPage: $perPage) {
        pageInfo {
          currentPage
          hasNextPage
        }
        characters(search: $search) {
          id
          name {
            userPreferred
            full
            native
          }
          image {
            medium
          }
        }
      }
    }
  ''';

  static const String searchStaffQuery = r'''
    query SearchStaffQuery($page: Int, $perPage: Int, $search: String) {
      Page(page: $page, perPage: $perPage) {
        pageInfo {
          currentPage
          hasNextPage
        }
        staff(search: $search) {
          id
          name {
            userPreferred
            full
          }
          image {
            medium
          }
          primaryOccupations
        }
      }
    }
  ''';

  static const String searchUserQuery = r'''
    query SearchUserQuery($page: Int, $perPage: Int, $search: String) {
      Page(page: $page, perPage: $perPage) {
        pageInfo {
          currentPage
          hasNextPage
        }
        users(search: $search) {
          id
          name
          about
          avatar {
            large
            medium
          }
          bannerImage
        }
      }
    }
  ''';

  Future<List<Map<String, dynamic>>> fetchMediaTags() async {
    if (_cachedTags != null && _cachedTags!.isNotEmpty) {
      return _cachedTags!;
    }
    try {
      final response = await _apiClient.postGraphQL(
        query: mediaTagCollectionQuery,
      );
      final raw = (response['MediaTagCollection'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where((t) => (t['name'] as String?)?.trim().isNotEmpty == true)
              .toList() ??
          const [];
      if (raw.isNotEmpty) {
        _cachedTags = raw;
        return raw;
      }
    } catch (_) {
      // Fallback gracefully to bundled non-adult tags
    }
    return defaultMediaTags;
  }

  Future<Map<String, dynamic>> searchMedia({
    required int page,
    int perPage = 20,
    String? search,
    required String type, // ANIME or MANGA
    List<String>? genreIn,
    List<String>? genreNotIn,
    List<String>? tagIn,
    List<String>? tagNotIn,
    List<String>? formatIn,
    List<String>? statusIn,
    String? season,
    int? seasonYear,
    String? sortBy,
    bool includeAdult = false,
  }) async {
    final Map<String, dynamic> vars = {
      'page': page,
      'perPage': perPage,
      'type': type,
      'sort': [sortBy ?? ((search != null && search.isNotEmpty) ? 'SEARCH_MATCH' : 'POPULARITY_DESC')],
    };
    if (!includeAdult) vars['isAdult'] = false;
    if (search != null && search.isNotEmpty) vars['search'] = search;
    if (genreIn != null && genreIn.isNotEmpty) vars['genreIn'] = genreIn;
    if (genreNotIn != null && genreNotIn.isNotEmpty) vars['genreNotIn'] = genreNotIn;
    if (tagIn != null && tagIn.isNotEmpty) vars['tagIn'] = tagIn;
    if (tagNotIn != null && tagNotIn.isNotEmpty) vars['tagNotIn'] = tagNotIn;
    if (formatIn != null && formatIn.isNotEmpty) vars['formatIn'] = formatIn;
    if (statusIn != null && statusIn.isNotEmpty) vars['statusIn'] = statusIn;
    if (type == 'ANIME' && season != null && season.isNotEmpty) vars['season'] = season;
    if (seasonYear != null) vars['seasonYear'] = seasonYear;

    final response = await _apiClient.postGraphQL(
      query: searchMediaQuery,
      variables: vars,
    );
    return response['Page'] as Map<String, dynamic>? ?? {};
  }

  /// Fetches a randomized page across the full matching AniList catalog
  /// (`lastPage` clamped to `1..200`) so Random Pick surfaces varied discoveries
  /// instead of repeating only the top 20 results.
  Future<({List<Map<String, dynamic>> media, int lastPage})> fetchRandomMediaBatch({
    required String type, // ANIME or MANGA
    List<String>? genreIn,
    List<String>? genreNotIn,
    List<String>? tagIn,
    List<String>? tagNotIn,
    List<String>? formatIn,
    List<String>? statusIn,
    String? season,
    int? seasonYear,
    bool includeAdult = false,
    int? knownLastPage,
    int? seed,
  }) async {
    var maxPage = (knownLastPage ?? 0).clamp(0, 200);
    Map<String, dynamic>? firstPageData;

    if (maxPage <= 0) {
      firstPageData = await searchMedia(
        page: 1,
        perPage: 25,
        type: type,
        genreIn: genreIn,
        genreNotIn: genreNotIn,
        tagIn: tagIn,
        tagNotIn: tagNotIn,
        formatIn: formatIn,
        statusIn: statusIn,
        season: season,
        seasonYear: seasonYear,
        sortBy: 'POPULARITY_DESC',
        includeAdult: includeAdult,
      );
      final rawLast = firstPageData['pageInfo']?['lastPage'] as int? ?? 1;
      maxPage = rawLast.clamp(1, 200);
    }

    final rng = seed != null ? Random(seed) : Random();
    final targetPage = maxPage > 1 ? 1 + rng.nextInt(maxPage) : 1;

    final Map<String, dynamic> pageData;
    if (targetPage == 1 && firstPageData != null) {
      pageData = firstPageData;
    } else {
      pageData = await searchMedia(
        page: targetPage,
        perPage: 25,
        type: type,
        genreIn: genreIn,
        genreNotIn: genreNotIn,
        tagIn: tagIn,
        tagNotIn: tagNotIn,
        formatIn: formatIn,
        statusIn: statusIn,
        season: season,
        seasonYear: seasonYear,
        sortBy: 'POPULARITY_DESC',
        includeAdult: includeAdult,
      );
    }

    final rawMedia = (pageData['media'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final items = rawMedia.where((m) => m['id'] != null).toList();
    return (media: items, lastPage: maxPage);
  }

  Future<Map<String, dynamic>> searchCharacters({
    required int page,
    int perPage = 20,
    String? search,
  }) async {
    final Map<String, dynamic> vars = {
      'page': page,
      'perPage': perPage,
    };
    if (search != null && search.isNotEmpty) vars['search'] = search;

    final response = await _apiClient.postGraphQL(
      query: searchCharacterQuery,
      variables: vars,
    );
    return response['Page'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> searchStaff({
    required int page,
    int perPage = 20,
    String? search,
  }) async {
    final Map<String, dynamic> vars = {
      'page': page,
      'perPage': perPage,
    };
    if (search != null && search.isNotEmpty) vars['search'] = search;

    final response = await _apiClient.postGraphQL(
      query: searchStaffQuery,
      variables: vars,
    );
    return response['Page'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> searchUsers({
    required int page,
    int perPage = 20,
    String? search,
  }) async {
    final Map<String, dynamic> vars = {
      'page': page,
      'perPage': perPage,
    };
    if (search != null && search.isNotEmpty) vars['search'] = search;

    final response = await _apiClient.postGraphQL(
      query: searchUserQuery,
      variables: vars,
    );
    return response['Page'] as Map<String, dynamic>? ?? {};
  }
}
