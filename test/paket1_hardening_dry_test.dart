import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilist_app/core/constants/api_constants.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/services/app_info_service.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/utils/markdown_input_util.dart';
import 'package:anilist_app/core/utils/media_status_util.dart';
import 'package:anilist_app/core/utils/score_util.dart';
import 'package:anilist_app/core/utils/text_util.dart';
import 'package:anilist_app/core/utils/theme_song_util.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/domain/models/user_model.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';

class _FakeApiClient extends ApiClient {
  final Future<Map<String, dynamic>> Function(
    String query,
    Map<String, dynamic>? variables,
  ) handler;

  _FakeApiClient(this.handler) : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) {
    return handler(query, variables);
  }
}

class _InMemoryAuthRepository extends AuthRepository {
  bool tokenPresent;
  bool clearAuthCalled = false;
  UserModel? cachedUser;
  Object? viewerError;

  _InMemoryAuthRepository({
    required LocalStorageService localStorage,
    this.tokenPresent = true,
    this.cachedUser,
    this.viewerError,
  }) : super(_FakeApiClient((_, _) async => {}), SecureStorageService(), localStorage);

  @override
  bool get isGuest => false;

  @override
  Future<bool> hasToken() async => tokenPresent;

  @override
  Future<UserModel> getViewer() async {
    throw viewerError ?? StateError('Unexpected getViewer call');
  }

  @override
  UserModel? getCachedViewer() => cachedUser;

  @override
  Future<void> cacheViewer(UserModel user) async {
    cachedUser = user;
  }

  @override
  Future<void> clearAuth() async {
    clearAuthCalled = true;
    tokenPresent = false;
    cachedUser = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthController offline resilience & 401 handling', () {
    const sampleUser = UserModel(
      id: 42,
      name: 'Yuuna',
      avatarUrl: 'https://example.com/avatar.png',
      titleLanguage: 'ROMAJI',
      scoreFormat: 'POINT_100',
      displayAdultContent: false,
    );

    test('preserves token and uses cached viewer on transient network error', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final repo = _InMemoryAuthRepository(
        localStorage: storage,
        tokenPresent: true,
        cachedUser: sampleUser,
        viewerError: ApiException('Connection failed', isNetworkError: true),
      );

      final controller = AuthController(repo);
      await Future<void>.delayed(Duration.zero);

      expect(repo.clearAuthCalled, isFalse);
      expect(repo.tokenPresent, isTrue);
      expect(controller.state, isA<Authenticated>());
      expect((controller.state as Authenticated).user.name, 'Yuuna');
    });

    test('clears token and cache on HTTP 401 unauthorized', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final repo = _InMemoryAuthRepository(
        localStorage: storage,
        tokenPresent: true,
        cachedUser: sampleUser,
        viewerError: ApiException('Invalid token', statusCode: 401),
      );

      final controller = AuthController(repo);
      await Future<void>.delayed(Duration.zero);

      expect(repo.clearAuthCalled, isTrue);
      expect(repo.tokenPresent, isFalse);
      expect(repo.cachedUser, isNull);
      expect(controller.state, isA<Unauthenticated>());
    });

    test('emits Unauthenticated without deleting token when offline and no cache exists', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final repo = _InMemoryAuthRepository(
        localStorage: storage,
        tokenPresent: true,
        cachedUser: null,
        viewerError: ApiException('Timeout', isNetworkError: true),
      );

      final controller = AuthController(repo);
      await Future<void>.delayed(Duration.zero);

      expect(repo.clearAuthCalled, isFalse);
      expect(repo.tokenPresent, isTrue);
      expect(controller.state, isA<Unauthenticated>());
    });

    test('UserModel round-trips through toJson / fromJson cleanly', () {
      final roundTrip = UserModel.fromJson(sampleUser.toJson());
      expect(roundTrip, equals(sampleUser));
    });
  });

  group('MediaListRepository chunk pagination', () {
    test('fetches multiple chunks until hasNextChunk is false and deduplicates entries', () async {
      final requestedChunks = <int>[];
      final fakeApi = _FakeApiClient((_, vars) async {
        final chunk = vars?['chunk'] as int? ?? 1;
        requestedChunks.add(chunk);
        if (chunk == 1) {
          return {
            'MediaListCollection': {
              'hasNextChunk': true,
              'lists': [
                {
                  'name': 'Watching',
                  'status': 'CURRENT',
                  'isCustomList': false,
                  'entries': [
                    {
                      'id': 1,
                      'media': {'id': 101},
                    },
                    {
                      'id': 2,
                      'media': {'id': 102},
                    },
                  ],
                },
              ],
            },
          };
        }
        return {
          'MediaListCollection': {
            'hasNextChunk': false,
            'lists': [
              {
                'name': 'Watching',
                'status': 'CURRENT',
                'isCustomList': false,
                'entries': [
                  {
                    'id': 2,
                    'media': {'id': 102},
                  },
                  {
                    'id': 3,
                    'media': {'id': 103},
                  },
                ],
              },
            ],
          },
        };
      });

      final repo = MediaListRepository(fakeApi);
      final lists = await repo.fetchUserMediaLists(userId: 7, type: 'ANIME');

      expect(requestedChunks, equals([1, 2]));
      expect(lists.length, 1);
      final entries = lists.first['entries'] as List<Map<String, dynamic>>;
      expect(entries.map((e) => e['id']).toList(), equals([1, 2, 3]));
    });
  });

  group('Shared DRY utilities', () {
    test('ScoreUtil formats, steps, and normalizes scores', () {
      expect(ScoreUtil.maxScoreForFormat('POINT_100'), 100.0);
      expect(ScoreUtil.maxScoreForFormat('POINT_10_DECIMAL'), 10.0);
      expect(ScoreUtil.maxScoreForFormat('POINT_5'), 5.0);
      expect(ScoreUtil.maxScoreForFormat('POINT_3'), 3.0);
      expect(ScoreUtil.stepForFormat('POINT_10_DECIMAL'), 0.5);
      expect(ScoreUtil.stepForFormat('POINT_10'), 1.0);
      expect(ScoreUtil.normalizeScore('POINT_10', 85), 8.5);
      expect(ScoreUtil.normalizeScore('POINT_5', 4), 4.0);
    });

    test('MediaStatusUtil maps AniList and MAL statuses consistently', () {
      expect(MediaStatusUtil.statusColor('CURRENT'), AppColors.statusWatching);
      expect(MediaStatusUtil.statusColor('on_hold'), AppColors.statusPaused);
      expect(MediaStatusUtil.statusColor('plan_to_read'), AppColors.statusPlanning);
      expect(MediaStatusUtil.formatListStatusLabel('CURRENT', isManga: false), 'Watching');
      expect(MediaStatusUtil.formatListStatusLabel('CURRENT', isManga: true), 'Reading');
      expect(MediaStatusUtil.formatListStatusLabel('REPEATING', isManga: false), 'Rewatching');
      expect(MediaStatusUtil.formatListStatusLabel('REPEATING', isManga: true), 'Rereading');
    });

    test('ThemeSongUtil handles badges, ordering numbers, CDN URLs, and duration', () {
      expect(ThemeSongUtil.extractThemeNumber('Opening 2'), 2);
      expect(ThemeSongUtil.extractThemeNumber('Insert Song'), 999);
      expect(
        ThemeSongUtil.buildShortBadge('Opening 3', isOpening: true, isEnding: false),
        'OP 3',
      );
      expect(
        ThemeSongUtil.buildShortBadge('Ending', isOpening: false, isEnding: true),
        'ED',
      );
      expect(ThemeSongUtil.buildCdnUrls('track.mp3').length, ApiConstants.amqCdnBases.length);
      expect(ThemeSongUtil.buildCdnUrls('https://cdn.example.com/a.mp3'), ['https://cdn.example.com/a.mp3']);
      expect(ThemeSongUtil.formatSongDuration(95), '1:35');
      expect(ThemeSongUtil.formatSongDuration(0), isNull);
    });

    test('TextUtil.formatSeasonLabel and MarkdownInputUtil.wrapSelection work properly', () {
      expect(TextUtil.formatSeasonLabel('WINTER'), 'Winter');
      expect(TextUtil.formatSeasonLabel('FALL'), 'Fall');
      expect(TextUtil.formatSeasonLabel(null, fallback: 'All'), 'All');

      final controller = TextEditingController(text: 'hello world');
      controller.selection = const TextSelection(baseOffset: 6, extentOffset: 11);
      MarkdownInputUtil.wrapSelection(controller, '__', '__', selectInserted: true);
      expect(controller.text, 'hello __world__');
      expect(controller.selection.baseOffset, 8);
      expect(controller.selection.extentOffset, 13);
      controller.dispose();
    });

    test('AppColors.foregroundOn supports custom thresholds and AppInfoService falls back', () async {
      expect(AppColors.foregroundOn(Colors.white), Colors.black);
      expect(AppColors.foregroundOn(Colors.black), Colors.white);
      expect(AppColors.foregroundOn(const Color(0xFF999999), threshold: 0.62), Colors.white);
      expect(await AppInfoService.getAppVersion(), ApiConstants.appVersionFallback);
      expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, 'Overpass');
      expect(AppTheme.darkTheme.textTheme.bodyMedium?.fontFamily, 'Overpass');
      expect(AppTheme.yuyuyuTheme().textTheme.bodyMedium?.fontFamily, 'Overpass');
    });
  });
}
