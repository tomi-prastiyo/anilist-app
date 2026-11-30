import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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

  static List<String> _buildAudioUrls(String? audio) {
    final trimmed = audio?.trim() ?? '';
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return [trimmed];
    }
    return [
      'https://eudist.animemusicquiz.com/$trimmed',
      'https://naedist.animemusicquiz.com/$trimmed',
    ];
  }

  @visibleForTesting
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

      final songData = <String, dynamic>{
        'type': songType,
        'shortBadge': _buildShortBadge(songType, isOpening: isOpening, isEnding: isEnding),
        'name': name,
        'artist': artist,
        'composer': item['songComposer'] as String?,
        'arranger': item['songArranger'] as String?,
        'songLength': (item['songLength'] as num?)?.round(),
        'audio': item['audio'] as String?,
        'audioUrls': _buildAudioUrls(item['audio'] as String?),
        'hq': item['HQ'] as String?,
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

  static const String _animeThemesQuery = r'''
    query FindAnimeThemes($site: ResourceSite!, $ids: [Int!]) {
      findAnimeByExternalSite(site: $site, id: $ids) {
        slug
        siteUrl
        animethemes {
          type
          sequence
          slug
          song {
            title {
              romaji
            }
          }
          animethemeentries {
            version
            videos {
              edges {
                node {
                  tags
                  link
                  audio {
                    link
                  }
                }
              }
            }
          }
        }
      }
    }
  ''';

  static String _normThemeTitle(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  static String _normThemeTitleNoParens(String s) => s
      .replaceAll(RegExp(r'\([^)]*\)'), ' ')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();

  Future<Map<String, dynamic>?> _fetchAnimeThemesGraphQL({
    required int anilistId,
    int? malId,
  }) async {
    Future<Map<String, dynamic>?> queryBy(String site, int id) async {
      try {
        final res = await _themesDio.post(
          'https://graphql.animethemes.moe',
          data: {
            'query': _animeThemesQuery,
            'variables': {
              'site': site,
              'ids': [id],
            },
          },
        );
        if (res.data is Map) {
          final dataMap = (res.data as Map)['data'];
          if (dataMap is Map) {
            final found = dataMap['findAnimeByExternalSite'];
            if (found is List && found.isNotEmpty && found.first is Map) {
              return Map<String, dynamic>.from(found.first as Map);
            }
          }
        }
      } catch (_) {}
      return null;
    }

    final byAnilist = await queryBy('ANILIST', anilistId);
    if (byAnilist != null) return byAnilist;
    if (malId != null) {
      return queryBy('MAL', malId);
    }
    return null;
  }

  @visibleForTesting
  static Map<String, List<Map<String, dynamic>>> mergeAnimeThemesData(
    Map<String, List<Map<String, dynamic>>> baseThemes,
    Map<String, dynamic>? animeNode,
  ) {
    final openings = (baseThemes['openings'] ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final endings = (baseThemes['endings'] ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final insertSongs = (baseThemes['insertSongs'] ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    if (animeNode == null) {
      return {
        'openings': openings,
        'endings': endings,
        'insertSongs': insertSongs,
      };
    }

    final animeSlug = (animeNode['slug'] as String?)?.trim() ?? '';
    final rawSiteUrl = (animeNode['siteUrl'] as String?)?.trim() ?? '';
    final siteUrl = rawSiteUrl.isNotEmpty
        ? rawSiteUrl
        : (animeSlug.isNotEmpty ? 'https://animethemes.moe/anime/$animeSlug' : '');

    final rawAtList = animeNode['animethemes'];
    final List<Map<String, dynamic>> atEntries = [];

    if (rawAtList is List) {
      for (final rawTheme in rawAtList) {
        if (rawTheme is! Map) continue;
        final type = (rawTheme['type'] as String? ?? '').toUpperCase();
        if (type != 'OP' && type != 'ED') continue;
        final seq = (rawTheme['sequence'] as num?)?.toInt();
        final themeSlug = (rawTheme['slug'] as String?)?.trim() ?? '';
        final songMap = rawTheme['song'] as Map?;
        final titleMap = songMap?['title'] as Map?;
        final title = (titleMap?['romaji'] as String?)?.trim() ?? '';

        String? videoUrl;
        String? audioUrl;
        String? tags;
        int? version;

        final entriesList = rawTheme['animethemeentries'];
        if (entriesList is List && entriesList.isNotEmpty && entriesList.first is Map) {
          final firstEntry = entriesList.first as Map;
          version = (firstEntry['version'] as num?)?.toInt();
          final videosMap = firstEntry['videos'] as Map?;
          final edges = videosMap?['edges'] as List?;
          if (edges != null && edges.isNotEmpty && edges.first is Map) {
            final node = (edges.first as Map)['node'] as Map?;
            if (node != null) {
              tags = (node['tags'] as String?)?.trim();
              videoUrl = (node['link'] as String?)?.trim();
              final audioMap = node['audio'] as Map?;
              audioUrl = (audioMap?['link'] as String?)?.trim();
            }
          }
        }

        final verPart = (version != null && version > 1) ? 'v$version' : '';
        final tagPart = (tags != null && tags.isNotEmpty) ? '-$tags' : '';
        final pageUrl = (animeSlug.isNotEmpty && themeSlug.isNotEmpty)
            ? 'https://animethemes.moe/anime/$animeSlug/$themeSlug$verPart$tagPart'
            : siteUrl;

        atEntries.add({
          'bucket': type,
          'sequence': seq,
          'slug': themeSlug,
          'title': title,
          'pageUrl': pageUrl,
          'audioUrl': audioUrl,
          'videoUrl': videoUrl,
        });
      }
    }

    Map<String, dynamic>? findMatch(String bucket, String songName, int? seqNum) {
      final bucketItems = atEntries.where((e) => e['bucket'] == bucket).toList();
      if (bucketItems.isEmpty) return null;

      final normTarget = _normThemeTitle(songName);
      if (normTarget.isNotEmpty) {
        for (final item in bucketItems) {
          if (_normThemeTitle(item['title'] as String? ?? '') == normTarget) {
            return item;
          }
        }
        final normTargetNoParens = _normThemeTitleNoParens(songName);
        for (final item in bucketItems) {
          if (_normThemeTitleNoParens(item['title'] as String? ?? '') == normTargetNoParens) {
            return item;
          }
        }
      }

      if (seqNum != null && seqNum < 999) {
        for (final item in bucketItems) {
          if (item['sequence'] == seqNum) {
            return item;
          }
        }
      }
      return null;
    }

    void enrichTrack(Map<String, dynamic> track, String? bucket) {
      if (bucket != null) {
        final name = track['name'] as String? ?? '';
        final seq = _extractThemeNumber(track['type'] as String? ?? '');
        final match = findMatch(bucket, name, seq);
        if (match != null) {
          final pageUrl = match['pageUrl'] as String? ?? '';
          if (pageUrl.isNotEmpty) {
            track['animeThemesUrl'] = pageUrl;
          }
          final videoUrl = match['videoUrl'] as String?;
          if (videoUrl != null && videoUrl.isNotEmpty) {
            track['animeThemesVideoUrl'] = videoUrl;
          }
          final audioUrl = match['audioUrl'] as String?;
          if (audioUrl != null && audioUrl.isNotEmpty) {
            final urls = (track['audioUrls'] is List)
                ? List<String>.from((track['audioUrls'] as List).whereType<String>())
                : <String>[];
            if (!urls.contains(audioUrl)) {
              urls.add(audioUrl);
            }
            track['audioUrls'] = urls;
          }
          return;
        }
      }
      if (siteUrl.isNotEmpty && ((track['animeThemesUrl'] as String?)?.isEmpty ?? true)) {
        track['animeThemesUrl'] = siteUrl;
      }
    }

    if (openings.isEmpty && endings.isEmpty && atEntries.isNotEmpty) {
      for (final item in atEntries) {
        final bucket = item['bucket'] as String;
        final seq = item['sequence'] as int?;
        final isOp = bucket == 'OP';
        final fullType = isOp
            ? (seq != null ? 'Opening $seq' : 'Opening')
            : (seq != null ? 'Ending $seq' : 'Ending');
        final shortBadge = isOp
            ? (seq != null ? 'OP $seq' : 'OP')
            : (seq != null ? 'ED $seq' : 'ED');
        final title = (item['title'] as String?)?.isNotEmpty == true
            ? item['title'] as String
            : (item['slug'] as String? ?? fullType);
        final audioUrl = item['audioUrl'] as String?;
        final map = <String, dynamic>{
          'type': fullType,
          'shortBadge': shortBadge,
          'name': title,
          'artist': 'AnimeThemes',
          'audioUrls': (audioUrl != null && audioUrl.isNotEmpty) ? [audioUrl] : <String>[],
          'animeThemesUrl': item['pageUrl'],
          'animeThemesVideoUrl': item['videoUrl'],
        };
        if (isOp) {
          openings.add(map);
        } else {
          endings.add(map);
        }
      }
    } else {
      for (final op in openings) {
        enrichTrack(op, 'OP');
      }
      for (final ed in endings) {
        enrichTrack(ed, 'ED');
      }
    }

    for (final ins in insertSongs) {
      enrichTrack(ins, null);
    }

    return {
      'openings': openings,
      'endings': endings,
      'insertSongs': insertSongs,
    };
  }

  Future<Map<String, List<Map<String, dynamic>>>> _fetchAniSongDbThemes({
    required int anilistId,
    int? malId,
    required String queryTitle,
  }) async {
    // Tier 1: Exact AniList ID lookup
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

  /// Fetches Opening, Ending & Insert theme songs from AniSongDB and enriches with
  /// direct AnimeThemes GraphQL links & backup audio/video streams concurrently.
  Future<Map<String, List<Map<String, dynamic>>>> fetchMediaThemes({
    required int anilistId,
    int? malId,
    required String queryTitle,
  }) async {
    final aniSongFuture = _fetchAniSongDbThemes(
      anilistId: anilistId,
      malId: malId,
      queryTitle: queryTitle,
    );
    final animeThemesFuture = _fetchAnimeThemesGraphQL(
      anilistId: anilistId,
      malId: malId,
    );

    final aniSongResult = await aniSongFuture;
    final animeThemesResult = await animeThemesFuture;
    return mergeAnimeThemesData(aniSongResult, animeThemesResult);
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
