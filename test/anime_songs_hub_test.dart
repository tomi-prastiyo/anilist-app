import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/anime_songs/data/anime_songs_repository.dart';
import 'package:anilist_app/features/anime_songs/presentation/anime_songs_screen.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_detail/data/theme_audio_service.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/features/profile/data/profile_repository.dart';
import 'package:anilist_app/features/profile/presentation/profile_screen.dart';
import 'package:anilist_app/shared/widgets/external_link_chip.dart';

import 'helpers/fake_repositories.dart';
class _FakeAnimeSongsRepository extends AnimeSongsRepository {
  final List<AnimeSongItem> myListSongs;
  final List<AnimeSongItem> myListSearchExtraSongs;
  final List<AnimeSongItem> trendingSongs;
  final List<AnimeSongItem> seasonalExploreSongs;
  final AnimeSongsSearchResult searchResult;
  final ({int id, String name, String? avatarUrl})? lookupResult;
  String? lastExploreQuery;
  String? lastMyListQuery;
  int exploreSearchCalls = 0;
  int myListSearchCalls = 0;
  int exploreFilterCalls = 0;
  final List<String> statusFiltersSeen = [];
  final List<AnimeSongSort> sortsSeen = [];
  final List<String?> seasonsSeen = [];
  final List<int?> yearsSeen = [];

  _FakeAnimeSongsRepository({
    required this.myListSongs,
    this.myListSearchExtraSongs = const [],
    required this.trendingSongs,
    this.seasonalExploreSongs = const [],
    required this.searchResult,
    this.lookupResult,
  }) : super(ApiClient(SecureStorageService()));

  @override
  Future<MyListSongsPage> fetchMyListSongs({
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AnimeSongSort sort = AnimeSongSort.defaultOrder,
    int limit = 30,
    List<int> priorityAnilistIds = const [],
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    statusFiltersSeen.add(statusFilter);
    sortsSeen.add(sort);
    seasonsSeen.add(seasonFilter);
    yearsSeen.add(yearFilter);
    final bySeason = AnimeSongsRepository.filterBySeasonAndYear(
      myListSongs,
      seasonFilter: seasonFilter,
      yearFilter: yearFilter,
    );
    final byAnisong = AnimeSongsRepository.applyAniSongFilter(bySeason, anisongFilter);
    final sorted = AnimeSongsRepository.sortSongs(byAnisong, sort);
    return MyListSongsPage(
      items: sorted,
      loadedAnimeCount: sorted.map((e) => e.anilistId).whereType<int>().toSet().length,
      totalAnimeCount: myListSongs.map((e) => e.anilistId).whereType<int>().toSet().length,
    );
  }

  @override
  Future<AnimeSongsSearchResult> searchMyListSongs({
    required String query,
    required List<Map<String, dynamic>> rawMediaLists,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    List<int> priorityAnilistIds = const [],
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    myListSearchCalls++;
    lastMyListQuery = query;
    final pool = [...myListSongs, ...myListSearchExtraSongs];
    final matched =
        pool.where((e) => e.matchesQuery(query, filter: anisongFilter)).toList();
    final filtered = AnimeSongsRepository.applyAniSongFilter(
      AnimeSongsRepository.filterBySeasonAndYear(
        matched,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
    );
    return AnimeSongsSearchResult(items: filtered);
  }

  @override
  Future<ExploreSongsPage> fetchTrendingExploreSongsPage({
    required String titleLanguage,
    int page = 1,
  }) async {
    return ExploreSongsPage(
      items: page == 1 ? trendingSongs : const [],
      currentPage: page,
      hasNextPage: false,
    );
  }

  @override
  Future<List<AnimeSongItem>> fetchTrendingExploreSongs({
    required String titleLanguage,
  }) async {
    return trendingSongs;
  }

  @override
  Future<ExploreSongsPage> fetchExploreSongsByFilterPage({
    required String titleLanguage,
    String? season,
    int? year,
    int page = 1,
  }) async {
    final items = await fetchExploreSongsByFilter(
      titleLanguage: titleLanguage,
      season: season,
      year: year,
    );
    return ExploreSongsPage(
      items: items,
      currentPage: page,
      hasNextPage: false,
    );
  }

  @override
  Future<List<AnimeSongItem>> fetchExploreSongsByFilter({
    required String titleLanguage,
    String? season,
    int? year,
  }) async {
    exploreFilterCalls++;
    seasonsSeen.add(season);
    yearsSeen.add(year);
    if (seasonalExploreSongs.isNotEmpty) {
      return AnimeSongsRepository.filterBySeasonAndYear(
        seasonalExploreSongs,
        seasonFilter: season,
        yearFilter: year,
      );
    }
    return AnimeSongsRepository.filterBySeasonAndYear(
      trendingSongs,
      seasonFilter: season,
      yearFilter: year,
    );
  }

  @override
  Future<AnimeSongsSearchResult> searchExploreSongs({
    required String query,
    required String titleLanguage,
    AnimeSongCategory category = AnimeSongCategory.all,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
    String? seasonFilter,
    int? yearFilter,
  }) async {
    exploreSearchCalls++;
    lastExploreQuery = query;
    final catFiltered = category == AnimeSongCategory.all
        ? searchResult.items
        : searchResult.items.where((e) => e.category == category).toList();
    final filtered = AnimeSongsRepository.applyAniSongFilter(
      AnimeSongsRepository.filterBySeasonAndYear(
        catFiltered,
        seasonFilter: seasonFilter,
        yearFilter: yearFilter,
      ),
      anisongFilter,
    );
    return AnimeSongsSearchResult(
      items: filtered,
      isRankedTimeFallback: searchResult.isRankedTimeFallback,
    );
  }

  @override
  Future<({int id, String name, String? avatarUrl})?> lookupUserByName(
    String username,
  ) async {
    return lookupResult;
  }
}

void main() {
  group('Anime Songs Hub Tests', () {
    test('parseRawSongs classifies OP/ED/Insert, strips dubs, dedups, and matches query across anime/song/artist', () {
      final parsed = AnimeSongsRepository.parseRawSongs([
        {
          'linked_ids': {'anilist': 154587},
          'animeENName': 'Frieren: Beyond Journey\'s End',
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Opening 1',
          'songName': 'Yuusha',
          'songArtist': 'YOASOBI',
          'isDub': false,
          'audio': 'acloki.mp3',
          'HQ': 'ypdy3a.webm',
        },
        {
          'linked_ids': {'anilist': 154587},
          'animeENName': 'Frieren: Beyond Journey\'s End',
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Opening 1',
          'songName': 'Yuusha',
          'songArtist': 'YOASOBI',
          'isDub': false,
          'audio': 'acloki.mp3',
        },
        {
          'linked_ids': {'anilist': 154587},
          'animeENName': 'Frieren',
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Opening 1',
          'songName': 'Yuusha (Dub)',
          'songArtist': 'Dub Artist',
          'isDub': true,
          'audio': 'dub.mp3',
        },
        {
          'linked_ids': {'anilist': 154587},
          'animeENName': 'Frieren: Beyond Journey\'s End',
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Ending 1',
          'songName': 'Anytime Anywhere',
          'songArtist': 'milet',
          'isDub': false,
          'audio': 'ed.mp3',
        },
        {
          'linked_ids': {'anilist': 20517},
          'animeJPName': 'Yuuki Yuuna wa Yuusha de Aru',
          'songType': 'Insert Song',
          'songName': 'Yuugao',
          'songArtist': 'Emi Evans',
          'isDub': false,
          'MQ': 'yuugao.webm',
        },
      ], titleLanguage: 'ROMAJI');

      expect(parsed.length, 3);
      expect(parsed[0].category, AnimeSongCategory.opening);
      expect(parsed[0].shortBadge, 'OP 1');
      expect(parsed[0].animeTitle, 'Sousou no Frieren');
      expect(parsed[0].matchesQuery('yoasobi'), isTrue);
      expect(parsed[0].matchesQuery('frieren'), isTrue);
      expect(parsed[0].matchesQuery('yuusha'), isTrue);
      expect(parsed[1].category, AnimeSongCategory.ending);
      expect(parsed[2].category, AnimeSongCategory.insert);
      expect(parsed[2].hasAudio, isFalse);
      expect(parsed[2].hasVideo, isTrue);

      final edOnly = AnimeSongsRepository.parseRawSongs([
        {
          'linked_ids': {'anilist': 154587},
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Opening 1',
          'songName': 'Yuusha',
          'songArtist': 'YOASOBI',
          'audio': 'acloki.mp3',
        },
        {
          'linked_ids': {'anilist': 154587},
          'animeJPName': 'Sousou no Frieren',
          'songType': 'Ending 1',
          'songName': 'Anytime Anywhere',
          'songArtist': 'milet',
          'audio': 'ed.mp3',
        },
      ], filterCategory: AnimeSongCategory.ending);
      expect(edOnly.length, 1);
      expect(edOnly.first.songName, 'Anytime Anywhere');
    });

    testWidgets('AnimeSongsScreen supports My List search/filters, Sticky Mini-Player auto-next, Explore ranked-time search & redirect menu', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final mediaRepo = FakeShelfAnimeRepository();
      final listController = MediaListController(mediaRepo, 123, 'ANIME');

      const mySongs = [
        AnimeSongItem(
          trackId: 'songs:20517:OP 1:Hoshi to Hana:Sanshuu Chuugaku Yuusha-bu',
          anilistId: 20517,
          animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
          animeJpName: 'Yuuki Yuuna wa Yuusha de Aru',
          animeEnName: 'Yuki Yuna is a Hero',
          listStatus: 'REPEATING',
          songType: 'Opening 1',
          shortBadge: 'OP 1',
          category: AnimeSongCategory.opening,
          songName: 'Hoshi to Hana',
          artist: 'Sanshuu Chuugaku Yuusha-bu',
          songLengthSeconds: 89,
          audioUrls: ['https://eudist.animemusicquiz.com/op1.mp3'],
          videoUrls: ['https://eudist.animemusicquiz.com/op1.webm'],
        ),
        AnimeSongItem(
          trackId: 'songs:20517:ED 1:Aurora Days:Sanshuu Chuugaku Yuusha-bu',
          anilistId: 20517,
          animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
          animeJpName: 'Yuuki Yuuna wa Yuusha de Aru',
          animeEnName: 'Yuki Yuna is a Hero',
          listStatus: 'REPEATING',
          songType: 'Ending 1',
          shortBadge: 'ED 1',
          category: AnimeSongCategory.ending,
          songName: 'Aurora Days',
          artist: 'Sanshuu Chuugaku Yuusha-bu',
          songLengthSeconds: 90,
          audioUrls: ['https://eudist.animemusicquiz.com/ed1.mp3'],
          videoUrls: [],
        ),
        AnimeSongItem(
          trackId: 'songs:154587:OP 1:Yuusha:YOASOBI',
          anilistId: 154587,
          animeTitle: 'Sousou no Frieren',
          animeJpName: 'Sousou no Frieren',
          animeEnName: 'Frieren: Beyond Journey\'s End',
          listStatus: 'CURRENT',
          songType: 'Opening 1',
          shortBadge: 'OP 1',
          category: AnimeSongCategory.opening,
          songName: 'Yuusha',
          artist: 'YOASOBI',
          songLengthSeconds: 89,
          audioUrls: ['https://eudist.animemusicquiz.com/yuusha.mp3'],
          videoUrls: ['https://eudist.animemusicquiz.com/yuusha.webm'],
        ),
      ];

      const exploreSongs = [
        AnimeSongItem(
          trackId: 'songs:16498:OP 1:Guren no Yumiya:Linked Horizon',
          anilistId: 16498,
          animeTitle: 'Shingeki no Kyojin',
          animeJpName: 'Shingeki no Kyojin',
          animeEnName: 'Attack on Titan',
          songType: 'Opening 1',
          shortBadge: 'OP 1',
          category: AnimeSongCategory.opening,
          songName: 'Guren no Yumiya',
          artist: 'Linked Horizon',
          songLengthSeconds: 90,
          audioUrls: ['https://eudist.animemusicquiz.com/guren.mp3'],
          videoUrls: ['https://eudist.animemusicquiz.com/guren.webm'],
        ),
      ];

      final fakeSongsRepo = _FakeAnimeSongsRepository(
        myListSongs: mySongs,
        trendingSongs: exploreSongs,
        searchResult: const AnimeSongsSearchResult(
          items: exploreSongs,
          isRankedTimeFallback: true,
        ),
      );

      final List<MethodCall> methodCalls = [];
      const channel = MethodChannel('com.tomiprastiyo.mankai/theme_audio');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        methodCalls.add(call);
        if (call.method == 'play') {
          final args = Map<String, dynamic>.from(call.arguments as Map);
          ThemeAudioService.instance.state.value = ThemeAudioState(
            trackId: args['trackId'] as String?,
            status: ThemeAudioStatus.playing,
          );
        } else if (call.method == 'pause') {
          final cur = ThemeAudioService.instance.state.value;
          ThemeAudioService.instance.state.value = ThemeAudioState(
            trackId: cur.trackId,
            status: ThemeAudioStatus.paused,
          );
        } else if (call.method == 'stop') {
          ThemeAudioService.instance.state.value = const ThemeAudioState();
        }
        return true;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        ThemeAudioService.instance.state.value = const ThemeAudioState();
      });

      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            animeListControllerProvider.overrideWith((ref) => listController),
            animeSongsRepositoryProvider.overrideWithValue(fakeSongsRepo),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const AnimeSongsScreen(initialTab: 0),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.text('Aurora Days'), findsOneWidget);
      expect(find.text('Yuusha'), findsOneWidget);

      // Start playing all visible tracks -> sticky mini-player appears with 1/3
      await tester.tap(find.text('Play All'));
      await tester.pump();
      expect(find.text('1/3'), findsOneWidget);

      // Tap Next track -> 2/3
      await tester.tap(find.byTooltip('Next track'));
      await tester.pump();
      expect(find.text('2/3'), findsOneWidget);

      // Simulate native track completed -> auto-advance to 3/3
      const codec = StandardMethodCodec();
      await messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onStateChanged', {
            'trackId': mySongs[1].trackId,
            'status': 'completed',
          }),
        ),
        (_) {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('3/3'), findsOneWidget);

      // Pause mini-player
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(methodCalls.any((c) => c.method == 'pause'), isTrue);

      // Filter My List by ED category & search text
      await tester.tap(find.text('ED'));
      await tester.pump();
      expect(find.text('Aurora Days'), findsOneWidget);
      expect(find.text('Hoshi to Hana'), findsNothing);

      // Reset category filter to All, then switch to Explore tab and search
      await tester.tap(find.text('All'));
      await tester.pump();
      await tester.tap(find.text('Explore'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Guren no Yumiya'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Attack on Titan');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();

      expect(fakeSongsRepo.lastExploreQuery, 'Attack on Titan');
      expect(find.text('AMQ ranked time active — searching by anime title'), findsOneWidget);

      // Open redirect/options menu and check options
      await tester.tap(find.byTooltip('Open link & options').first);
      await tester.pumpAndSettle();
      expect(find.text('Open Audio Link'), findsOneWidget);
      expect(find.text('Open Video Link'), findsOneWidget);
      expect(find.text('Open Anime Detail'), findsOneWidget);
      expect(find.text('Copy Track Info'), findsOneWidget);

      // Dismiss popup menu, verify OP filter in Explore filters locally (no duplicate API call)
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      final callsBeforeChip = fakeSongsRepo.exploreSearchCalls;
      await tester.tap(find.text('OP'));
      await tester.pump();
      expect(fakeSongsRepo.exploreSearchCalls, callsBeforeChip);
      expect(find.text('Guren no Yumiya'), findsOneWidget);

      // Switch back to My List and tap Completed status chip -> passes statusFilter COMPLETED
      await tester.tap(find.text('My List'));
      await tester.pump();
      await tester.tap(find.text('All'));
      await tester.pump();
      await tester.drag(
        find.byType(ListView).first,
        const Offset(-280, 0),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.text('Completed'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Completed'));
      await tester.pump();
      expect(fakeSongsRepo.statusFiltersSeen, contains('COMPLETED'));
    });

    test('extractAnimeMetasForStatus isolates COMPLETED entries beyond initial CURRENT page', () {
      final repo = AnimeSongsRepository(ApiClient(SecureStorageService()));
      final rawLists = [
        {
          'status': 'CURRENT',
          'entries': [
            for (int i = 1; i <= 40; i++)
              {
                'status': 'CURRENT',
                'media': {
                  'id': i,
                  'title': {'romaji': 'Watching $i'},
                },
              },
          ],
        },
        {
          'status': 'COMPLETED',
          'entries': [
            {
              'status': 'COMPLETED',
              'media': {
                'id': 999,
                'title': {'romaji': 'Completed Gem'},
              },
            },
          ],
        },
      ];

      final completed = repo.extractAnimeMetasForStatus(rawLists, 'ROMAJI', 'COMPLETED');
      expect(completed.length, 1);
      expect(completed.first.anilistId, 999);
      expect(completed.first.preferredTitle, 'Completed Gem');
    });

    testWidgets('ExternalLinkChip displays branded glyphs & language tags cleanly without overflow', (tester) async {
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  ExternalLinkChip(
                    site: 'AniList',
                    url: 'https://anilist.co/anime/154587',
                    colorHex: '#02A9FF',
                    type: 'INFO',
                  ),
                  ExternalLinkChip(
                    site: 'MyAnimeList',
                    url: 'https://myanimelist.net/anime/52991',
                    colorHex: '#2E51A2',
                    type: 'INFO',
                  ),
                  ExternalLinkChip(
                    site: 'Official Site',
                    url: 'https://frieren-anime.jp/',
                    type: 'INFO',
                    language: 'Japanese',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('MAL'), findsOneWidget);
      expect(find.text('AniList'), findsOneWidget);
      expect(find.text('MyAnimeList'), findsOneWidget);
      expect(find.text('Official Site'), findsOneWidget);
      expect(find.text('JP'), findsOneWidget);
      expect(find.byIcon(Icons.language_rounded), findsOneWidget);
    });

    testWidgets('ProfileScreen exposes Edit Avatar & Edit Banner only on own authenticated profile', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeProfileRepo = FakeProfileMediaTestRepository();
      final fakeMediaRepo = FakeShelfAnimeRepository();
      final animeController = MediaListController(fakeMediaRepo, 123, 'ANIME');
      final mangaController = MediaListController(fakeMediaRepo, 123, 'MANGA');

      tester.view.physicalSize = const Size(1440, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Own authenticated profile
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            mangaListControllerProvider.overrideWith((ref) => mangaController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const ProfileScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Edit Banner'), findsOneWidget);
      expect(find.bySemanticsLabel('Edit Avatar'), findsOneWidget);

      // Foreign user profile must NOT expose Edit Banner / Edit Avatar
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            mangaListControllerProvider.overrideWith((ref) => mangaController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const ProfileScreen(userId: 999, userName: 'FriendUser'),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Edit Banner'), findsNothing);
      expect(find.bySemanticsLabel('Edit Avatar'), findsNothing);
      expect(find.text("FriendUser's Anime Songs"), findsOneWidget);
    });

    testWidgets('Pushed own ProfileScreen separates Back button and Edit Banner without overlap', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeProfileRepo = FakeProfileMediaTestRepository();
      final fakeMediaRepo = FakeShelfAnimeRepository();
      final animeController = MediaListController(fakeMediaRepo, 123, 'ANIME');
      final mangaController = MediaListController(fakeMediaRepo, 123, 'MANGA');

      tester.view.physicalSize = const Size(1440, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            mangaListControllerProvider.overrideWith((ref) => mangaController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: const Text('Open Profile'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Profile'));
      await tester.pumpAndSettle();

      final backFinder = find.byIcon(Icons.arrow_back_rounded);
      final editBannerFinder = find.text('Edit Banner');
      expect(backFinder, findsOneWidget);
      expect(editBannerFinder, findsOneWidget);
      expect(
        tester.getRect(backFinder).overlaps(tester.getRect(editBannerFinder)),
        isFalse,
      );
    });

    test('parseAnimeVintage, filterBySeasonAndYear, sortSongs, and seasonal extractAnimeMetasForStatus', () {
      expect(AnimeSongsRepository.parseAnimeVintage('Fall 2023'), ('FALL', 2023));
      expect(AnimeSongsRepository.parseAnimeVintage('Autumn 2022'), ('FALL', 2022));
      expect(AnimeSongsRepository.parseAnimeVintage('Winter 2021'), ('WINTER', 2021));
      expect(AnimeSongsRepository.parseAnimeVintage(null), (null, null));

      const s1 = AnimeSongItem(
        trackId: 't1',
        anilistId: 1,
        animeTitle: 'Bocchi the Rock!',
        animeJpName: 'Bocchi the Rock!',
        animeEnName: 'Bocchi the Rock!',
        season: 'FALL',
        seasonYear: 2022,
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Seishun Complex',
        artist: 'Kessoku Band',
        audioUrls: ['https://example.com/1.mp3'],
        videoUrls: [],
      );
      const s2 = AnimeSongItem(
        trackId: 't2',
        anilistId: 2,
        animeTitle: 'Frieren',
        animeJpName: 'Sousou no Frieren',
        animeEnName: 'Frieren',
        season: 'FALL',
        seasonYear: 2023,
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Yuusha',
        artist: 'YOASOBI',
        audioUrls: ['https://example.com/2.mp3'],
        videoUrls: [],
      );
      const sNoYear = AnimeSongItem(
        trackId: 't3',
        anilistId: 3,
        animeTitle: 'Unknown Era OVA',
        animeJpName: 'Unknown Era OVA',
        animeEnName: 'Unknown Era OVA',
        season: null,
        seasonYear: null,
        songType: 'Ending 1',
        shortBadge: 'ED 1',
        category: AnimeSongCategory.ending,
        songName: 'Mystery Track',
        artist: 'Unknown',
        audioUrls: ['https://example.com/3.mp3'],
        videoUrls: [],
      );

      final fall2023 = AnimeSongsRepository.filterBySeasonAndYear(
        [s1, s2, sNoYear],
        seasonFilter: 'FALL',
        yearFilter: 2023,
      );
      expect(fall2023.map((e) => e.trackId).toList(), ['t2']);

      final desc = AnimeSongsRepository.sortSongs(
        [s1, sNoYear, s2],
        AnimeSongSort.seasonYearDesc,
      );
      expect(desc.map((e) => e.trackId).toList(), ['t2', 't1', 't3']);

      final asc = AnimeSongsRepository.sortSongs(
        [s2, sNoYear, s1],
        AnimeSongSort.seasonYearAsc,
      );
      expect(asc.map((e) => e.trackId).toList(), ['t1', 't2', 't3']);

      final repo = AnimeSongsRepository(ApiClient(SecureStorageService()));
      final rawLists = [
        {
          'status': 'CURRENT',
          'entries': [
            {
              'status': 'CURRENT',
              'media': {
                'id': 10,
                'title': {'romaji': 'Spring Show'},
                'season': 'SPRING',
                'seasonYear': 2024,
              },
            },
            {
              'status': 'CURRENT',
              'media': {
                'id': 11,
                'title': {'romaji': 'Fall Show'},
                'season': 'FALL',
                'seasonYear': 2023,
              },
            },
          ],
        },
      ];
      final scoped = repo.extractAnimeMetasForStatus(
        rawLists,
        'ROMAJI',
        'ALL',
        seasonFilter: 'FALL',
        yearFilter: 2023,
      );
      expect(scoped.length, 1);
      expect(scoped.first.anilistId, 11);
    });

    testWidgets('AnimeSongsScreen supports My List artist search, Filter & Sort sheet, and another account list', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const myTrack = AnimeSongItem(
        trackId: 'my1',
        anilistId: 101,
        animeTitle: 'Yuuki Yuuna',
        animeJpName: 'Yuuki Yuuna',
        animeEnName: 'Yuki Yuna',
        season: 'FALL',
        seasonYear: 2014,
        listStatus: 'CURRENT',
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Hoshi to Hana',
        artist: 'Sanshuu Chuugaku Yuusha-bu',
        audioUrls: ['https://example.com/hoshi.mp3'],
        videoUrls: [],
      );
      const hiddenArtistTrack = AnimeSongItem(
        trackId: 'my2',
        anilistId: 202,
        animeTitle: 'Oshi no Ko',
        animeJpName: 'Oshi no Ko',
        animeEnName: 'Oshi no Ko',
        season: 'SPRING',
        seasonYear: 2023,
        listStatus: 'COMPLETED',
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Idol',
        artist: 'YOASOBI',
        audioUrls: ['https://example.com/idol.mp3'],
        videoUrls: [],
      );

      final fakeSongsRepo = _FakeAnimeSongsRepository(
        myListSongs: const [myTrack],
        myListSearchExtraSongs: const [hiddenArtistTrack],
        trendingSongs: const [],
        seasonalExploreSongs: const [myTrack, hiddenArtistTrack],
        searchResult: const AnimeSongsSearchResult(items: []),
        lookupResult: const (id: 999, name: 'FriendUser', avatarUrl: null),
      );
      final fakeMediaRepo = FakeShelfAnimeRepository();
      final animeController = MediaListController(fakeMediaRepo, 123, 'ANIME');

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            animeSongsRepositoryProvider.overrideWithValue(fakeSongsRepo),
            mediaListRepositoryProvider.overrideWithValue(fakeMediaRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const AnimeSongsScreen(initialTab: 0),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Hoshi to Hana'), findsOneWidget);

      // Search by artist on My List -> finds hidden track beyond loaded 30-entry slice
      await tester.enterText(find.byType(TextField), 'YOASOBI');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(fakeSongsRepo.lastMyListQuery, 'YOASOBI');
      expect(find.text('Idol'), findsOneWidget);

      // Clear search & open Filter & Sort sheet
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pump();
      await tester.tap(find.byTooltip('Filter & Sort'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Season & Year (Newest)'));
      await tester.pump();
      await tester.tap(find.text('Fall'));
      await tester.pump();
      await tester.tap(find.text('Apply Filter & Sort'));
      await tester.pumpAndSettle();

      expect(fakeSongsRepo.sortsSeen, contains(AnimeSongSort.seasonYearDesc));
      expect(fakeSongsRepo.seasonsSeen, contains('FALL'));
      expect(find.text('Sort: Newest'), findsOneWidget);
      expect(find.text('Fall'), findsOneWidget);

      // Switching to Explore while Fall filter is active triggers seasonal Explore query
      await tester.tap(find.text('Explore'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(fakeSongsRepo.exploreFilterCalls, greaterThan(0));
      expect(find.text('Popular Fall Songs'), findsOneWidget);
      await tester.tap(find.text('My List'));
      await tester.pump();

      // Switch to another user's account via lookup dialog
      await tester.tap(find.byTooltip('Browse another account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'FriendUser');
      await tester.tap(find.text('View Songs'));
      await tester.pumpAndSettle();

      expect(find.text("FriendUser's Songs"), findsOneWidget);
      expect(find.text("Viewing FriendUser's Anime List"), findsOneWidget);
      expect(find.text('Back to My List'), findsOneWidget);
    });

    test('AniSongDB metadata parsing, filter payload builder & filtering/sorting work accurately', () {
      final rawRows = [
        {
          'linked_ids': {'anilist': 10},
          'animeJPName': 'Nanoha',
          'animeENName': 'Magical Girl Lyrical Nanoha',
          'animeVintage': 'Fall 2004',
          'animeType': 'TV',
          'songType': 'Opening 1',
          'songName': 'innocent starter',
          'songArtist': 'Nana Mizuki',
          'songComposer': 'Tsutomu Ohira',
          'songArranger': 'Tsutomu Ohira',
          'songCategory': 'Standard',
          'songDifficulty': 44.0,
          'songLength': 104,
          'isDub': false,
          'isRebroadcast': false,
          'audio': 'a.mp3',
        },
        {
          'linked_ids': {'anilist': 11},
          'animeJPName': 'Nanoha Movie',
          'animeENName': 'Nanoha Movie 1st',
          'animeVintage': 'Winter 2010',
          'animeType': 'Movie',
          'songType': 'Insert Song',
          'songName': 'Phantom Minds (Inst)',
          'songArtist': 'Instrumental',
          'songComposer': 'Noriyasu Agematsu',
          'songCategory': 'Instrumental',
          'songDifficulty': 18.0,
          'songLength': 90,
          'isDub': true,
          'isRebroadcast': false,
          'audio': 'b.mp3',
        },
      ];

      const defaultFilter = AniSongDbFilter();
      expect(defaultFilter.includeNormal, isTrue);
      expect(defaultFilter.includeRebroadcast, isTrue);
      expect(defaultFilter.includeDub, isTrue);
      expect(defaultFilter.ignoreDuplicate, isFalse);
      expect(defaultFilter.partialMatch, isTrue);
      expect(defaultFilter.matchCase, isFalse);
      expect(defaultFilter.hasNonDefaultFilters, isFalse);
      expect(defaultFilter.activeBroadcasts, ['normal', 'rebroadcast', 'dub']);
      expect(
        const AniSongDbFilter(includeDub: false).hasNonDefaultFilters,
        isTrue,
      );
      expect(
        const AniSongDbFilter(ignoreDuplicate: true).hasNonDefaultFilters,
        isTrue,
      );

      final defaultParsed = AnimeSongsRepository.parseRawSongs(rawRows);
      expect(defaultParsed.length, 1);
      expect(defaultParsed.first.composer, 'Tsutomu Ohira');
      expect(defaultParsed.first.animeType, 'TV');
      expect(defaultParsed.first.difficulty, 44.0);

      final withDub = AnimeSongsRepository.parseRawSongs(rawRows, includeDub: true);
      expect(withDub.length, 2);

      const filter = AniSongDbFilter(
        includeDub: true,
        includeNormal: false,
        includeRebroadcast: false,
        songCategories: {'instrumental'},
        animeTypes: {'movie'},
        minDifficulty: 10,
        maxDifficulty: 30,
        minLengthSec: 60,
        maxLengthSec: 120,
        mediaFilter: 'audio',
      );
      final filtered = AnimeSongsRepository.applyAniSongFilter(withDub, filter);
      expect(filtered.length, 1);
      expect(filtered.first.songName, 'Phantom Minds (Inst)');

      final payload = AnimeSongsRepository.buildAniSongDbFiltersPayload(
        filter,
        category: AnimeSongCategory.insert,
        seasonFilter: 'WINTER',
        yearFilter: 2010,
      );
      expect(payload['song_types'], ['insert']);
      expect(payload['broadcasts'], ['dub']);
      expect(payload['song_categories'], ['instrumental']);
      expect(payload['anime_types'], ['movie']);
      expect(payload['season'], {'start': 'Winter 2010', 'end': 'Winter 2010'});
      expect(payload['difficulty'], {'start': 10, 'end': 30, 'include_no_difficulty': false});
      expect(payload['song_length'], {'start': 60, 'end': 120, 'include_no_length': false});
      expect(payload['media_links'], {'require_any': ['audio']});

      final hardestFirst = AnimeSongsRepository.sortSongs(withDub, AnimeSongSort.difficultyAsc);
      expect(hardestFirst.first.songName, 'Phantom Minds (Inst)');
      final easiestFirst = AnimeSongsRepository.sortSongs(withDub, AnimeSongSort.difficultyDesc);
      expect(easiestFirst.first.songName, 'innocent starter');
    });

    testWidgets('AnimeSongsScreen exposes full AniSongDB filters & renders chips cleanly on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const trackTv = AnimeSongItem(
        trackId: 'tv1',
        anilistId: 101,
        animeTitle: 'Yuuki Yuuna',
        animeJpName: 'Yuuki Yuuna',
        animeEnName: 'Yuki Yuna',
        season: 'FALL',
        seasonYear: 2014,
        listStatus: 'CURRENT',
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Hoshi to Hana',
        artist: 'Yuusha-bu',
        composer: 'Keiichi Okabe',
        songCategory: 'Standard',
        animeType: 'TV',
        difficulty: 62,
        songLengthSeconds: 89,
        audioUrls: ['https://example.com/hoshi.mp3'],
        videoUrls: [],
      );
      const trackMovieInst = AnimeSongItem(
        trackId: 'mov1',
        anilistId: 202,
        animeTitle: 'Nanoha Movie',
        animeJpName: 'Nanoha Movie',
        animeEnName: 'Nanoha Movie',
        season: 'WINTER',
        seasonYear: 2010,
        listStatus: 'COMPLETED',
        songType: 'Insert Song',
        shortBadge: 'IN',
        category: AnimeSongCategory.insert,
        songName: 'Starlight Symphony',
        artist: 'Orchestra',
        composer: 'Hiroyuki Sawano',
        songCategory: 'Instrumental',
        animeType: 'Movie',
        difficulty: 25,
        songLengthSeconds: 110,
        audioUrls: ['https://example.com/symphony.mp3'],
        videoUrls: [],
      );

      final fakeSongsRepo = _FakeAnimeSongsRepository(
        myListSongs: const [trackTv, trackMovieInst],
        trendingSongs: const [],
        searchResult: const AnimeSongsSearchResult(items: []),
      );
      final fakeMediaRepo = FakeShelfAnimeRepository();
      final animeController = MediaListController(fakeMediaRepo, 123, 'ANIME');

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            animeSongsRepositoryProvider.overrideWithValue(fakeSongsRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const AnimeSongsScreen(initialTab: 0),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.text('Starlight Symphony'), findsOneWidget);

      await tester.tap(find.byTooltip('Filter & Sort'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('Search In'), findsOneWidget);
      expect(find.text('Broadcast'), findsOneWidget);
      expect(find.text('Song Category'), findsOneWidget);
      expect(find.text('Anime Type'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Instrumental'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Instrumental'));
      await tester.pump();

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Movie'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Movie'));
      await tester.pump();

      await tester.tap(find.text('Apply Filter & Sort'));
      await tester.pumpAndSettle();

      expect(find.text('Cat: Instrumental'), findsOneWidget);
      expect(find.text('Type: MOVIE'), findsOneWidget);
      expect(find.text('Starlight Symphony'), findsOneWidget);
      expect(find.text('Hoshi to Hana'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
