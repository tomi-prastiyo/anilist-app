import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SearchRepository(apiClient);
});

class SearchRepository {
  final ApiClient _apiClient;

  SearchRepository(this._apiClient);

  static const String searchMediaQuery = r'''
    query SearchMediaQuery(
      $page: Int,
      $perPage: Int,
      $search: String,
      $type: MediaType,
      $sort: [MediaSort],
      $genreIn: [String],
      $genreNotIn: [String],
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

  Future<Map<String, dynamic>> searchMedia({
    required int page,
    int perPage = 20,
    String? search,
    required String type, // ANIME or MANGA
    List<String>? genreIn,
    List<String>? genreNotIn,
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
