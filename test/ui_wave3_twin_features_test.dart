import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/activity/presentation/activity_screen.dart';
import 'package:anilist_app/features/anime_songs/data/anime_songs_repository.dart';
import 'package:anilist_app/features/anime_songs/presentation/anime_songs_screen.dart';
import 'package:anilist_app/features/mal_addon/data/mal_api_client.dart';
import 'package:anilist_app/features/mal_addon/data/mal_models.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_media_detail_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/widgets/mal_entry_editor_sheet.dart';
import 'package:anilist_app/shared/feedback/error_view.dart';
import 'package:anilist_app/shared/widgets/mankai_load_more_button.dart';
import 'package:anilist_app/shared/widgets/progress_shelf_card.dart';

class _PaginatedFakeAnimeSongsRepository extends AnimeSongsRepository {
  final Map<int, ExploreSongsPage> trendingPages;
  final List<int> trendingPagesRequested = [];

  _PaginatedFakeAnimeSongsRepository({
    required this.trendingPages,
  }) : super(ApiClient(SecureStorageService()));

  @override
  Future<ExploreSongsPage> fetchTrendingExploreSongsPage({
    required String titleLanguage,
    int page = 1,
  }) async {
    trendingPagesRequested.add(page);
    return trendingPages[page] ??
        ExploreSongsPage(items: const [], currentPage: page, hasNextPage: false);
  }
}

class _FailingMalApiClient extends MalApiClient {
  _FailingMalApiClient() : super(SecureStorageService());

  @override
  Future<MalMediaDetail> fetchMediaDetail({
    required bool isManga,
    required int malId,
  }) async {
    throw Exception('Simulated network outage');
  }
}

void main() {
  group('Wave 3 Twin-Feature Consistency Tests', () {
    testWidgets(
      'MalEntryEditorBottomSheet matches AniList Editor sticky Save, Title Case labels, Max pill & tappable Repeat',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const entry = MalListEntry(
          malId: 101,
          isManga: false,
          title: 'Yuuki Yuuna wa Yuusha de Aru',
          listStatus: 'watching',
          progress: 3,
          totalEpisodes: 12,
          score: 0,
          repeat: 1,
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: MalEntryEditorBottomSheet(entry: entry),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Status'), findsOneWidget);
        expect(find.text('Score (0–10)'), findsOneWidget);
        expect(find.text('No Score'), findsOneWidget);
        expect(find.text('Max'), findsOneWidget);
        expect(find.text('3 / 12'), findsOneWidget);

        await tester.tap(find.text('Max'));
        await tester.pumpAndSettle();
        expect(find.text('12 / 12'), findsOneWidget);

        // Tap Repeat numeric value (1) -> opens numeric input dialog
        await tester.scrollUntilVisible(
          find.text('Times Rewatched'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('1'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
      },
    );

    testWidgets('MalMediaDetailScreen renders shared ErrorView on failure', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            malApiClientProvider.overrideWithValue(_FailingMalApiClient()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MalMediaDetailScreen(malId: 55315, isManga: false),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets('ProgressShelfCard uses uniform 300px width with or without volume increment', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                SizedBox(
                  height: 136,
                  child: ProgressShelfCard(
                    mediaId: 1,
                    title: 'Manga No Vol',
                    coverUrl: null,
                    badgeText: 'Reading',
                    badgeColor: AppColors.statusRepeating,
                    subtitleText: 'Ch 4/12 • Vol 0/?',
                    progress: 4,
                    total: 12,
                    accentColor: AppColors.statusRepeating,
                    heroScope: 'test_1',
                    isManga: true,
                    onTap: () {},
                    onIncrement: () {},
                  ),
                ),
                SizedBox(
                  height: 136,
                  child: ProgressShelfCard(
                    mediaId: 2,
                    title: 'Manga With Vol',
                    coverUrl: null,
                    badgeText: 'Reading',
                    badgeColor: AppColors.statusRepeating,
                    subtitleText: 'Ch 4/12 • Vol 1/3',
                    progress: 4,
                    total: 12,
                    accentColor: AppColors.statusRepeating,
                    heroScope: 'test_2',
                    isManga: true,
                    onTap: () {},
                    onIncrement: () {},
                    onIncrementVolume: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final cards = tester.widgetList<ProgressShelfCard>(find.byType(ProgressShelfCard)).toList();
      final sizeNoVol = tester.getSize(find.byWidget(cards[0]));
      final sizeWithVol = tester.getSize(find.byWidget(cards[1]));
      expect(sizeNoVol.width, 300);
      expect(sizeWithVol.width, 300);
    });

    testWidgets('ActivityScreen does not crash and never uses legacy Friends Only label', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ActivityScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Friends Only'), findsNothing);
    });

    testWidgets('MankaiLoadMoreButton renders full-width button, loading state, and end label consistently', (tester) async {
      int taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                MankaiLoadMoreButton(
                  label: 'Load More Songs',
                  hasMore: true,
                  isLoading: false,
                  onPressed: () => taps++,
                ),
                const MankaiLoadMoreButton(
                  label: 'Load More Songs',
                  hasMore: true,
                  isLoading: true,
                ),
                const MankaiLoadMoreButton(
                  label: 'Load More Songs',
                  hasMore: false,
                  endLabel: 'No more trending songs ✨',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Load More Songs'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('No more trending songs ✨'), findsOneWidget);

      await tester.tap(find.text('Load More Songs'));
      expect(taps, 1);
    });

    testWidgets('AnimeSongsScreen Explore tab supports pagination Load More and Filter Year down to 1940', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const songPage1 = AnimeSongItem(
        trackId: 'songs:20517:OP 1:Hoshi to Hana:Sanshuu Chuugaku Yuusha-bu',
        anilistId: 20517,
        animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
        animeJpName: 'Yuuki Yuuna wa Yuusha de Aru',
        animeEnName: 'Yuki Yuna is a Hero',
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Hoshi to Hana',
        artist: 'Sanshuu Chuugaku Yuusha-bu',
        audioUrls: [],
        videoUrls: [],
      );
      const songPage2 = AnimeSongItem(
        trackId: 'songs:1:OP 1:Tank!:Seatbelts',
        anilistId: 1,
        animeTitle: 'Cowboy Bebop',
        animeJpName: 'Cowboy Bebop',
        animeEnName: 'Cowboy Bebop',
        songType: 'Opening 1',
        shortBadge: 'OP 1',
        category: AnimeSongCategory.opening,
        songName: 'Tank!',
        artist: 'Seatbelts',
        audioUrls: [],
        videoUrls: [],
      );

      final fakeRepo = _PaginatedFakeAnimeSongsRepository(
        trendingPages: {
          1: const ExploreSongsPage(
            items: [songPage1],
            currentPage: 1,
            hasNextPage: true,
          ),
          // Intentionally includes duplicate songPage1 to verify trackId deduplication.
          2: const ExploreSongsPage(
            items: [songPage1, songPage2],
            currentPage: 2,
            hasNextPage: false,
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            animeSongsRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const AnimeSongsScreen(initialTab: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(fakeRepo.trendingPagesRequested, [1]);
      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.text('Load More Songs'), findsOneWidget);

      await tester.tap(find.text('Load More Songs'));
      await tester.pumpAndSettle();

      expect(fakeRepo.trendingPagesRequested, [1, 2]);
      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.text('Tank!'), findsOneWidget);
      expect(find.text('No more trending songs ✨'), findsOneWidget);

      // Verify Year dropdown in Filter & Sort sheet reaches 1940 (aligned with Search Filter).
      await tester.tap(find.byTooltip('Filter & Sort'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('All Years'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('All Years'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('1940'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('1940'), findsOneWidget);
    });
  });
}
