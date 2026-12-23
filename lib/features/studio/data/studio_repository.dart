import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/media_models.dart';
import '../../../core/network/api_client.dart';

final studioRepositoryProvider = Provider<StudioRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return StudioRepository(apiClient);
});

/// Sort modes supported by AniList's `Studio.media` connection.
enum StudioSortOption {
  popularityDesc('POPULARITY_DESC', 'Popularity'),
  scoreDesc('SCORE_DESC', 'Score'),
  newest('START_DATE_DESC', 'Newest'),
  favouritesDesc('FAVOURITES_DESC', 'Favorites');

  final String graphqlValue;
  final String label;

  const StudioSortOption(this.graphqlValue, this.label);
}

/// One anime/manga credit returned by a studio's filmography connection.
class StudioMediaItem extends Equatable {
  final MediaSummary media;
  final bool isMainStudio;
  final String? listStatus;
  final int? listProgress;
  final double? listScore;

  const StudioMediaItem({
    required this.media,
    this.isMainStudio = false,
    this.listStatus,
    this.listProgress,
    this.listScore,
  });

  factory StudioMediaItem.fromEdge(Map<String, dynamic> edge) {
    final node = edge['node'] is Map<String, dynamic>
        ? edge['node'] as Map<String, dynamic>
        : (edge['node'] is Map
            ? Map<String, dynamic>.from(edge['node'] as Map)
            : const <String, dynamic>{});
    final listEntry = node['mediaListEntry'] is Map<String, dynamic>
        ? node['mediaListEntry'] as Map<String, dynamic>
        : (node['mediaListEntry'] is Map
            ? Map<String, dynamic>.from(node['mediaListEntry'] as Map)
            : null);

    return StudioMediaItem(
      media: MediaSummary.fromJson(node),
      isMainStudio: edge['isMainStudio'] == true,
      listStatus: listEntry?['status'] as String?,
      listProgress: (listEntry?['progress'] as num?)?.toInt(),
      listScore: (listEntry?['score'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [media, isMainStudio, listStatus, listProgress, listScore];
}

/// Parsed response for AniList's `Studio` detail query.
class StudioDetailData extends Equatable {
  final int id;
  final String name;
  final bool isAnimationStudio;
  final String? siteUrl;
  final bool isFavourite;
  final int favourites;
  final bool hasNextPage;
  final int? totalMedia;
  final List<StudioMediaItem> media;

  const StudioDetailData({
    required this.id,
    required this.name,
    this.isAnimationStudio = true,
    this.siteUrl,
    this.isFavourite = false,
    this.favourites = 0,
    this.hasNextPage = false,
    this.totalMedia,
    this.media = const [],
  });

  factory StudioDetailData.fromJson(Map<String, dynamic> json) {
    final mediaConn = json['media'] is Map<String, dynamic>
        ? json['media'] as Map<String, dynamic>
        : (json['media'] is Map
            ? Map<String, dynamic>.from(json['media'] as Map)
            : const <String, dynamic>{});
    final pageInfo = mediaConn['pageInfo'] is Map
        ? Map<String, dynamic>.from(mediaConn['pageInfo'] as Map)
        : const <String, dynamic>{};
    final rawEdges = (mediaConn['edges'] as List?) ?? const [];
    final items = rawEdges
        .whereType<Map>()
        .map((e) => StudioMediaItem.fromEdge(
              e is Map<String, dynamic> ? e : Map<String, dynamic>.from(e),
            ))
        .where((item) => item.media.id > 0)
        .toList();

    return StudioDetailData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Unknown Studio',
      isAnimationStudio: json['isAnimationStudio'] != false,
      siteUrl: json['siteUrl'] as String?,
      isFavourite: json['isFavourite'] == true,
      favourites: (json['favourites'] as num?)?.toInt() ?? 0,
      hasNextPage: pageInfo['hasNextPage'] == true,
      totalMedia: (pageInfo['total'] as num?)?.toInt(),
      media: items,
    );
  }

  StudioDetailData copyWith({
    bool? isFavourite,
    int? favourites,
    bool? hasNextPage,
    int? totalMedia,
    List<StudioMediaItem>? media,
  }) {
    return StudioDetailData(
      id: id,
      name: name,
      isAnimationStudio: isAnimationStudio,
      siteUrl: siteUrl,
      isFavourite: isFavourite ?? this.isFavourite,
      favourites: favourites ?? this.favourites,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      totalMedia: totalMedia ?? this.totalMedia,
      media: media ?? this.media,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        isAnimationStudio,
        siteUrl,
        isFavourite,
        favourites,
        hasNextPage,
        totalMedia,
        media,
      ];
}

class StudioRepository {
  final ApiClient _apiClient;

  StudioRepository(this._apiClient);

  static const String studioQuery = r'''
    query StudioDetail(
      $id: Int,
      $page: Int,
      $perPage: Int,
      $sort: [MediaSort],
      $onList: Boolean
    ) {
      Studio(id: $id) {
        id
        name
        isAnimationStudio
        siteUrl
        isFavourite
        favourites
        media(page: $page, perPage: $perPage, sort: $sort, onList: $onList) {
          pageInfo {
            total
            hasNextPage
          }
          edges {
            isMainStudio
            node {
              id
              type
              format
              status
              isAdult
              episodes
              chapters
              volumes
              averageScore
              season
              seasonYear
              startDate {
                year
                month
                day
              }
              title {
                romaji
                english
                native
                userPreferred
              }
              coverImage {
                extraLarge
                large
                medium
              }
              mediaListEntry {
                status
                progress
                score
              }
            }
          }
        }
      }
    }
  ''';

  static const String toggleStudioFavouriteMutation = r'''
    mutation ToggleStudioFavourite($studioId: Int) {
      ToggleFavourite(studioId: $studioId) {
        studios {
          nodes {
            id
          }
        }
      }
    }
  ''';

  Future<StudioDetailData> fetchStudioDetail({
    required int studioId,
    int page = 1,
    int perPage = 25,
    StudioSortOption sort = StudioSortOption.popularityDesc,
    bool? onList,
  }) async {
    final variables = <String, dynamic>{
      'id': studioId,
      'page': page,
      'perPage': perPage,
      'sort': [sort.graphqlValue],
      'onList': ?onList,
    };

    final response = await _apiClient.postGraphQL(
      query: studioQuery,
      variables: variables,
    );
    final raw = response['Studio'] as Map<String, dynamic>?;
    if (raw == null || raw.isEmpty) {
      throw StateError('Studio not found.');
    }
    return StudioDetailData.fromJson(raw);
  }

  Future<void> toggleFavourite(int studioId) async {
    await _apiClient.postGraphQL(
      query: toggleStudioFavouriteMutation,
      variables: {'studioId': studioId},
    );
  }
}
