import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/models/media_models.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_detail/data/theme_audio_service.dart';
import 'package:anilist_app/features/media_detail/presentation/widgets/media_info_grid.dart';
import 'package:anilist_app/features/media_editor/presentation/media_editor_bottom_sheet.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_screen.dart';
import 'package:anilist_app/features/studio/data/studio_repository.dart';
import 'package:anilist_app/features/studio/presentation/studio_detail_screen.dart';
import 'package:anilist_app/shared/state/favourite_sync_store.dart';

import 'helpers/fake_repositories.dart';

class _FakeStudioRepository extends StudioRepository {
  StudioDetailData page1Data;
  StudioDetailData? page2Data;
  final List<({int studioId, int page, StudioSortOption sort, bool? onList})> fetchCalls = [];
  int toggleFavCalls = 0;

  _FakeStudioRepository({
    required this.page1Data,
    this.page2Data,
  }) : super(ApiClient(SecureStorageService()));

  @override
  Future<StudioDetailData> fetchStudioDetail({
    required int studioId,
    int page = 1,
    int perPage = 25,
    StudioSortOption sort = StudioSortOption.popularityDesc,
    bool? onList,
  }) async {
    fetchCalls.add((studioId: studioId, page: page, sort: sort, onList: onList));
    if (page == 2 && page2Data != null) return page2Data!;
    return page1Data;
  }

  @override
  Future<void> toggleFavourite(int studioId) async {
    toggleFavCalls++;
  }
}

class _FakeCustomListsMediaListRepository extends MediaListRepository {
  final List<Map<String, dynamic>> rawLists;
  List<String>? lastSavedCustomLists;

  _FakeCustomListsMediaListRepository(this.rawLists)
      : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return rawLists;
  }

  @override
  Future<Map<String, dynamic>> saveMediaListEntry({
    int? id,
    required int mediaId,
    String? status,
    double? score,
    int? progress,
    int? progressVolumes,
    int? repeat,
    String? notes,
    bool? isPrivate,
    List<String>? customLists,
    Map<String, int>? startedAt,
    Map<String, int>? completedAt,
    bool clearStartedAt = false,
    bool clearCompletedAt = false,
  }) async {
    lastSavedCustomLists = customLists;
    return {
      'id': id ?? 99,
      'status': status ?? 'CURRENT',
      'customLists': customLists,
    };
  }
}

class _CapturingApiClient extends ApiClient {
  String? lastQuery;
  Map<String, dynamic>? lastVariables;
  Map<String, dynamic> response;

  _CapturingApiClient(this.response) : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    lastQuery = query;
    lastVariables = variables;
    return response;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Paket 5 — Audio Metadata, Studio Detail & Custom Lists', () {
    test('ThemeAudioService.play passes optional metadata and omits blank/null values', () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('com.tomiprastiyo.mankai/theme_audio');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await ThemeAudioService.instance.play(
        'track-1',
        ['https://example.com/op1.mp3'],
        title: 'Hoshi to Hana',
        artist: 'Sanshu Chuugaku Yuusha-bu',
        animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
      );
      await ThemeAudioService.instance.play(
        'track-2',
        ['https://example.com/op2.mp3'],
        title: '   ',
      );

      expect(calls.length, 2);
      final args1 = Map<String, dynamic>.from(calls[0].arguments as Map);
      expect(args1['title'], 'Hoshi to Hana');
      expect(args1['artist'], 'Sanshu Chuugaku Yuusha-bu');
      expect(args1['animeTitle'], 'Yuuki Yuuna wa Yuusha de Aru');

      final args2 = Map<String, dynamic>.from(calls[1].arguments as Map);
      expect(args2.containsKey('title'), isFalse);
      expect(args2.containsKey('artist'), isFalse);
      expect(args2.containsKey('animeTitle'), isFalse);
    });

    test('StudioRepository parses StudioDetailData, StudioMediaItem, pagination, and ToggleFavourite', () async {
      final client = _CapturingApiClient({
        'Studio': {
          'id': 418,
          'name': 'Studio Gokumi',
          'isAnimationStudio': true,
          'siteUrl': 'https://anilist.co/studio/418',
          'isFavourite': false,
          'favourites': 950,
          'media': {
            'pageInfo': {'total': 2, 'hasNextPage': true},
            'edges': [
              {
                'isMainStudio': true,
                'node': {
                  'id': 20800,
                  'type': 'ANIME',
                  'format': 'TV',
                  'averageScore': 78,
                  'title': {'romaji': 'Yuuki Yuuna wa Yuusha de Aru'},
                  'coverImage': {'large': 'https://img/yuyuyu.jpg'},
                  'mediaListEntry': {'status': 'COMPLETED', 'progress': 12, 'score': 9.0},
                },
              },
            ],
          },
        },
      });

      final repo = StudioRepository(client);
      final data = await repo.fetchStudioDetail(
        studioId: 418,
        page: 1,
        sort: StudioSortOption.scoreDesc,
        onList: true,
      );

      expect(client.lastVariables?['id'], 418);
      expect(client.lastVariables?['sort'], ['SCORE_DESC']);
      expect(client.lastVariables?['onList'], isTrue);
      expect(data.name, 'Studio Gokumi');
      expect(data.isAnimationStudio, isTrue);
      expect(data.hasNextPage, isTrue);
      expect(data.totalMedia, 2);
      expect(data.media.single.isMainStudio, isTrue);
      expect(data.media.single.media.title.preferred('ROMAJI'), 'Yuuki Yuuna wa Yuusha de Aru');
      expect(data.media.single.listStatus, 'COMPLETED');

      await repo.toggleFavourite(418);
      expect(client.lastQuery, contains('ToggleFavourite'));
      expect(client.lastVariables?['studioId'], 418);
    });

    testWidgets('StudioDetailScreen renders header, favorite sync, filters, pagination on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final favStore = FavouriteSyncStore();
      final fakeRepo = _FakeStudioRepository(
        page1Data: const StudioDetailData(
          id: 418,
          name: 'Studio Gokumi',
          isAnimationStudio: true,
          favourites: 100,
          hasNextPage: true,
          totalMedia: 2,
          media: [
            StudioMediaItem(
              isMainStudio: true,
              listStatus: 'COMPLETED',
              media: MediaSummary(
                id: 20800,
                type: 'ANIME',
                format: 'TV',
                averageScore: 78,
                seasonYear: 2014,
                title: MediaTitle(romaji: 'Yuuki Yuuna wa Yuusha de Aru'),
              ),
            ),
          ],
        ),
        page2Data: const StudioDetailData(
          id: 418,
          name: 'Studio Gokumi',
          isAnimationStudio: true,
          favourites: 100,
          hasNextPage: false,
          totalMedia: 2,
          media: [
            StudioMediaItem(
              isMainStudio: false,
              media: MediaSummary(
                id: 97769,
                type: 'ANIME',
                format: 'TV',
                averageScore: 81,
                seasonYear: 2017,
                title: MediaTitle(romaji: 'Yuuki Yuuna: Washio Sumi'),
              ),
            ),
          ],
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            studioRepositoryProvider.overrideWithValue(fakeRepo),
            favouriteSyncStoreProvider.overrideWithValue(favStore),
            authControllerProvider.overrideWith(
              (ref) => StaticAuthController(ref.watch(authRepositoryProvider)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StudioDetailScreen(studioId: 418, studioName: 'Studio Gokumi'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Studio Gokumi'), findsWidgets);
      expect(find.text('Animation Studio'), findsOneWidget);
      expect(find.text('MAIN'), findsOneWidget);
      expect(find.text('Yuuki Yuuna wa Yuusha de Aru'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('studio_favorite_button')));
      await tester.pumpAndSettle();
      expect(fakeRepo.toggleFavCalls, 1);
      expect(favStore.resolve(FavouriteKind.studio, 418, false), isTrue);

      final filterBarScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('studio_on_my_list_chip')),
        150,
        scrollable: filterBarScroll,
      );
      await tester.tap(find.byKey(const ValueKey('studio_on_my_list_chip')));
      await tester.pumpAndSettle();
      expect(fakeRepo.fetchCalls.last.onList, isTrue);

      final mainScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      await tester.scrollUntilVisible(
        find.text('Load More Titles'),
        120,
        scrollable: mainScroll,
      );
      await tester.tap(find.text('Load More Titles'));
      await tester.pumpAndSettle();
      expect(find.text('Yuuki Yuuna: Washio Sumi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaInfoGrid opens StudioDetailScreen when studio has ID and ignores null ID',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = _FakeStudioRepository(
        page1Data: const StudioDetailData(
          id: 418,
          name: 'Studio Gokumi',
          isAnimationStudio: true,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            studioRepositoryProvider.overrideWithValue(fakeRepo),
            authControllerProvider.overrideWith(
              (ref) => StaticGuestController(ref.watch(authRepositoryProvider)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: MediaInfoGrid(
                media: {
                  'type': 'ANIME',
                  'format': 'TV',
                  'status': 'FINISHED',
                  'studios': {
                    'edges': [
                      {
                        'isMain': true,
                        'node': {'id': 418, 'name': 'Studio Gokumi'},
                      },
                      {
                        'isMain': false,
                        'node': {'name': 'Unknown Producer'},
                      },
                    ],
                  },
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Unknown Producer'));
      await tester.pumpAndSettle();
      expect(find.byType(StudioDetailScreen), findsNothing);

      await tester.tap(find.text('Studio Gokumi'));
      await tester.pumpAndSettle();
      expect(find.byType(StudioDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('MediaListRepository custom list helpers handle Map, List, null, and deduplication', () {
      final names = MediaListRepository.extractCustomListNames([
        {'name': 'Watching', 'isCustomList': false, 'status': 'CURRENT'},
        {'name': 'Favorites', 'isCustomList': true, 'status': null},
        {'name': 'Favorites', 'isCustomList': true, 'status': null},
        {'name': '  ', 'isCustomList': true, 'status': null},
        {'name': 'Rewatch Queue', 'isCustomList': true, 'status': null},
      ]);
      expect(names, ['Favorites', 'Rewatch Queue']);

      expect(
        MediaListRepository.parseEntryCustomLists({'Favorites': true, 'Dropped': false}),
        {'Favorites'},
      );
      expect(
        MediaListRepository.parseEntryCustomLists(['Favorites', 'Comfort']),
        {'Favorites', 'Comfort'},
      );
      expect(
        MediaListRepository.parseEntryCustomLists([
          {'name': 'Favorites', 'enabled': true},
          {'name': 'Hidden', 'enabled': false},
        ]),
        {'Favorites'},
      );
      expect(MediaListRepository.parseEntryCustomLists(null), isEmpty);
    });

    testWidgets('MediaListScreen appends dynamic Custom List tabs without double-counting totals',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeCustomListsMediaListRepository([
        {
          'name': 'Watching',
          'isCustomList': false,
          'status': 'CURRENT',
          'entries': [
            {
              'id': 1,
              'status': 'CURRENT',
              'progress': 3,
              'media': {
                'id': 20800,
                'type': 'ANIME',
                'episodes': 12,
                'title': {'romaji': 'Yuuki Yuuna'},
              },
            },
          ],
        },
        {
          'name': 'Favorites',
          'isCustomList': true,
          'status': null,
          'entries': [
            {
              'id': 1,
              'status': 'CURRENT',
              'progress': 3,
              'media': {
                'id': 20800,
                'type': 'ANIME',
                'episodes': 12,
                'title': {'romaji': 'Yuuki Yuuna'},
              },
            },
          ],
        },
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mediaListRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              (ref) => StaticAuthController(ref.watch(authRepositoryProvider)),
            ),
            animeListControllerProvider.overrideWith(
              (ref) => MediaListController(repo, 123, 'ANIME'),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MediaListScreen(type: 'ANIME'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar badge shows 1 (NOT 2) because Favorites is a custom list.
      expect(find.text('1'), findsWidgets);
      final tabScroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Favorites'),
        180,
        scrollable: tabScroll,
      );
      await tester.drag(tabScroll, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(find.text('Favorites'), findsOneWidget);
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Yuuki Yuuna'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaEditorBottomSheet renders Custom Lists FilterChips and saves selection',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeCustomListsMediaListRepository([
        {
          'name': 'Favorites',
          'isCustomList': true,
          'entries': const [],
        },
        {
          'name': 'Rewatch Queue',
          'isCustomList': true,
          'entries': const [],
        },
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mediaListRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              (ref) => StaticAuthController(ref.watch(authRepositoryProvider)),
            ),
            animeListControllerProvider.overrideWith(
              (ref) => MediaListController(repo, 123, 'ANIME'),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: MediaEditorBottomSheet(
                mediaId: 20800,
                mediaType: 'ANIME',
                maxCount: 12,
                initialEntry: const {
                  'id': 1,
                  'status': 'CURRENT',
                  'progress': 3,
                  'customLists': {'Favorites': true, 'Rewatch Queue': false},
                },
                onSaved: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom Lists'), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);
      expect(find.text('Rewatch Queue'), findsOneWidget);

      await tester.ensureVisible(find.text('Rewatch Queue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rewatch Queue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.lastSavedCustomLists, ['Favorites', 'Rewatch Queue']);
      expect(tester.takeException(), isNull);
    });
  });
}
