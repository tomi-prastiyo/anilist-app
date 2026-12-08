import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/widgets/anilist_bio_parser.dart';
import 'package:anilist_app/core/widgets/anilist_bio_widget.dart';
import 'package:anilist_app/features/activity/data/activity_repository.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/domain/models/user_model.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/profile/data/profile_repository.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_anilist_markdown.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
import 'package:anilist_app/features/wrapped/presentation/widgets/wrapped_post_to_anilist_sheet.dart';
import 'package:anilist_app/features/wrapped/presentation/wrapped_screen.dart';

class _OwnAuthController extends AuthController {
  _OwnAuthController(super.repo, UserModel user) {
    state = Authenticated(user);
  }

  @override
  Future<void> checkAuth() async {}
}

class _GuestAuthController extends AuthController {
  _GuestAuthController(super.repo) {
    state = GuestMode();
  }

  @override
  Future<void> checkAuth() async {
    state = GuestMode();
  }
}

class _FakeActivityRepo extends ActivityRepository {
  String? savedText;

  _FakeActivityRepo() : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> saveTextActivity({
    int? id,
    required String text,
  }) async {
    savedText = text;
    return {'id': 9001, 'text': text};
  }
}

class _FakeProfileRepo extends ProfileRepository {
  String currentBio;
  String? updatedBio;

  _FakeProfileRepo({this.currentBio = 'Existing hero bio'})
      : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchUserProfile({
    int? userId,
    String? userName,
  }) async {
    return {'id': userId ?? 123, 'about': currentBio};
  }

  @override
  Future<Map<String, dynamic>> updateUserBio(String about) async {
    updatedBio = about;
    currentBio = about;
    return {'id': 123, 'about': about};
  }
}

class _SlowYearWrappedRepo extends WrappedRepository {
  final WrappedRawData data;
  final Set<int> cachedYears;
  Completer<WrappedRawData>? yearCompleter;
  bool lastCancelledFlag = false;

  _SlowYearWrappedRepo(
    this.data, {
    Set<int>? cachedYears,
  })  : cachedYears = cachedYears ?? {2026, 2025},
        super(ApiClient(SecureStorageService()));

  @override
  bool hasActivitiesForYear(int userId, int year) => cachedYears.contains(year);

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
      data;

  @override
  Future<WrappedRawData> ensureYearAndPrevLoaded(
    int userId,
    int? year, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(25, 1);
    final res = await (yearCompleter?.future ?? Future.value(data));
    lastCancelledFlag = isCancelled?.call() ?? false;
    if (year != null && !lastCancelledFlag) {
      cachedYears.add(year);
      cachedYears.add(year - 1);
    }
    return res;
  }
}

class _FakeWrappedRepo extends WrappedRepository {
  final WrappedRawData data;

  _FakeWrappedRepo(this.data) : super(ApiClient(SecureStorageService()));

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
      data;
}

WrappedRawData _sampleRawData({int userId = 123}) {
  return WrappedRawData(
    userId: userId,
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
        coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx20800.jpg',
        startedAt: DateTime(2026, 1, 5),
        completedAt: DateTime(2026, 1, 10),
        updatedAt: DateTime(2026, 1, 10),
        genres: const ['Drama', 'Action'],
        tags: const ['Magic'],
        studios: const ['Studio Gokumi'],
      ),
    ],
    mangaEntries: [
      WrappedMediaEntry(
        mediaId: 86274,
        type: 'MANGA',
        format: 'NOVEL',
        listStatus: 'COMPLETED',
        titleRomaji: 'Youkoso Jitsuryoku Shijou Shugi',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 84,
        progress: 46,
        progressVolumes: 3,
        totalEpisodesOrChapters: 46,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        releaseYear: 2026,
        coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/manga/cover/large/bx86274.jpg',
        startedAt: DateTime(2026, 2, 1),
        completedAt: DateTime(2026, 2, 10),
        updatedAt: DateTime(2026, 2, 10),
        genres: const ['Drama', 'Psychological'],
        tags: const [],
        studios: const [],
      ),
    ],
    activities: const [],
  );
}

void main() {
  group('Post Wrapped to AniList Tests', () {
    test('WrappedAniListMarkdownBuilder generates Bento, Showcase (Full), and Compact AniList Markdown', () {
      final summary = WrappedCalculator.compute(_sampleRawData(), year: 2026);
      final hero = YuYuYuAssets.byId('sonoko');

      final bento = WrappedAniListMarkdownBuilder.build(
        summary: summary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );
      expect(bento, contains('✦ <b>MANKAI WRAPPED 2026</b> ✦'));
      expect(bento, contains('## ~~~**PdBear • 2026 Recap**~~~'));
      expect(bento, contains('### ~~~**ACTIVITY PULSE**~~~'));
      expect(bento, contains('### ~~~**ANIME SHOWCASE**~~~'));
      expect(bento, contains('### ~~~**MANGA SHOWCASE**~~~'));
      expect(bento, contains('### ~~~**STANDOUT MOMENTS**~~~'));
      expect(bento, contains('### ~~~**TASTE & ANALYTICS**~~~'));
      expect(bento, contains('<b>Drama</b> <code>▰▰▰▰</code> 100%'));
      expect(bento, contains('— <b>Sonoko</b> • <i>'));
      expect(bento, contains('<b>Rank B</b><br><br><i>“'));
      expect(bento, contains('<i>Sanshu Hero Club</i><br><br><b>'));
      expect(
        bento,
        contains(
          '<center><a href="https://anilist.co/anime/20800">'
          '<img width="135" src="https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx20800.jpg"></a></center>',
        ),
      );
      expect(
        bento,
        contains('<center>🌸 <i>Mankai × AniList Wrapped 2026 • PdBear • Sonoko Nogi</i></center>'),
      );
      expect(bento, isNot(contains('~! **📊 Taste & Analytics**')));

      final bentoCollapsed = WrappedAniListMarkdownBuilder.build(
        summary: summary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
        collapseAnalyticsInSpoiler: true,
      );
      expect(bentoCollapsed, contains('~! **📊 Taste & Analytics**'));
      expect(bentoCollapsed, contains('!~'));

      final full = WrappedAniListMarkdownBuilder.build(
        summary: summary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.full,
      );
      expect(full, contains('## ~~~**PdBear • 2026 Recap**~~~'));
      expect(full, contains('<b>Sonoko Nogi</b> •'));
      expect(full, contains('— <b>Sonoko</b>'));
      expect(
        full,
        contains(
          '<center><a href="https://anilist.co/anime/20800">'
          '<img width="135" src="https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx20800.jpg"></a></center>',
        ),
      );
      expect(full, contains('<b>📖 Manga</b>'));
      expect(full, contains('~! **✨ Extra Highlights**'));
      expect(full, contains('<center>🌸 <i>Crafted with Mankai</i></center>'));

      final compact = WrappedAniListMarkdownBuilder.build(
        summary: summary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.compact,
        includeManga: false,
      );
      expect(compact, contains('## ~~~**PdBear • 2026 Recap**~~~'));
      expect(compact, isNot(contains('<b>📖 Manga</b>')));
      expect(compact, isNot(contains('~!')));

      for (final md in [bento, bentoCollapsed, full, compact]) {
        expect(md.trimLeft(), isNot(startsWith('~~~\n')));
        expect(md.trimRight(), isNot(endsWith('\n~~~')));
        expect(md, isNot(contains('[img')));
        expect(md, isNot(contains('\n>')));
        expect(md, isNot(contains('<sub>')));
        expect(md, isNot(contains('</code> <code>')));
        expect(md, contains('## ~~~**PdBear • 2026 Recap**~~~'));
        for (final match in RegExp(r'(^|\n)---(\n|$)').allMatches(md)) {
          final slice = md.substring(
            (match.start - 1).clamp(0, md.length),
            (match.end + 1).clamp(0, md.length),
          );
          expect(slice, contains('\n\n---\n\n'));
        }
        for (final match in RegExp(r'</center>').allMatches(md)) {
          final tail = md.substring(match.end);
          if (tail.isNotEmpty) {
            expect(tail, startsWith('\n\n'));
          }
        }
      }
    });

    test('WrappedAniListMarkdownBuilder Bento Full mirrors all Bento summary sections', () {
      final raw = WrappedRawData(
        userId: 123,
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
            coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx20800.jpg',
            startedAt: DateTime(2024, 1, 5),
            completedAt: DateTime(2024, 1, 6),
            updatedAt: DateTime(2026, 1, 6),
            genres: const ['Drama', 'Action'],
            tags: const ['Magic', 'Mahou Shoujo'],
            studios: const ['Studio Gokumi'],
          ),
          WrappedMediaEntry(
            mediaId: 30001,
            type: 'ANIME',
            format: 'MOVIE',
            listStatus: 'COMPLETED',
            titleRomaji: 'Brand New Film 2026',
            rawScore: 90,
            normalizedScore: 90,
            globalAverageScore: 80,
            progress: 1,
            progressVolumes: 0,
            totalEpisodesOrChapters: 1,
            durationMinutes: 110,
            repeat: 0,
            isAdult: false,
            releaseYear: 2026,
            coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/anime/cover/medium/bx30001.jpg',
            startedAt: DateTime(2025, 1, 10),
            completedAt: DateTime(2026, 3, 20),
            updatedAt: DateTime(2026, 3, 20),
            genres: const ['Sci-Fi'],
            tags: const ['Space'],
            studios: const ['Kyoto Animation'],
          ),
          WrappedMediaEntry(
            mediaId: 30002,
            type: 'ANIME',
            format: 'TV',
            listStatus: 'COMPLETED',
            titleRomaji: 'Prev Year Classic',
            rawScore: 80,
            normalizedScore: 80,
            globalAverageScore: 78,
            progress: 12,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 0,
            isAdult: false,
            releaseYear: 2025,
            startedAt: DateTime(2025, 4, 1),
            completedAt: DateTime(2025, 4, 15),
            updatedAt: DateTime(2025, 4, 15),
            genres: const ['Slice of Life'],
            tags: const [],
            studios: const [],
          ),
        ],
        mangaEntries: [
          WrappedMediaEntry(
            mediaId: 86274,
            type: 'MANGA',
            format: 'NOVEL',
            listStatus: 'COMPLETED',
            titleRomaji: 'Youkoso Jitsuryoku Shijou Shugi',
            rawScore: 95,
            normalizedScore: 95,
            globalAverageScore: 84,
            progress: 46,
            progressVolumes: 3,
            totalEpisodesOrChapters: 46,
            durationMinutes: 0,
            repeat: 0,
            isAdult: false,
            releaseYear: 2026,
            coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/manga/cover/large/bx86274.jpg',
            startedAt: DateTime(2026, 2, 1),
            completedAt: DateTime(2026, 2, 10),
            updatedAt: DateTime(2026, 2, 10),
            genres: const ['Drama', 'Psychological'],
            tags: const ['School'],
            studios: const [],
          ),
          WrappedMediaEntry(
            mediaId: 86275,
            type: 'MANGA',
            format: 'MANGA',
            listStatus: 'COMPLETED',
            titleRomaji: 'Reread Classic Manga',
            rawScore: 92,
            normalizedScore: 92,
            globalAverageScore: 80,
            progress: 24,
            progressVolumes: 4,
            totalEpisodesOrChapters: 24,
            durationMinutes: 0,
            repeat: 1,
            isAdult: false,
            releaseYear: 2021,
            coverUrl: 'https://s4.anilist.co/file/anilistcdn/media/manga/cover/large/bx86275.jpg',
            startedAt: DateTime(2022, 1, 1),
            completedAt: DateTime(2022, 2, 10),
            updatedAt: DateTime(2026, 2, 12),
            genres: const ['Drama'],
            tags: const ['Slice of Life'],
            studios: const [],
          ),
        ],
        activities: [
          WrappedActivitySample(
            id: 1,
            kind: 'TEXT',
            createdAt: DateTime(2026, 1, 6, 12, 0),
            replyCount: 1,
            likedByNames: const ['Tomi'],
          ),
          WrappedActivitySample(
            id: 2,
            kind: 'MESSAGE',
            createdAt: DateTime(2026, 3, 20, 14, 0),
            replyCount: 0,
            likedByNames: const ['Tomi'],
          ),
          WrappedActivitySample(
            id: 3,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2026, 1, 6, 15, 0),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1 - 12',
            mediaId: 20800,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 4,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2026, 2, 12, 16, 0),
            replyCount: 0,
            likedByNames: const [],
            status: 'reread',
            progressText: '1 - 24',
            mediaId: 86275,
            mediaType: 'MANGA',
          ),
          WrappedActivitySample(
            id: 5,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2026, 3, 20, 18, 0),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            mediaId: 30001,
            mediaType: 'ANIME',
            mediaDuration: 110,
          ),
        ],
      );

      final summary = WrappedCalculator.compute(raw, year: 2026);
      final hero = YuYuYuAssets.byId('sonoko');
      final bento = WrappedAniListMarkdownBuilder.build(
        summary: summary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );

      expect(bento, contains('Active •'));
      expect(bento, contains('Quiet Strategist</b><br><br><b>'));
      expect(bento, contains('</b><br>Top Fan: <b>Tomi (2♥)</b>'));
      expect(bento, contains("vs '25"));
      expect(bento, contains('#### ~~~**Best New 2026**~~~'));
      expect(bento, contains('#### ~~~**Rewatches 2026**~~~'));
      expect(bento, contains('#### ~~~**New Manga 2026**~~~'));
      expect(bento, contains('#### ~~~**Rereads 2026**~~~'));
      expect(bento, contains('#### ~~~**First & Last Completed**~~~'));
      expect(bento, contains('#### ~~~**Hottest Take**~~~'));
      expect(bento, contains('<img width="120"'));
      expect(bento, contains('<img width="135"'));
      expect(
        bento,
        contains('https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx30001.jpg'),
      );
      expect(bento, isNot(contains('/cover/medium/')));
      expect(bento, contains('<b>Peak:</b> '));
      expect(bento, contains('<b>Drama</b> <code>▰▰▰▰</code> 100%'));
      expect(bento, contains('<b>Formats:</b> '));
      expect(bento, contains('Movie '));
      expect(bento, contains('<b>Scores:</b> '));
      expect(bento, contains('<b>Tags:</b> Magic • Mahou Shoujo'));
      expect(bento, contains('<b>Studios:</b> Studio Gokumi'));
      expect(bento, contains('<br><br>'));
      expect(bento, contains('⚡ <b>Fastest Binge:</b> '));
      expect(bento, contains('🐢 <b>Backlog Survivor:</b> '));
      expect(bento, contains('🕰️ <b>Era:</b> '));

      // Banner, 5-poster 18% row & 3-poster 106px podium verification
      final fivePosterSummary = WrappedSummary(
        year: summary.year,
        availableYears: summary.availableYears,
        userName: summary.userName,
        bannerUrl: 'https://s4.anilist.co/banner.jpg',
        scoreFormat: summary.scoreFormat,
        animeCompleted: summary.animeCompleted,
        animeCompletedDelta: summary.animeCompletedDelta,
        episodesWatched: summary.episodesWatched,
        episodesDelta: summary.episodesDelta,
        animeDropped: summary.animeDropped,
        animePaused: summary.animePaused,
        animeMeanScore: summary.animeMeanScore,
        hoursWatched: summary.hoursWatched,
        daysWatched: summary.daysWatched,
        animeRewatches: summary.animeRewatches,
        mangaCompleted: summary.mangaCompleted,
        mangaCompletedDelta: summary.mangaCompletedDelta,
        chaptersRead: summary.chaptersRead,
        chaptersDelta: summary.chaptersDelta,
        volumesRead: summary.volumesRead,
        mangaDropped: summary.mangaDropped,
        mangaPaused: summary.mangaPaused,
        mangaMeanScore: summary.mangaMeanScore,
        mangaRereads: summary.mangaRereads,
        udonBowlsEquivalent: summary.udonBowlsEquivalent,
        udonFlightsEquivalent: summary.udonFlightsEquivalent,
        fastestBingeLabel: summary.fastestBingeLabel,
        backlogSurvivorLabel: summary.backlogSurvivorLabel,
        oldestTitleLabel: summary.oldestTitleLabel,
        newestTitleLabel: summary.newestTitleLabel,
        daysActive: summary.daysActive,
        totalDaysInPeriod: summary.totalDaysInPeriod,
        mostActiveDayLabel: summary.mostActiveDayLabel,
        statusPostsCount: summary.statusPostsCount,
        messagesReceivedCount: summary.messagesReceivedCount,
        listActivityCount: summary.listActivityCount,
        biggestFanName: summary.biggestFanName,
        sociabilityLabel: summary.sociabilityLabel,
        purificationLabel: summary.purificationLabel,
        topAnime: List.generate(
          5,
          (i) => WrappedMediaEntry(
            mediaId: 100 + i,
            type: 'ANIME',
            format: 'TV',
            listStatus: 'COMPLETED',
            titleRomaji: 'Show $i',
            rawScore: 95,
            normalizedScore: 95,
            globalAverageScore: 80,
            progress: 12,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 0,
            isAdult: false,
            coverUrl: 'https://s4.anilist.co/c$i.jpg',
            genres: const ['Drama'],
            tags: const [],
            studios: const [],
          ),
        ),
        topNewAnime: List.generate(
          5,
          (i) => WrappedMediaEntry(
            mediaId: 200 + i,
            type: 'ANIME',
            format: 'TV',
            listStatus: 'COMPLETED',
            titleRomaji: 'New Show $i',
            rawScore: 90,
            normalizedScore: 90,
            globalAverageScore: 78,
            progress: 12,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 0,
            isAdult: false,
            releaseYear: 2026,
            coverUrl: i == 1
                ? 'https://s4.anilist.co/file/anilistcdn/media/anime/cover/medium/16051.jpg'
                : 'https://s4.anilist.co/n$i.jpg',
            genres: const ['Drama'],
            tags: const [],
            studios: const [],
          ),
        ),
        topRewatchAnime: List.generate(
          5,
          (i) => WrappedMediaEntry(
            mediaId: 300 + i,
            type: 'ANIME',
            format: 'TV',
            listStatus: 'COMPLETED',
            titleRomaji: 'Rewatch Show $i',
            rawScore: 92,
            normalizedScore: 92,
            globalAverageScore: 79,
            progress: 12,
            progressVolumes: 0,
            totalEpisodesOrChapters: 12,
            durationMinutes: 24,
            repeat: 1,
            isAdult: false,
            releaseYear: 2020,
            coverUrl: 'https://s4.anilist.co/r$i.jpg',
            genres: const ['Drama'],
            tags: const [],
            studios: const [],
          ),
        ),
        topManga: summary.topManga,
        monthlyActivityCurrent: summary.monthlyActivityCurrent,
        monthlyActivityPrev: summary.monthlyActivityPrev,
        peakMonthLabel: summary.peakMonthLabel,
        peakMonthCount: summary.peakMonthCount,
        quietMonthLabel: summary.quietMonthLabel,
        quietMonthCount: summary.quietMonthCount,
        radarAxes: summary.radarAxes,
        genreRadarCurrent: summary.genreRadarCurrent,
        genreRadarPrev: summary.genreRadarPrev,
        formatBreakdown: summary.formatBreakdown,
        topTags: summary.topTags,
        topStudios: summary.topStudios,
        scoreHistogram: summary.scoreHistogram,
        releaseDecades: summary.releaseDecades,
        heroRank: summary.heroRank,
        personaTitle: summary.personaTitle,
        personaQuote: summary.personaQuote,
        matchedHeroId: summary.matchedHeroId,
        rpgStats: summary.rpgStats,
      );
      final withBanner = WrappedAniListMarkdownBuilder.build(
        summary: fivePosterSummary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );
      expect(withBanner, contains('<img width="460" src="https://s4.anilist.co/banner.jpg">'));
      expect(withBanner, contains('<img width="18%" src="https://s4.anilist.co/c0.jpg">'));
      expect(withBanner, contains('<img width="18%" src="https://s4.anilist.co/n0.jpg">'));
      expect(withBanner, contains('<img width="18%" src="https://s4.anilist.co/n4.jpg">'));
      expect(withBanner, contains('<img width="18%" src="https://s4.anilist.co/r0.jpg">'));
      expect(withBanner, contains('<img width="18%" src="https://s4.anilist.co/r4.jpg">'));
      expect(
        withBanner,
        contains('https://s4.anilist.co/file/anilistcdn/media/anime/cover/medium/16051.jpg'),
      );
      expect(withBanner, isNot(contains('/cover/large/16051.jpg')));

      final withoutBanner = WrappedAniListMarkdownBuilder.build(
        summary: fivePosterSummary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
        includeBanner: false,
      );
      expect(withoutBanner, isNot(contains('<img width="460"')));

      final parsedBlocks = AniListBioParser.parse(rawBio: bento);
      final centeredHeadings = parsedBlocks
          .whereType<BioHeadingBlock>()
          .where((h) => h.align == BioAlign.center);
      final centeredMedia = parsedBlocks
          .whereType<BioMediaRowBlock>()
          .where((m) => m.align == BioAlign.center);
      expect(centeredHeadings, isNotEmpty);
      expect(centeredMedia, isNotEmpty);
      expect(parsedBlocks.whereType<BioSpacerBlock>(), isNotEmpty);

      // Duplicate sub-section suppression: when topNewManga matches topManga exactly, skip it
      final dedupSummary = WrappedSummary(
        year: summary.year,
        availableYears: summary.availableYears,
        userName: summary.userName,
        scoreFormat: summary.scoreFormat,
        animeCompleted: summary.animeCompleted,
        animeCompletedDelta: summary.animeCompletedDelta,
        episodesWatched: summary.episodesWatched,
        episodesDelta: summary.episodesDelta,
        animeDropped: summary.animeDropped,
        animePaused: summary.animePaused,
        animeMeanScore: summary.animeMeanScore,
        hoursWatched: summary.hoursWatched,
        daysWatched: summary.daysWatched,
        animeRewatches: summary.animeRewatches,
        mangaCompleted: summary.mangaCompleted,
        mangaCompletedDelta: summary.mangaCompletedDelta,
        chaptersRead: summary.chaptersRead,
        chaptersDelta: summary.chaptersDelta,
        volumesRead: summary.volumesRead,
        mangaDropped: summary.mangaDropped,
        mangaPaused: summary.mangaPaused,
        mangaMeanScore: summary.mangaMeanScore,
        mangaRereads: summary.mangaRereads,
        udonBowlsEquivalent: summary.udonBowlsEquivalent,
        udonFlightsEquivalent: summary.udonFlightsEquivalent,
        fastestBingeLabel: summary.fastestBingeLabel,
        backlogSurvivorLabel: summary.backlogSurvivorLabel,
        oldestTitleLabel: summary.oldestTitleLabel,
        newestTitleLabel: summary.newestTitleLabel,
        daysActive: summary.daysActive,
        totalDaysInPeriod: summary.totalDaysInPeriod,
        mostActiveDayLabel: summary.mostActiveDayLabel,
        statusPostsCount: summary.statusPostsCount,
        messagesReceivedCount: summary.messagesReceivedCount,
        listActivityCount: summary.listActivityCount,
        biggestFanName: summary.biggestFanName,
        sociabilityLabel: summary.sociabilityLabel,
        purificationLabel: summary.purificationLabel,
        topAnime: summary.topAnime,
        topNewAnime: summary.topNewAnime,
        topRewatchAnime: summary.topRewatchAnime,
        topManga: summary.topManga,
        topNewManga: summary.topManga, // exact duplicate of topManga
        topRereadManga: const [],
        monthlyActivityCurrent: summary.monthlyActivityCurrent,
        monthlyActivityPrev: summary.monthlyActivityPrev,
        peakMonthLabel: summary.peakMonthLabel,
        peakMonthCount: summary.peakMonthCount,
        quietMonthLabel: summary.quietMonthLabel,
        quietMonthCount: summary.quietMonthCount,
        radarAxes: summary.radarAxes,
        genreRadarCurrent: summary.genreRadarCurrent,
        genreRadarPrev: summary.genreRadarPrev,
        formatBreakdown: summary.formatBreakdown,
        topTags: summary.topTags,
        topStudios: summary.topStudios,
        scoreHistogram: summary.scoreHistogram,
        releaseDecades: summary.releaseDecades,
        heroRank: summary.heroRank,
        personaTitle: summary.personaTitle,
        personaQuote: summary.personaQuote,
        matchedHeroId: summary.matchedHeroId,
        rpgStats: summary.rpgStats,
      );
      final dedupBento = WrappedAniListMarkdownBuilder.build(
        summary: dedupSummary,
        hero: hero,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );
      expect(dedupBento, contains('#### ~~~**Top 2 Manga**~~~'));
      expect(dedupBento, isNot(contains('#### ~~~**New Manga 2026**~~~')));
    });

    test('AniListBioParser parses percentage image widths and <sub> small spans', () {
      const html = '''
<center><img width="100%" src="https://s4.anilist.co/banner.jpg"></center>
<center><a href="https://anilist.co/anime/20800"><img width="18%" src="https://s4.anilist.co/cover.jpg"></a></center>
<center><sub>✦ MANKAI WRAPPED 2026 ✦</sub></center>
''';
      final blocks = AniListBioParser.parse(rawBio: html);
      final mediaRows = blocks.whereType<BioMediaRowBlock>().toList();
      expect(mediaRows.length, 2);
      expect(mediaRows[0].images.first.widthPercent, 100.0);
      expect(mediaRows[1].images.first.widthPercent, 18.0);
      expect(mediaRows[1].images.first.linkUrl, 'https://anilist.co/anime/20800');

      final subSpans = blocks
          .whereType<BioParagraphBlock>()
          .expand((p) => p.spans.whereType<BioTextSpan>())
          .where((s) => s.small)
          .toList();
      expect(subSpans, isNotEmpty);
      expect(subSpans.first.text, contains('MANKAI WRAPPED 2026'));
    });

    test('AniListBioParser treats fenced ~~~ lines as code and matches AniList HTML output for centered headings, linked images, and spoilers', () {
      const fenced = '''~~~
### raw
~~~''';
      final fencedBlocks = AniListBioParser.parse(rawBio: fenced);
      expect(fencedBlocks.whereType<BioHeadingBlock>(), isEmpty);
      final fencedPara = fencedBlocks.whereType<BioParagraphBlock>().first;
      expect(fencedPara.spans.whereType<BioTextSpan>().every((s) => s.code), isTrue);

      const md = '''### ~~~🌸 Mankai Wrapped 2026~~~

<center><a href="https://anilist.co/anime/20800"><img width="90" src="https://s4.anilist.co/cover.jpg"></a></center>

[img95(https://s4.anilist.co/cover.jpg)](https://anilist.co/anime/20800)
~! **Line 1**
Line 2 !~''';
      final blocks = AniListBioParser.parse(rawBio: md);
      expect(
        blocks.whereType<BioHeadingBlock>().first.align,
        BioAlign.center,
      );
      final images = <BioImageItem>[];
      final spoilers = <BioTextSpan>[];

      void walkInlines(List<BioInline> spans) {
        for (final item in spans) {
          if (item is BioImageInline) images.add(item.image);
          if (item is BioTextSpan && item.spoiler) spoilers.add(item);
        }
      }

      void walkBlock(BioBlock block) {
        if (block is BioMediaRowBlock) {
          images.addAll(block.images);
        } else if (block is BioParagraphBlock) {
          walkInlines(block.spans);
        } else if (block is BioHeadingBlock) {
          walkInlines(block.spans);
        } else if (block is BioBlockquoteBlock) {
          for (final c in block.children) {
            walkBlock(c);
          }
        }
      }

      for (final b in blocks) {
        walkBlock(b);
      }

      expect(images.length, 2);
      expect(images.first.linkUrl, 'https://anilist.co/anime/20800');
      expect(images.first.widthHint, 90);
      expect(images.last.widthHint, 95);
      expect(spoilers, isNotEmpty);
      expect(spoilers.map((s) => s.text).join(), contains('Line 1'));
      expect(spoilers.map((s) => s.text).join(), contains('Line 2'));

      const anilistHtml = '''<h3><center>🌸 Mankai Wrapped 2026</center></h3>
<center><a href="https://anilist.co/anime/20800"><img width="90" src="https://s4.anilist.co/cover.jpg"></a></center>
<p><span class='markdown_spoiler'><span><strong>Line 1</strong><br />Line 2</span></span></p>''';
      final htmlBlocks = AniListBioParser.parse(bioHtml: anilistHtml);
      expect(htmlBlocks.whereType<BioHeadingBlock>().first.align, BioAlign.center);
      expect(
        htmlBlocks.whereType<BioMediaRowBlock>().first.images.first.linkUrl,
        'https://anilist.co/anime/20800',
      );
      final htmlSpoilers = htmlBlocks
          .whereType<BioParagraphBlock>()
          .expand((p) => p.spans.whereType<BioTextSpan>())
          .where((s) => s.spoiler)
          .map((s) => s.text)
          .join();
      expect(htmlSpoilers, contains('Line 1'));
      expect(htmlSpoilers, contains('Line 2'));
    });

    testWidgets(
      'WrappedPostToAniListSheet previews, switches Compact, posts to Feed, and appends to Bio on 360dp',
      (tester) async {
        final summary = WrappedCalculator.compute(_sampleRawData(), year: 2026);
        final hero = YuYuYuAssets.byId('sonoko');
        final fakeActivity = _FakeActivityRepo();
        final fakeProfile = _FakeProfileRepo(currentBio: 'My current bio 🌸');

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activityRepositoryProvider.overrideWithValue(fakeActivity),
              profileRepositoryProvider.overrideWithValue(fakeProfile),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: Scaffold(
                body: WrappedPostToAniListSheet(
                  summary: summary,
                  hero: hero,
                  titleLanguage: 'ROMAJI',
                  currentUserId: 123,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('Post Wrapped to AniList'), findsOneWidget);
        expect(find.text('Bento Full'), findsOneWidget);
        expect(find.text('Showcase'), findsOneWidget);
        expect(find.text('Compact'), findsOneWidget);
        expect(find.text('Spoiler Analytics'), findsOneWidget);

        // Toggle Spoiler Analytics in Bento Full -> wraps Analytics into one Spoiler pill
        await tester.tap(find.text('Spoiler Analytics'));
        await tester.pump();
        await tester.tap(find.text('Edit Markdown'));
        await tester.pump();
        final bentoSpoilerField = tester.widget<TextField>(find.byType(TextField));
        expect(bentoSpoilerField.controller!.text, contains('~! **📊 Taste & Analytics**'));

        // Toggle Compact & Edit Markdown
        await tester.tap(find.text('Compact'));
        await tester.pump();
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller!.text, isNot(contains('~!')));

        // Add to Bio -> Append preserves existing bio
        await tester.tap(find.text('Add to Bio'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Append to Bio'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(fakeProfile.updatedBio, startsWith('My current bio 🌸\n\n'));
        expect(fakeProfile.updatedBio, contains('MANKAI WRAPPED 2026'));

        // Re-mount sheet cleanly on a fresh Navigator to verify Post to Feed
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activityRepositoryProvider.overrideWithValue(fakeActivity),
              profileRepositoryProvider.overrideWithValue(fakeProfile),
            ],
            child: MaterialApp(
              key: const ValueKey('post_feed_app'),
              theme: AppTheme.yuyuyuTheme(),
              home: Scaffold(
                body: WrappedPostToAniListSheet(
                  summary: summary,
                  hero: hero,
                  titleLanguage: 'ROMAJI',
                  currentUserId: 123,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Post to Feed'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(fakeActivity.savedText, contains('MANKAI WRAPPED 2026'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WrappedScreen exposes Post to AniList for own authenticated profile and hides for Guest',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final raw = _sampleRawData(userId: 123);

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 1. Authenticated as user 123 -> Bento shows Post to AniList tooltip
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              wrappedRepositoryProvider.overrideWithValue(_FakeWrappedRepo(raw)),
              authControllerProvider.overrideWith(
                (ref) => _OwnAuthController(
                  ref.watch(authRepositoryProvider),
                  const UserModel(id: 123, name: 'PdBear'),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const WrappedScreen(userId: 123, userName: 'PdBear'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          find.text('Bento'),
          findsOneWidget,
          reason: 'Texts found: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList()}',
        );
        await tester.tap(find.text('Bento'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byTooltip('Post to AniList'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Guest Mode -> Post to AniList hidden
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('wrapped_guest_scope'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              wrappedRepositoryProvider.overrideWithValue(_FakeWrappedRepo(raw)),
              authControllerProvider.overrideWith(
                (ref) => _GuestAuthController(ref.watch(authRepositoryProvider)),
              ),
            ],
            child: MaterialApp(
              key: const ValueKey('wrapped_guest_app'),
              theme: AppTheme.yuyuyuTheme(),
              home: const WrappedScreen(userId: 123, userName: 'PdBear'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.text('Bento'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byTooltip('Post to AniList'), findsNothing);
      },
    );

    testWidgets(
      'AniListBioWidget renders multi-line styled spoiler as one collapsible pill',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Scaffold(
              body: AniListBioWidget(
                bio: '~! **✨ Extra Highlights**\n**Best New 2026:** Title A\n**Top Studios:** Studio B !~',
                accentColor: Colors.pink,
                alwaysExpanded: true,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Spoiler (Tap)'), findsOneWidget);
        await tester.tap(find.text('Spoiler (Tap)'));
        await tester.pump();

        expect(find.text('Spoiler (Tap)'), findsNothing);
        expect(find.textContaining('Best New 2026:', findRichText: true), findsOneWidget);
        expect(find.textContaining('Studio B', findRichText: true), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AniListBioWidget renders 460px banner, bold headings, single-row 5-poster 18% and 3-poster 106px strips, and honest inline code on 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const modernMarkup = '''
<center><img width="460" src="https://s4.anilist.co/banner.jpg"></center>

<center>✦ <b>MANKAI WRAPPED 2026</b> ✦</center>

## ~~~**PdBear • 2026 Recap**~~~

<center><b>1,048</b> Eps • <b>65</b> Done</center>

#### ~~~**Top 5 Anime**~~~

<center><a href="https://anilist.co/anime/1"><img width="18%" src="https://s4.anilist.co/1.jpg"></a> <a href="https://anilist.co/anime/2"><img width="18%" src="https://s4.anilist.co/2.jpg"></a> <a href="https://anilist.co/anime/3"><img width="18%" src="https://s4.anilist.co/3.jpg"></a> <a href="https://anilist.co/anime/4"><img width="18%" src="https://s4.anilist.co/4.jpg"></a> <a href="https://anilist.co/anime/5"><img width="18%" src="https://s4.anilist.co/5.jpg"></a></center>

#### ~~~**Best New 2026**~~~

<center><a href="https://anilist.co/anime/6"><img width="106" src="https://s4.anilist.co/6.jpg"></a> <a href="https://anilist.co/anime/7"><img width="106" src="https://s4.anilist.co/7.jpg"></a> <a href="https://anilist.co/anime/8"><img width="106" src="https://s4.anilist.co/8.jpg"></a></center>

<center><b>Drama</b> <code>▰▰▰▰</code> 100% • <b>Action</b> <code>▰▰▰▱</code> 75%</center>
''';

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AniListBioWidget(
                  bio: modernMarkup,
                  accentColor: Colors.pink,
                  alwaysExpanded: true,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.textContaining('1,048 Eps', findRichText: true), findsOneWidget);
        expect(find.textContaining('Drama', findRichText: true), findsOneWidget);
        expect(find.textContaining('▰▰▰▰', findRichText: true), findsOneWidget);

        final posterBoxes = find.byType(AspectRatio);
        expect(posterBoxes, findsNWidgets(8));
        final row1Top = tester.getTopLeft(posterBoxes.at(0)).dy;
        for (int i = 1; i < 5; i++) {
          expect(tester.getTopLeft(posterBoxes.at(i)).dy, closeTo(row1Top, 0.5));
        }
        final row2Top = tester.getTopLeft(posterBoxes.at(5)).dy;
        for (int i = 6; i < 8; i++) {
          expect(tester.getTopLeft(posterBoxes.at(i)).dy, closeTo(row2Top, 0.5));
        }
      },
    );

    testWidgets(
      'WrappedScreen starts Story autoplay on initial load and shows non-blocking cancellable year-loading UX',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final base = _sampleRawData(userId: 123);
        final multiYearRaw = WrappedRawData(
          userId: base.userId,
          userName: base.userName,
          userCreatedAt: base.userCreatedAt,
          scoreFormat: base.scoreFormat,
          animeEntries: [
            ...base.animeEntries,
            WrappedMediaEntry(
              mediaId: 30002,
              type: 'ANIME',
              format: 'TV',
              listStatus: 'COMPLETED',
              titleRomaji: 'Classic 2025 Show',
              rawScore: 88,
              normalizedScore: 88,
              globalAverageScore: 76,
              progress: 12,
              progressVolumes: 0,
              totalEpisodesOrChapters: 12,
              durationMinutes: 24,
              repeat: 0,
              isAdult: false,
              releaseYear: 2025,
              startedAt: DateTime(2025, 4, 1),
              completedAt: DateTime(2025, 4, 12),
              updatedAt: DateTime(2025, 4, 12),
              genres: const ['Slice of Life'],
              tags: const ['School'],
              studios: const ['Kyoto Animation'],
            ),
          ],
          mangaEntries: base.mangaEntries,
          activities: base.activities,
        );
        final repo = _SlowYearWrappedRepo(
          multiYearRaw,
          cachedYears: {2026},
        );

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              wrappedRepositoryProvider.overrideWithValue(repo),
              authControllerProvider.overrideWith(
                (ref) => _OwnAuthController(
                  ref.watch(authRepositoryProvider),
                  const UserModel(id: 123, name: 'PdBear'),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const WrappedScreen(userId: 123, userName: 'PdBear'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 100));

        // 1. Initial load lands on slide 1 and autoplays to slide 2 within ~6.5s
        expect(find.textContaining('1 / '), findsOneWidget);
        await tester.pump(const Duration(seconds: 6));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.textContaining('2 / '), findsOneWidget);

        // 2. Switching to uncached year 2025 shows non-blocking Hero canvas card + cancel
        repo.yearCompleter = Completer<WrappedRawData>();
        await tester.tap(find.text('2025'));
        await tester.pump();

        expect(find.text('Crafting 2025 Wrapped...'), findsOneWidget);
        expect(find.text('Back to 2026'), findsOneWidget);
        expect(find.text('Please wait...'), findsNothing);

        // Cancel returns cleanly to 2026 Story
        await tester.tap(find.text('Back to 2026'));
        await tester.pump();
        expect(find.text('Crafting 2025 Wrapped...'), findsNothing);
        expect(find.text('Mankai Wrapped 2026'), findsWidgets);

        repo.yearCompleter!.complete(multiYearRaw);
        await tester.pump();
        expect(repo.lastCancelledFlag, isTrue);

        // 3. Re-selecting 2025 and completing load starts 2025 Story & auto-advances
        repo.yearCompleter = Completer<WrappedRawData>();
        await tester.tap(find.text('2025'));
        await tester.pump();
        expect(find.text('Crafting 2025 Wrapped...'), findsOneWidget);

        repo.yearCompleter!.complete(multiYearRaw);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Crafting 2025 Wrapped...'), findsNothing);
        expect(find.textContaining('1 / '), findsOneWidget);

        await tester.pump(const Duration(seconds: 6));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.textContaining('2 / '), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
