import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/madoka_assets.dart';
import 'package:anilist_app/core/constants/pripri_assets.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/anime_songs/data/anime_songs_repository.dart';
import 'package:anilist_app/features/anime_songs/presentation/anime_songs_screen.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/mal_addon/data/mal_api_client.dart';
import 'package:anilist_app/features/mal_addon/data/mal_models.dart';
import 'package:anilist_app/features/mal_addon/presentation/widgets/mal_entry_editor_sheet.dart';
import 'package:anilist_app/features/media_editor/presentation/media_editor_bottom_sheet.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
import 'package:anilist_app/features/wrapped/presentation/wrapped_screen.dart';

class _RegGuestAuthController extends AuthController {
  _RegGuestAuthController(super.repo) {
    state = GuestMode();
  }

  @override
  Future<void> checkAuth() async {
    state = GuestMode();
  }
}

class _FakeMalApiClient extends MalApiClient {
  final List<MalListEntry> publicEntries;

  _FakeMalApiClient(this.publicEntries) : super(SecureStorageService());

  @override
  Future<List<MalListEntry>> fetchPublicUserMediaList({
    required String username,
    required bool isManga,
    int maxPages = 10,
  }) async {
    return publicEntries;
  }
}

class _FakeMalSongsRepository extends AnimeSongsRepository {
  final List<AnimeSongItem> malSongs;

  _FakeMalSongsRepository(this.malSongs)
      : super(ApiClient(SecureStorageService()));

  @override
  Future<MyListSongsPage> fetchMalUserSongsPage({
    required List<MalListEntry> malEntries,
    required String titleLanguage,
    String statusFilter = 'ALL',
    String? seasonFilter,
    int? yearFilter,
    AnimeSongSort sort = AnimeSongSort.defaultOrder,
    int limit = 30,
    AniSongDbFilter anisongFilter = const AniSongDbFilter(),
  }) async {
    return MyListSongsPage(
      items: malSongs,
      loadedAnimeCount: malEntries.length,
      totalAnimeCount: malEntries.length,
    );
  }
}

class _FakeWrappedRepo extends WrappedRepository {
  final WrappedRawData raw;

  _FakeWrappedRepo(this.raw) : super(ApiClient(SecureStorageService()));

  @override
  bool hasActivitiesForYear(int userId, int year) => true;

  @override
  bool hasAllTimeActivitiesLoaded(int userId) => true;

  @override
  Future<WrappedRawData> fetchWrappedData({
    required int userId,
    String? fallbackUserName,
    String? fallbackAvatarUrl,
    String? fallbackBannerUrl,
    bool forceRefresh = false,
  }) async =>
      raw;
}

void main() {
  group('User Fixes Regression Tests', () {
    testWidgets(
      'MediaEditorBottomSheet numeric input updates Manga Chapters 46, Volumes, and Anime Episodes without TextEditingController dispose errors',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        // 1. Manga Light Novel style (unknown total chapters/volumes -> '?')
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authControllerProvider.overrideWith(
                (ref) => _RegGuestAuthController(ref.watch(authRepositoryProvider)),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: Scaffold(
                body: MediaEditorBottomSheet(
                  mediaId: 911,
                  mediaType: 'MANGA',
                  maxCount: null,
                  maxVolumes: null,
                  initialEntry: const {
                    'id': 77,
                    'status': 'CURRENT',
                    'progress': 12,
                    'progressVolumes': 3,
                    'repeat': 0,
                  },
                  onSaved: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Tap Chapters "12 / ?", type 46, tap Apply, and pumpAndSettle across exit animation
        await tester.tap(find.text('12 / ?'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, '46');
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('46 / ?'), findsOneWidget);

        // Tap Volumes "3 / ?", type 9, tap Apply, and pumpAndSettle across exit animation
        await tester.tap(find.text('3 / ?'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, '9');
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('9 / ?'), findsOneWidget);

        // 2. Anime Episodes
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authControllerProvider.overrideWith(
                (ref) => _RegGuestAuthController(ref.watch(authRepositoryProvider)),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: Scaffold(
                body: MediaEditorBottomSheet(
                  key: const ValueKey('anime_reg'),
                  mediaId: 912,
                  mediaType: 'ANIME',
                  maxCount: 12,
                  initialEntry: const {
                    'id': 78,
                    'status': 'CURRENT',
                    'progress': 5,
                    'repeat': 0,
                  },
                  onSaved: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('5 / 12'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, '9');
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('9 / 12'), findsOneWidget);
      },
    );

    testWidgets(
      'MalEntryEditorBottomSheet numeric input closes cleanly without TextEditingController dispose errors',
      (tester) async {
        const entry = MalListEntry(
          malId: 94357,
          isManga: true,
          title: 'Youkoso Jitsuryoku Shijou Shugi no Kyoushitsu e',
          listStatus: 'reading',
          progress: 12,
          progressVolumes: 2,
          score: 9,
          repeat: 0,
        );

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: MalEntryEditorBottomSheet(entry: entry),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('12'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, '46');
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('46'), findsOneWidget);
      },
    );

    test(
      'AnimeSongsRepository.parseRawSongs resolves MAL meta & malCoverFallback even when row has anilistId',
      () {
        const rawRows = [
          {
            'animeENName': 'Gensou Mangekyou',
            'animeJPName': 'Gensou Mangekyou',
            'songType': 'Opening 1',
            'songName': 'Colors',
            'songArtist': 'senya',
            'audio': 'a.mp3',
            'HQ': 'b.webm',
            'linked_ids': {
              'anilist': 999999,
              'myanimelist': 17741,
            },
          },
          {
            'animeENName': 'Pure MAL Track',
            'animeJPName': 'Pure MAL Track',
            'songType': 'Ending 1',
            'songName': 'Moon',
            'songArtist': 'Artist',
            'audio': 'c.mp3',
            'HQ': '',
            'MQ': '',
            'linked_ids': {
              'anilist': null,
              'myanimelist': 55555,
            },
          },
        ];

        final items = AnimeSongsRepository.parseRawSongs(
          rawRows,
          metaByMalId: const {
            17741: AnimeListMeta(
              anilistId: 0,
              preferredTitle: 'Gensou Mangekyou MAL',
              coverUrl: 'https://cdn.myanimelist.net/images/anime/17741.jpg',
              listStatus: 'COMPLETED',
            ),
          },
          malCoverFallback: const {
            55555: 'https://cdn.myanimelist.net/images/anime/55555.jpg',
          },
        );

        expect(items.length, 2);
        expect(items[0].animeTitle, 'Gensou Mangekyou MAL');
        expect(items[0].coverUrl, 'https://cdn.myanimelist.net/images/anime/17741.jpg');
        expect(items[0].listStatus, 'COMPLETED');
        expect(items[1].coverUrl, 'https://cdn.myanimelist.net/images/anime/55555.jpg');
      },
    );

    testWidgets(
      'AnimeSongsScreen Browse Another Account supports searching by MyAnimeList username',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        const malEntry = MalListEntry(
          malId: 17741,
          isManga: false,
          title: 'Gensou Mangekyou: The Memories of Phantasm',
          pictureUrl: 'https://cdn.myanimelist.net/images/anime/17741.jpg',
          listStatus: 'completed',
        );
        const malSong = AnimeSongItem(
          trackId: 'songs:mal17741:OP:Colors:senya',
          malId: 17741,
          animeTitle: 'Gensou Mangekyou: The Memories of Phantasm',
          animeJpName: 'Gensou Mangekyou',
          animeEnName: 'The Memories of Phantasm',
          coverUrl: 'https://cdn.myanimelist.net/images/anime/17741.jpg',
          listStatus: 'COMPLETED',
          songType: 'Opening 1',
          shortBadge: 'OP',
          category: AnimeSongCategory.opening,
          songName: 'Colors',
          artist: 'senya',
          audioUrls: ['https://eudist.animemusicquiz.com/colors.mp3'],
          videoUrls: [],
        );

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              malApiClientProvider.overrideWithValue(
                _FakeMalApiClient(const [malEntry]),
              ),
              animeSongsRepositoryProvider.overrideWithValue(
                _FakeMalSongsRepository(const [malSong]),
              ),
              authControllerProvider.overrideWith(
                (ref) => _RegGuestAuthController(ref.watch(authRepositoryProvider)),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const AnimeSongsScreen(initialTab: 0),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byTooltip('Browse another account'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.text('MyAnimeList'));
        await tester.pump();
        await tester.enterText(find.byType(TextField).last, 'MalFriend');
        await tester.tap(find.text('View Songs'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull);
        expect(find.text('MAL'), findsOneWidget);
        expect(find.text("Viewing MalFriend's MAL Anime List"), findsOneWidget);
        expect(find.text('Colors'), findsOneWidget);
      },
    );

    testWidgets(
      'WrappedScreen renders both sparse year (2 titles) and large All-Time stats cleanly on 360dp',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final raw = WrappedRawData(
          userId: 2002,
          userName: 'LongUsernameHeroClubMember',
          userCreatedAt: DateTime(2016, 4, 1),
          scoreFormat: 'POINT_100',
          animeEntries: [
            WrappedMediaEntry(
              mediaId: 1,
              type: 'ANIME',
              format: 'TV',
              listStatus: 'COMPLETED',
              titleRomaji: 'Yuuki Yuuna wa Yuusha de Aru',
              rawScore: 92,
              normalizedScore: 92,
              globalAverageScore: 76,
              progress: 12450,
              progressVolumes: 0,
              totalEpisodesOrChapters: 12,
              durationMinutes: 24,
              repeat: 3,
              isAdult: false,
              releaseYear: 2014,
              startedAt: DateTime(2026, 1, 10),
              completedAt: DateTime(2026, 1, 11),
              updatedAt: DateTime(2026, 2, 1),
              genres: const ['Action', 'Drama'],
              tags: const [],
              studios: const ['Studio Gokumi'],
            ),
            WrappedMediaEntry(
              mediaId: 2,
              type: 'ANIME',
              format: 'TV',
              listStatus: 'COMPLETED',
              titleRomaji: 'Bocchi the Rock!',
              rawScore: 88,
              normalizedScore: 88,
              globalAverageScore: 88,
              progress: 12,
              progressVolumes: 0,
              totalEpisodesOrChapters: 12,
              durationMinutes: 24,
              repeat: 0,
              isAdult: false,
              releaseYear: 2026,
              startedAt: DateTime(2026, 2, 1),
              completedAt: DateTime(2026, 2, 2),
              updatedAt: DateTime(2026, 2, 2),
              genres: const ['Comedy', 'Music'],
              tags: const [],
              studios: const ['CloverWorks'],
            ),
          ],
          mangaEntries: [
            WrappedMediaEntry(
              mediaId: 3,
              type: 'MANGA',
              format: 'NOVEL',
              listStatus: 'COMPLETED',
              titleRomaji: 'Youkoso Jitsuryoku Shijou Shugi',
              rawScore: 90,
              normalizedScore: 90,
              globalAverageScore: 86,
              progress: 8920,
              progressVolumes: 140,
              totalEpisodesOrChapters: 100,
              durationMinutes: 0,
              repeat: 1,
              isAdult: false,
              releaseYear: 2026,
              startedAt: DateTime(2026, 3, 1),
              completedAt: DateTime(2026, 3, 5),
              updatedAt: DateTime(2026, 3, 5),
              genres: const ['Psychological', 'Drama'],
              tags: const [],
              studios: const [],
            ),
          ],
          activities: const [],
        );

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              wrappedRepositoryProvider.overrideWithValue(_FakeWrappedRepo(raw)),
              authControllerProvider.overrideWith(
                (ref) => _RegGuestAuthController(ref.watch(authRepositoryProvider)),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const WrappedScreen(userId: 2002, userName: 'LongUsername'),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);

        // Step through all 2026 chapters (including sparse 2-item Top 5 Anime + empty tags)
        for (int i = 0; i < 20; i++) {
          if (find.text('Next →').evaluate().isEmpty) break;
          await tester.tap(find.text('Next →'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
        }

        // Switch to All-Time and check large totals + All-Time chapters
        await tester.tap(find.text('All-Time'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
        for (int i = 0; i < 20; i++) {
          if (find.text('Next →').evaluate().isEmpty) break;
          await tester.tap(find.text('Next →'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
        }
      },
    );

    test(
      'WrappedCalculator breaks same-day completion ties by activity timestamp without letting late score edits hijack lastCompleted',
      () {
        WrappedMediaEntry entry({
          required int id,
          required String title,
          required DateTime completedAt,
          required DateTime updatedAt,
        }) {
          return WrappedMediaEntry(
            mediaId: id,
            type: 'ANIME',
            format: 'TV',
            listStatus: 'COMPLETED',
            titleRomaji: title,
            rawScore: 85,
            normalizedScore: 85,
            globalAverageScore: 75,
            progress: 12,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 0,
            isAdult: false,
            releaseYear: 2026,
            startedAt: DateTime(2026, 1, 1),
            completedAt: completedAt,
            updatedAt: updatedAt,
            genres: const ['Action'],
            tags: const [],
            studios: const ['SILVER LINK.'],
          );
        }

        final raw = WrappedRawData(
          userId: 6550560,
          userName: 'PdBear',
          scoreFormat: 'POINT_100',
          // Deliberately order earlier shows AFTER later shows to simulate MediaListCollection order
          animeEntries: [
            entry(
              id: 15807,
              title: 'Ro-Kyu-Bu!: Tomoka no Ichigo Sundae',
              completedAt: DateTime(2026, 1, 17),
              updatedAt: DateTime(2026, 1, 18, 0, 15, 6),
            ),
            entry(
              id: 10572,
              title: 'Ro-Kyu-Bu!',
              completedAt: DateTime(2026, 1, 17),
              updatedAt: DateTime(2026, 1, 18, 0, 11, 27),
            ),
            entry(
              id: 204270,
              title: 'Evangelion Tokubetsu Kougyou',
              completedAt: DateTime(2026, 3, 13),
              updatedAt: DateTime(2026, 12, 31, 23, 59, 59), // late score edit
            ),
            entry(
              id: 194393,
              title: 'Aishiteru Game wo Owarasetai',
              completedAt: DateTime(2026, 12, 31),
              updatedAt: DateTime(2026, 12, 31, 19, 29, 48),
            ),
            entry(
              id: 213657,
              title: 'Yozakura-san Chi no Daisakusen 2nd Season Part 2',
              completedAt: DateTime(2026, 12, 31),
              updatedAt: DateTime(2026, 12, 31, 23, 50, 22),
            ),
            entry(
              id: 174802,
              title: 'Shiunji-ke no Kodomotachi',
              completedAt: DateTime(2026, 12, 31),
              updatedAt: DateTime(2026, 12, 31, 9, 19, 23),
            ),
            entry(
              id: 211778,
              title: 'Sekai Saikyou no Majo, Hajimemashita',
              completedAt: DateTime(2026, 12, 31),
              updatedAt: DateTime(2026, 12, 31, 7, 43, 44),
            ),
          ],
          mangaEntries: const [],
          activities: [
            WrappedActivitySample(
              id: 1,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 1, 18, 0, 11, 27),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 10572,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
            WrappedActivitySample(
              id: 2,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 1, 18, 0, 15, 6),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 15807,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
            WrappedActivitySample(
              id: 3,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 12, 31, 7, 43, 44),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 211778,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
            WrappedActivitySample(
              id: 4,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 12, 31, 9, 19, 23),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 174802,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
            WrappedActivitySample(
              id: 5,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 12, 31, 19, 29, 48),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 194393,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
            WrappedActivitySample(
              id: 6,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2026, 12, 31, 23, 50, 22),
              replyCount: 0,
              likedByNames: const [],
              status: 'completed',
              mediaId: 213657,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
          ],
        );

        final summary = WrappedCalculator.compute(raw, year: 2026, referenceYear: 2026);
        expect(summary.firstCompleted?.mediaId, 10572);
        expect(summary.lastCompleted?.mediaId, 213657);
      },
    );

    test(
      'WrappedCalculator populates full topGenres including non-radar genres for Madoka & PriPri auto-match',
      () {
        WrappedMediaEntry makeEntry({
          required int id,
          required List<String> genres,
          String status = 'COMPLETED',
        }) {
          return WrappedMediaEntry(
            mediaId: id,
            type: 'ANIME',
            format: 'TV',
            listStatus: status,
            titleRomaji: 'Title $id',
            rawScore: 80,
            normalizedScore: 80,
            globalAverageScore: 75,
            progress: 1,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 0,
            isAdult: false,
            releaseYear: 2026,
            startedAt: DateTime(2026, 1, 1),
            completedAt: status == 'COMPLETED' ? DateTime(2026, 2, 1) : null,
            genres: genres,
            tags: const [],
            studios: const [],
          );
        }

        // Psychological (non-radar) dominates non-dropped entries; 3 dropped Comedy entries must not hijack topGenres.
        final psychRaw = WrappedRawData(
          userId: 1,
          userName: 'Tester',
          scoreFormat: 'POINT_100',
          animeEntries: [
            makeEntry(id: 1, genres: const ['Psychological']),
            makeEntry(id: 2, genres: const ['Comedy'], status: 'DROPPED'),
            makeEntry(id: 3, genres: const ['Comedy'], status: 'DROPPED'),
            makeEntry(id: 4, genres: const ['Comedy'], status: 'DROPPED'),
          ],
          mangaEntries: const [],
          activities: const [],
        );
        final psychSummary = WrappedCalculator.compute(
          psychRaw,
          year: 2026,
          referenceYear: 2026,
        );
        expect(psychSummary.topGenres, equals(['Psychological']));
        expect(psychSummary.rankedTopGenres, equals(['Psychological']));
        // episodesWatched=1 would pick modulo fallback 'madoka'/'princess' if genre matching failed.
        expect(
          MadokaAssets.matchWrappedCharacter(
            topGenres: psychSummary.rankedTopGenres,
            rewatches: psychSummary.animeRewatches + psychSummary.mangaRereads,
            episodesWatched: psychSummary.episodesWatched,
          ).id,
          'homura',
        );
        expect(
          PriPriAssets.matchWrappedAgent(
            topGenres: psychSummary.rankedTopGenres,
            rewatches: psychSummary.animeRewatches + psychSummary.mangaRereads,
            episodesWatched: psychSummary.episodesWatched,
          ).id,
          'ange',
        );

        // Supernatural (non-radar) matches Selema (Madoka) and Princess (PriPri).
        final superRaw = WrappedRawData(
          userId: 2,
          userName: 'Tester',
          scoreFormat: 'POINT_100',
          animeEntries: [
            makeEntry(id: 10, genres: const ['Supernatural']),
          ],
          mangaEntries: const [],
          activities: const [],
        );
        final superSummary = WrappedCalculator.compute(
          superRaw,
          year: 2026,
          referenceYear: 2026,
        );
        expect(superSummary.topGenres, equals(['Supernatural']));
        expect(
          MadokaAssets.matchWrappedCharacter(
            topGenres: superSummary.rankedTopGenres,
            rewatches: superSummary.animeRewatches + superSummary.mangaRereads,
            episodesWatched: superSummary.episodesWatched,
          ).id,
          'selema',
        );
        expect(
          PriPriAssets.matchWrappedAgent(
            topGenres: superSummary.rankedTopGenres,
            rewatches: superSummary.animeRewatches + superSummary.mangaRereads,
            episodesWatched: superSummary.episodesWatched,
          ).id,
          'princess',
        );
      },
    );

    test(
      'WrappedSummary.rankedTopGenres expands legacy 3-letter radarAxes when topGenres is empty',
      () {
        final legacyScores = List<double>.filled(WrappedCalculator.radarLabels.length, 0);
        legacyScores[5] = 95; // 'FAN' -> 'Fantasy'
        final legacySummary = WrappedSummary(
          year: 2026,
          availableYears: const [2026],
          userName: 'LegacyUser',
          scoreFormat: 'POINT_100',
          animeCompleted: 1,
          animeCompletedDelta: 0,
          episodesWatched: 0,
          episodesDelta: 0,
          animeDropped: 0,
          animePaused: 0,
          animeMeanScore: 80,
          hoursWatched: 1,
          daysWatched: 0.1,
          animeRewatches: 0,
          mangaCompleted: 0,
          mangaCompletedDelta: 0,
          chaptersRead: 0,
          chaptersDelta: 0,
          volumesRead: 0,
          mangaDropped: 0,
          mangaPaused: 0,
          mangaMeanScore: 0,
          mangaRereads: 0,
          udonBowlsEquivalent: 1,
          udonFlightsEquivalent: 1,
          fastestBingeLabel: '-',
          backlogSurvivorLabel: '-',
          oldestTitleLabel: '-',
          newestTitleLabel: '-',
          daysActive: 1,
          totalDaysInPeriod: 365,
          mostActiveDayLabel: '-',
          statusPostsCount: 0,
          messagesReceivedCount: 0,
          listActivityCount: 1,
          biggestFanName: 'Solo Hero',
          sociabilityLabel: 'Quiet Strategist',
          purificationLabel: 'Pure Blossom 🌸',
          topAnime: const [],
          topManga: const [],
          monthlyActivityCurrent: List<int>.filled(12, 0),
          monthlyActivityPrev: List<int>.filled(12, 0),
          peakMonthLabel: 'Jan',
          peakMonthCount: 0,
          quietMonthLabel: 'Jan',
          quietMonthCount: 0,
          radarAxes: WrappedCalculator.radarLabels,
          topGenres: const [],
          genreRadarCurrent: legacyScores,
          genreRadarPrev: List<double>.filled(WrappedCalculator.radarLabels.length, 0),
          formatBreakdown: const [],
          topTags: const [],
          topStudios: const [],
          scoreHistogram: List<int>.filled(10, 0),
          releaseDecades: const {},
          heroRank: 'B',
          personaTitle: 'Test',
          personaQuote: 'Test',
          matchedHeroId: 'yuuna',
          rpgStats: const [],
        );

        expect(legacySummary.rankedTopGenres, equals(['Fantasy']));
        expect(
          MadokaAssets.matchWrappedCharacter(
            topGenres: legacySummary.rankedTopGenres,
          ).id,
          'madoka',
        );
        expect(
          PriPriAssets.matchWrappedAgent(
            topGenres: legacySummary.rankedTopGenres,
          ).id,
          'princess',
        );
      },
    );
  });
}
