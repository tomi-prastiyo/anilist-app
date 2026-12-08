import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
import 'package:anilist_app/features/wrapped/presentation/widgets/wrapped_charts.dart';
import 'package:anilist_app/features/wrapped/presentation/widgets/wrapped_motion.dart';
import 'package:anilist_app/features/wrapped/presentation/wrapped_screen.dart';

class _TestGuestController extends AuthController {
  _TestGuestController(super.repo) {
    state = GuestMode();
  }

  @override
  Future<void> checkAuth() async {
    state = GuestMode();
  }
}

class _TestWrappedRepository extends WrappedRepository {
  final WrappedRawData data;

  _TestWrappedRepository(this.data) : super(ApiClient(SecureStorageService()));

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
  }) async {
    return data;
  }
}

HeroinePersonaMatch _matchWith({
  int animeCount = 20,
  int mangaCount = 2,
  int episodesWatched = 240,
  int chaptersRead = 10,
  int animeRewatches = 0,
  int mangaRereads = 0,
  int animeDropped = 0,
  double animeMeanScore = 82.0,
  int daysActive = 90,
  int maxFanLikes = 3,
  int statusPosts = 2,
  int hottestDiff = 10,
  String topGenre = 'Fantasy',
  int genreDiversityCount = 4,
  double movieRatio = 0.1,
  double classicRatio = 0.1,
  int udonBowls = 80,
  int totalDone = 22,
}) {
  return WrappedCalculator.matchHeroinePersona(
    animeCount: animeCount,
    mangaCount: mangaCount,
    episodesWatched: episodesWatched,
    chaptersRead: chaptersRead,
    animeRewatches: animeRewatches,
    mangaRereads: mangaRereads,
    animeDropped: animeDropped,
    animeMeanScore: animeMeanScore,
    daysActive: daysActive,
    maxFanLikes: maxFanLikes,
    statusPosts: statusPosts,
    hottestDiff: hottestDiff,
    topGenre: topGenre,
    genreDiversityCount: genreDiversityCount,
    movieRatio: movieRatio,
    classicRatio: classicRatio,
    udonBowls: udonBowls,
    totalDone: totalDone,
  );
}

WrappedRawData _buildFullAnimeAndMangaRaw() {
  final now = DateTime(2026, 7, 15);
  return WrappedRawData(
    userId: 1001,
    userName: 'PdBear',
    userCreatedAt: DateTime(2020, 1, 1),
    scoreFormat: 'POINT_100',
    animeEntries: [
      WrappedMediaEntry(
        mediaId: 20800,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Yuuki Yuuna wa Yuusha de Aru',
        rawScore: 100,
        normalizedScore: 100,
        globalAverageScore: 73,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 2,
        isAdult: false,
        releaseYear: 2014,
        startedAt: DateTime(2026, 1, 5),
        completedAt: DateTime(2026, 1, 10),
        updatedAt: DateTime(2026, 1, 10),
        genres: const ['Drama', 'Mahou Shoujo', 'Action'],
        tags: const ['Magic', 'Female Protagonist'],
        studios: const ['Studio Gokumi'],
      ),
      WrappedMediaEntry(
        mediaId: 90101,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Silent Witch',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 76,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: 2026,
        startedAt: DateTime(2026, 7, 1),
        completedAt: DateTime(2026, 7, 1),
        updatedAt: DateTime(2026, 7, 1),
        genres: const ['Fantasy', 'Comedy'],
        tags: const ['Magic'],
        studios: const ['Studio Gokumi'],
      ),
    ],
    mangaEntries: [
      WrappedMediaEntry(
        mediaId: 86274,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Kubo-san wa Mob wo Yurusanai',
        rawScore: 96,
        normalizedScore: 96,
        globalAverageScore: 78,
        progress: 144,
        progressVolumes: 12,
        totalEpisodesOrChapters: 144,
        durationMinutes: 0,
        repeat: 1,
        isAdult: false,
        releaseYear: 2023,
        startedAt: DateTime(2026, 3, 1),
        completedAt: DateTime(2026, 3, 20),
        updatedAt: DateTime(2026, 3, 20),
        genres: const ['Comedy', 'Romance'],
        tags: const ['School'],
        studios: const ['Shueisha'],
      ),
      WrappedMediaEntry(
        mediaId: 99200,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Fresh Hero Manga 2026',
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 74,
        progress: 24,
        progressVolumes: 3,
        totalEpisodesOrChapters: 24,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        releaseYear: 2026,
        startedAt: DateTime(2026, 5, 1),
        completedAt: DateTime(2026, 5, 10),
        updatedAt: DateTime(2026, 5, 10),
        genres: const ['Slice of Life'],
        tags: const ['Cute Girls Doing Cute Things'],
        studios: const ['Kadokawa'],
      ),
    ],
    activities: [
      WrappedActivitySample(
        id: 1,
        kind: 'ANIME_LIST',
        createdAt: now,
        replyCount: 0,
        likedByNames: const ['Franchouchou'],
        status: 'completed',
        progressText: '12',
        mediaId: 90101,
        mediaType: 'ANIME',
        mediaDuration: 24,
      ),
    ],
  );
}

void main() {
  group('Mankai Wrapped Redesign & 22-Hero Auto-Sync Tests', () {
    test('matchHeroinePersona reaches all 22 YuYuYu heroines cleanly', () {
      final profiles = <String, HeroinePersonaMatch>{
        'hinata': _matchWith(mangaCount: 25, animeCount: 5, mangaRereads: 3, chaptersRead: 400),
        'itsuki': _matchWith(mangaCount: 25, animeCount: 5, mangaRereads: 0, chaptersRead: 80),
        'sonoko': _matchWith(animeRewatches: 6),
        'chikage': _matchWith(animeDropped: 6, topGenre: 'Psychological'),
        'suzume': _matchWith(animeDropped: 5, daysActive: 30, topGenre: 'Comedy'),
        'yumiko': _matchWith(hottestDiff: 35, animeMeanScore: 88),
        'karin': _matchWith(hottestDiff: -25, animeMeanScore: 60, totalDone: 15),
        'sumi': _matchWith(classicRatio: 0.6, totalDone: 15),
        'shizuku': _matchWith(movieRatio: 0.5, totalDone: 12),
        'aya': _matchWith(maxFanLikes: 20),
        'utano': _matchWith(daysActive: 260, totalDone: 90),
        'mito': _matchWith(daysActive: 200, animeDropped: 0, totalDone: 40),
        'takashima': _matchWith(udonBowls: 450, episodesWatched: 2000),
        'mebuki': _matchWith(totalDone: 75, episodesWatched: 900, topGenre: 'Action'),
        'gin': _matchWith(animeRewatches: 3, topGenre: 'Action'),
        'tamako': _matchWith(genreDiversityCount: 9),
        'anzu': _matchWith(topGenre: 'Mystery'),
        'fuu': _matchWith(topGenre: 'Comedy'),
        'wakaba': _matchWith(topGenre: 'Action'),
        'mimori': _matchWith(topGenre: 'Drama'),
        'yuuna': _matchWith(topGenre: 'Fantasy'),
        'akamine': _matchWith(topGenre: 'Ecchi'),
      };

      final expectedIds = YuYuYuAssets.heroines.map((h) => h.id).toSet();
      expect(profiles.keys.toSet(), expectedIds);

      for (final entry in profiles.entries) {
        expect(entry.value.heroId, entry.key);
        expect(entry.value.personaTitle, isNotEmpty);
        expect(entry.value.personaQuote, isNotEmpty);
      }
    });

    testWidgets(
        'Wrapped charts & YtmTwoPhaseReveal paint smoothly at progress 0.0, 0.5, 1.0 and snap mode',
        (tester) async {
      final ctrl = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 500),
      )..value = 0.5;

      for (final p in [0.0, 0.5, 1.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  WrappedDualLineChart(
                    current: List.filled(12, 10),
                    previous: List.filled(12, 5),
                    accentColor: YuYuYuAssets.heroines.first.accentColor,
                    currentLabel: '2026',
                    previousLabel: '2025',
                    height: 90,
                    animationProgress: p,
                  ),
                  WrappedGenreRadarChart(
                    axes: const ['ACT', 'COM', 'DRA', 'FAN'],
                    current: const [80, 60, 95, 70],
                    previous: const [50, 40, 65, 50],
                    accentColor: YuYuYuAssets.heroines.first.accentColor,
                    currentLabel: '2026',
                    previousLabel: '2025',
                    height: 110,
                    animationProgress: p,
                  ),
                  WrappedFormatDonutChart(
                    slices: const [WrappedFormatSlice(label: 'TV', count: 10, percent: 100)],
                    accentColor: YuYuYuAssets.shinjuGold,
                    animationProgress: p,
                  ),
                  WrappedScoreHistogram(
                    bins: const [0, 0, 0, 0, 0, 1, 2, 3, 4, 8],
                    accentColor: YuYuYuAssets.shinjuGold,
                    height: 72,
                    animationProgress: p,
                  ),
                  YtmTwoPhaseReveal(
                    animation: ctrl,
                    hookText: 'Suspense Hook',
                    snap: p == 1.0,
                    climaxChild: WrappedCountUpText(
                      animation: ctrl,
                      value: 1048,
                      snap: p == 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
      }
      ctrl.dispose();
      expect(find.text('1,048'), findsOneWidget);
    });

    testWidgets(
        'WrappedScreen renders dynamic sequential Anime + Manga chapters without overflow on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _TestWrappedRepository(_buildFullAnimeAndMangaRaw());

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            wrappedRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith((ref) {
              return _TestGuestController(ref.watch(authRepositoryProvider));
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const WrappedScreen(userId: 1001, userName: 'PdBear'),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Narrow 360dp check: zero overflow errors + Pause auto-story icon present
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Pause auto-story'), findsOneWidget);
      expect(find.textContaining('1 / '), findsOneWidget);

      // Step through sequential chapters and verify both Anime and Manga chapters appear cleanly
      var sawMangaChapter = false;
      var sawBestNewAnime = false;
      for (int i = 0; i < 20; i++) {
        if (find.text('Your Manga Chapter').evaluate().isNotEmpty) {
          sawMangaChapter = true;
        }
        if (find.textContaining('Best New Anime').evaluate().isNotEmpty) {
          sawBestNewAnime = true;
        }
        if (find.text('Next →').evaluate().isEmpty) break;
        await tester.tap(find.text('Next →'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final ex = tester.takeException();
        expect(ex, isNull, reason: 'Slide step $i overflow: $ex');
      }

      expect(sawBestNewAnime, isTrue);
      expect(sawMangaChapter, isTrue);
      expect(find.text('Full Bento →'), findsOneWidget);
    });
  });
}
