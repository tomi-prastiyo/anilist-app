import 'dart:async';

import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/features/auth/domain/models/user_model.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/profile/data/profile_repository.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
class StaticGuestController extends AuthController {
  StaticGuestController(super.repo) {
    state = GuestMode();
  }

  @override
  Future<void> checkAuth() async {
    state = GuestMode();
  }
}

class StaticAuthController extends AuthController {
  StaticAuthController(super.repo) {
    state = Authenticated(const UserModel(id: 123, name: 'Hero'));
  }

  @override
  Future<void> checkAuth() async {
    state = Authenticated(const UserModel(id: 123, name: 'Hero'));
  }
}

class FakeShelfAnimeRepository extends MediaListRepository {
  FakeShelfAnimeRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Watching',
        'status': 'CURRENT',
        'entries': [
          {
            'id': 1,
            'status': 'CURRENT',
            'progress': 5,
            'updatedAt': 100,
            'media': {
              'id': 101,
              'type': 'ANIME',
              'episodes': 12,
              'title': {'romaji': 'Caught Up Airing'},
              'nextAiringEpisode': {'episode': 6},
            },
          },
        ],
      },
      {
        'name': 'Rewatching',
        'status': 'REPEATING',
        'entries': [
          {
            'id': 2,
            'status': 'REPEATING',
            'progress': 4,
            'repeat': 1,
            'updatedAt': 200,
            'media': {
              'id': 102,
              'type': 'ANIME',
              'episodes': 12,
              'title': {'romaji': 'Yuuki Yuuna'},
            },
          },
        ],
      },
    ];
  }
}

class FakeProfileMediaTestRepository extends ProfileRepository {
  FakeProfileMediaTestRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchUserProfile({
    int? userId,
    String? userName,
  }) async {
    return {
      'id': userId ?? 123,
      'name': userName ?? 'Hero',
      'about': 'Yuusha-bu',
      'aboutHtml': '<p>Yuusha-bu</p>',
      'isFollowing': false,
      'isFollower': false,
      'avatar': {'large': null, 'medium': null},
      'bannerImage': null,
      'statistics': {
        'anime': {
          'count': 5,
          'meanScore': 80,
          'standardDeviation': 5,
          'minutesWatched': 1200,
          'episodesWatched': 50,
          'statuses': const [],
          'scores': const [],
          'formats': const [],
          'genres': const [],
        },
        'manga': {
          'count': 2,
          'meanScore': 82,
          'chaptersRead': 20,
          'volumesRead': 2,
          'statuses': const [],
          'scores': const [],
          'genres': const [],
        },
      },
      'favourites': {
        'anime': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'manga': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'characters': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'staff': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'studios': {'nodes': const []},
      },
    };
  }

  @override
  Future<Map<String, int>> fetchFollowCounts({required int userId}) async {
    return {'following': 12, 'followers': 34};
  }
}

WrappedRawData buildSampleWrappedRaw() {
  return WrappedRawData(
    userId: 1001,
    userName: 'PdBear',
    scoreFormat: 'POINT_100',
    animeEntries: [
      WrappedMediaEntry(
        mediaId: 20800,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Yuuki Yuuna wa Yuusha de Aru',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 75,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 1,
        isAdult: false,
        releaseYear: 2014,
        startedAt: DateTime(2026, 2, 1),
        completedAt: DateTime(2026, 2, 1),
        updatedAt: DateTime(2026, 2, 1),
        genres: const ['Drama', 'Mahou Shoujo', 'Fantasy'],
        tags: const ['Magic', 'Female Protagonist'],
        studios: const ['Studio Gokumi'],
      ),
      WrappedMediaEntry(
        mediaId: 20517,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Gochuumon wa Usagi desu ka?',
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 79,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: 2014,
        startedAt: DateTime(2026, 7, 10),
        completedAt: DateTime(2026, 8, 12),
        updatedAt: DateTime(2026, 8, 12),
        genres: const ['Comedy', 'Slice of Life'],
        tags: const ['Cute Girls', 'Magic'],
        studios: const ['White Fox'],
      ),
      WrappedMediaEntry(
        mediaId: 1001,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Older Year Entry',
        rawScore: 80,
        normalizedScore: 80,
        globalAverageScore: 80,
        progress: 24,
        progressVolumes: 0,
        totalEpisodesOrChapters: 24,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: 2023,
        completedAt: DateTime(2025, 3, 6),
        updatedAt: DateTime(2025, 3, 6),
        genres: const ['Action'],
        tags: const ['Action'],
        studios: const ['A-1 Pictures'],
      ),
    ],
    mangaEntries: [
      WrappedMediaEntry(
        mediaId: 86001,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Yagate Kimi ni Naru',
        rawScore: 92,
        normalizedScore: 92,
        globalAverageScore: 85,
        progress: 45,
        progressVolumes: 8,
        totalEpisodesOrChapters: 45,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        releaseYear: 2015,
        completedAt: DateTime(2026, 5, 14),
        updatedAt: DateTime(2026, 5, 14),
        genres: const ['Drama', 'Romance'],
        tags: const ['School Club'],
        studios: const [],
      ),
    ],
    activities: [
      WrappedActivitySample(
        id: 1,
        kind: 'ANIME_LIST',
        createdAt: DateTime(2026, 8, 12, 10),
        replyCount: 1,
        likedByNames: const ['CrossRein', 'PdBear'],
        status: 'watched episode',
        progressText: '1 - 12',
        mediaId: 20517,
        mediaType: 'ANIME',
        mediaDuration: 24,
      ),
      WrappedActivitySample(
        id: 2,
        kind: 'ANIME_LIST',
        createdAt: DateTime(2026, 8, 12, 14),
        replyCount: 0,
        likedByNames: const ['CrossRein'],
        status: 'rewatched episode',
        progressText: '1 - 12',
        mediaId: 20800,
        mediaType: 'ANIME',
        mediaDuration: 24,
      ),
      WrappedActivitySample(
        id: 3,
        kind: 'TEXT',
        createdAt: DateTime(2026, 5, 14, 21),
        replyCount: 2,
        likedByNames: const ['MimoriFan'],
      ),
    ],
  );
}

class FakeWrappedRepository extends WrappedRepository {
  final WrappedRawData data;
  final bool yearActivitiesLoaded;
  final Completer<WrappedRawData>? yearLoadCompleter;

  FakeWrappedRepository(
    this.data, {
    this.yearActivitiesLoaded = true,
    this.yearLoadCompleter,
  }) : super(ApiClient(SecureStorageService()));

  @override
  bool hasActivitiesForYear(int userId, int year) => yearActivitiesLoaded;

  @override
  bool hasAllTimeActivitiesLoaded(int userId) => yearActivitiesLoaded;

  @override
  Future<WrappedRawData> ensureAllTimeActivitiesLoaded(
    int userId, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(50, 1);
    if (yearLoadCompleter != null) return yearLoadCompleter!.future;
    return data;
  }

  @override
  Future<WrappedRawData> ensureYearAndPrevLoaded(
    int userId,
    int? year, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(50, 1);
    if (yearLoadCompleter != null) return yearLoadCompleter!.future;
    return data;
  }

  @override
  Future<WrappedRawData> fetchWrappedData({
    required int userId,
    String? fallbackUserName,
    String? fallbackAvatarUrl,
    String? fallbackBannerUrl,
    bool forceRefresh = false,
  }) async {
    return data;
  }
}
