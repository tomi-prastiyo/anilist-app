import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final mediaDetailRepositoryProvider = Provider<MediaDetailRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MediaDetailRepository(apiClient);
});

class MediaDetailRepository {
  final ApiClient _apiClient;
  final Dio _themesDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 7),
      receiveTimeout: const Duration(seconds: 7),
      headers: {
        'Content-Type': 'application/json',
        'User-Agent': 'Mankai/1.0',
      },
    ),
  );

  MediaDetailRepository(this._apiClient);

  static const String mediaQuery = r'''
    query MediaQuery($id: Int) {
      Media(id: $id) {
        id
        idMal
        siteUrl
        title {
          romaji
          english
          native
          userPreferred
        }
        type
        format
        status
        isAdult
        description(asHtml: false)
        nextAiringEpisode {
          airingAt
          episode
          timeUntilAiring
        }
        startDate {
          year
          month
          day
        }
        endDate {
          year
          month
          day
        }
        season
        seasonYear
        episodes
        duration
        chapters
        volumes
        countryOfOrigin
        source
        coverImage {
          extraLarge
          large
          medium
        }
        bannerImage
        genres
        synonyms
        averageScore
        meanScore
        popularity
        favourites
        isFavourite
        trailer {
          id
          site
          thumbnail
        }
        rankings {
          id
          rank
          type
          context
          year
          season
        }
        tags {
          id
          name
          description
          rank
          isMediaSpoiler
        }
        externalLinks {
          id
          url
          site
          icon
          color
          type
          language
        }
        relations {
          edges {
            relationType
            node {
              id
              isAdult
              title {
                userPreferred
                romaji
              }
              format
              type
              status
              coverImage {
                medium
              }
            }
          }
        }
        characters(perPage: 25, sort: [ROLE, RELEVANCE, ID]) {
          edges {
            role
            node {
              id
              name {
                userPreferred
                full
              }
              image {
                medium
              }
            }
            voiceActors(language: JAPANESE, sort: [RELEVANCE, ID]) {
              id
              name {
                userPreferred
                full
              }
              image {
                medium
              }
              language
            }
          }
        }
        staff(perPage: 25, sort: [RELEVANCE, ID]) {
          edges {
            role
            node {
              id
              name {
                userPreferred
                full
              }
              image {
                medium
              }
            }
          }
        }
        studios {
          edges {
            isMain
            node {
              id
              name
            }
          }
        }
        recommendations(perPage: 8, sort: [RATING_DESC]) {
          nodes {
            mediaRecommendation {
              id
              isAdult
              title {
                userPreferred
              }
              format
              type
              coverImage {
                medium
              }
              averageScore
            }
          }
        }
        mediaListEntry {
          id
          status
          score
          progress
          progressVolumes
          repeat
          notes
          private
          startedAt {
            year
            month
            day
          }
          completedAt {
            year
            month
            day
          }
        }
      }
    }
  ''';

  static const String toggleFavouriteMutation = r'''
    mutation ToggleFavourite($animeId: Int, $mangaId: Int) {
      ToggleFavourite(animeId: $animeId, mangaId: $mangaId) {
        anime {
          nodes {
            id
          }
        }
        manga {
          nodes {
            id
          }
        }
      }
    }
  ''';

  Future<Map<String, dynamic>> fetchMediaDetail(int mediaId) async {
    final response = await _apiClient.postGraphQL(
      query: mediaQuery,
      variables: {'id': mediaId},
    );
    return response['Media'] as Map<String, dynamic>? ?? {};
  }

  Future<void> toggleFavourite({int? animeId, int? mangaId}) async {
    final Map<String, dynamic> vars = {};
    if (animeId != null) vars['animeId'] = animeId;
    if (mangaId != null) vars['mangaId'] = mangaId;

    await _apiClient.postGraphQL(
      query: toggleFavouriteMutation,
      variables: vars,
    );
  }

  static const Map<String, List<Map<String, dynamic>>> _emptyThemes = {
    'openings': [],
    'endings': [],
    'insertSongs': [],
  };

  static int _extractThemeNumber(String songType) {
    final m = RegExp(r'\d+').firstMatch(songType);
    return m != null ? (int.tryParse(m.group(0)!) ?? 999) : 999;
  }

  static String _buildShortBadge(String songType, {required bool isOpening, required bool isEnding}) {
    final m = RegExp(r'\d+').firstMatch(songType);
    final numStr = m != null ? ' ${m.group(0)}' : '';
    if (isOpening) return 'OP$numStr';
    if (isEnding) return 'ED$numStr';
    return 'IN$numStr';
  }

  static List<String> _buildCdnUrls(String? asset) {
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

  static Map<String, List<Map<String, dynamic>>> parseAndSortThemes(
    List<dynamic> rawItems, {
    int? requireAnilistId,
    int? requireMalId,
  }) {
    final List<Map<String, dynamic>> openings = [];
    final List<Map<String, dynamic>> endings = [];
    final List<Map<String, dynamic>> insertSongs = [];
    final Set<String> seenKeys = {};

    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      if (item['isDub'] == true) continue;

      if (requireAnilistId != null || requireMalId != null) {
        final linked = item['linked_ids'];
        final linkedMap = linked is Map ? linked : null;
        final linkedAnilist = (linkedMap?['anilist'] as num?)?.toInt();
        final linkedMal = (linkedMap?['myanimelist'] as num?)?.toInt();
        final matchesAnilist = requireAnilistId != null && linkedAnilist == requireAnilistId;
        final matchesMal = requireMalId != null && linkedMal == requireMalId;
        if (!matchesAnilist && !matchesMal) {
          continue;
        }
      }

      final songType = (item['songType'] as String? ?? 'Theme').trim();
      final name = (item['songName'] as String? ?? 'Unknown Title').trim();
      final artist = (item['songArtist'] as String? ?? 'Unknown Artist').trim();

      final dedupKey = '${songType.toLowerCase()}|${name.toLowerCase()}|${artist.toLowerCase()}';
      if (!seenKeys.add(dedupKey)) continue;

      final lowerType = songType.toLowerCase();
      final isOpening = lowerType.startsWith('opening');
      final isEnding = lowerType.startsWith('ending');

      final hqAsset = item['HQ'] as String?;
      final mqAsset = item['MQ'] as String?;
      final hqUrls = _buildCdnUrls(hqAsset);
      final videoUrls = hqUrls.isNotEmpty ? hqUrls : _buildCdnUrls(mqAsset);
      final audioUrls = _buildCdnUrls(item['audio'] as String?);

      final songData = <String, dynamic>{
        'type': songType,
        'shortBadge': _buildShortBadge(songType, isOpening: isOpening, isEnding: isEnding),
        'name': name,
        'artist': artist,
        'composer': item['songComposer'] as String?,
        'arranger': item['songArranger'] as String?,
        'songLength': (item['songLength'] as num?)?.round(),
        'audio': item['audio'] as String?,
        'audioUrls': audioUrls,
        'hq': hqAsset,
        'mq': mqAsset,
        'videoUrls': videoUrls,
      };

      if (isOpening) {
        openings.add(songData);
      } else if (isEnding) {
        endings.add(songData);
      } else {
        insertSongs.add(songData);
      }
    }

    int compareThemes(Map<String, dynamic> a, Map<String, dynamic> b) {
      final numCmp = _extractThemeNumber(a['type'] as String)
          .compareTo(_extractThemeNumber(b['type'] as String));
      if (numCmp != 0) return numCmp;
      return (a['name'] as String).compareTo(b['name'] as String);
    }

    openings.sort(compareThemes);
    endings.sort(compareThemes);

    return {
      'openings': openings,
      'endings': endings,
      'insertSongs': insertSongs,
    };
  }

  static bool _hasAnyTheme(Map<String, List<Map<String, dynamic>>> parsed) {
    return (parsed['openings']?.isNotEmpty ?? false) ||
        (parsed['endings']?.isNotEmpty ?? false) ||
        (parsed['insertSongs']?.isNotEmpty ?? false);
  }

  /// Fetches Opening, Ending & Insert theme songs exclusively from AniSongDB
  /// using exact AniList/MAL IDs first, with a strict ID-guarded title search fallback.
  Future<Map<String, List<Map<String, dynamic>>>> fetchMediaThemes({
    required int anilistId,
    int? malId,
    required String queryTitle,
  }) async {
    // Tier 1: Exact AniList ID lookup (skip when anilistId <= 0, e.g. MAL-only titles)
    if (anilistId > 0) {
      try {
        final res = await _themesDio.post(
          'https://anisongdb.com/api/anilist_ids_request',
          data: {
            'anilist_ids': [anilistId],
            'opening_filter': true,
            'ending_filter': true,
            'insert_filter': true,
            'ignore_duplicate': true,
          },
        );
        if (res.data is List) {
          final parsed = parseAndSortThemes(res.data as List);
          if (_hasAnyTheme(parsed)) return parsed;
        }
      } catch (_) {}
    }

    // Tier 2: Exact MAL ID lookup
    if (malId != null) {
      try {
        final res = await _themesDio.post(
          'https://anisongdb.com/api/mal_ids_request',
          data: {
            'mal_ids': [malId],
            'opening_filter': true,
            'ending_filter': true,
            'insert_filter': true,
            'ignore_duplicate': true,
          },
        );
        if (res.data is List) {
          final parsed = parseAndSortThemes(res.data as List);
          if (_hasAnyTheme(parsed)) return parsed;
        }
      } catch (_) {}
    }

    // Tier 3: Last-resort title search guarded by strict ID match
    final trimmedTitle = queryTitle.trim();
    if (trimmedTitle.isNotEmpty) {
      try {
        final res = await _themesDio.post(
          'https://anisongdb.com/api/search_request',
          data: {
            'and_logic': false,
            'ignore_duplicate': true,
            'anime_search_filter': {
              'search': trimmedTitle,
              'partial_match': true,
            },
          },
        );
        if (res.data is List) {
          return parseAndSortThemes(
            res.data as List,
            requireAnilistId: anilistId,
            requireMalId: malId,
          );
        }
      } catch (_) {}
    }

    return _emptyThemes;
  }

  static const String followingMediaListQuery = r'''
    query FollowingMediaListQuery($mediaId: Int) {
      Page(page: 1, perPage: 20) {
        mediaList(mediaId: $mediaId, isFollowing: true, sort: [UPDATED_TIME_DESC]) {
          id
          status
          score
          progress
          progressVolumes
          updatedAt
          user {
            id
            name
            avatar {
              medium
            }
          }
        }
      }
    }
  ''';

  Future<List<Map<String, dynamic>>> fetchFollowingMediaList(int mediaId) async {
    try {
      final res = await _apiClient.postGraphQL(
        query: followingMediaListQuery,
        variables: {'mediaId': mediaId},
      );
      final pageData = res['Page'] as Map<String, dynamic>?;
      return (pageData?['mediaList'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (_) {
      return [];
    }
  }
}
