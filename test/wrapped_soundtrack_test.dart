import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_detail/data/theme_audio_service.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_soundtrack_service.dart';
import 'package:anilist_app/features/wrapped/presentation/wrapped_screen.dart';

import 'helpers/fake_repositories.dart';
class _FakeWrappedSoundtrackService extends WrappedSoundtrackService {
  final List<WrappedSoundtrackTrack> tracks;

  _FakeWrappedSoundtrackService(this.tracks);

  @override
  Future<List<WrappedSoundtrackTrack>> fetchPlaylist(
    WrappedSummary summary, {
    required String titleLanguage,
    int maxTracks = 5,
  }) async {
    return tracks.take(maxTracks).toList();
  }
}

void main() {
  group('Wrapped Soundtrack & Mini-Playlist Tests', () {
    WrappedMediaEntry makeAnime(int id, String title, {int? releaseYear}) {
      return WrappedMediaEntry(
        mediaId: id,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: title,
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 80,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: releaseYear ?? 2026,
        genres: const ['Drama'],
        tags: const [],
        studios: const [],
      );
    }

    WrappedSummary makeSummary({
      int? year = 2026,
      required List<WrappedMediaEntry> topNewAnime,
      required List<WrappedMediaEntry> topAnime,
    }) {
      return WrappedSummary(
        year: year,
        availableYears: const [2026, 2025],
        userName: 'PdBear',
        scoreFormat: 'POINT_100',
        animeCompleted: 2,
        animeCompletedDelta: 0,
        episodesWatched: 24,
        episodesDelta: 0,
        animeDropped: 0,
        animePaused: 0,
        animeMeanScore: 90,
        hoursWatched: 10,
        daysWatched: 0.4,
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
        udonFlightsEquivalent: 0,
        fastestBingeLabel: '-',
        backlogSurvivorLabel: '-',
        oldestTitleLabel: '-',
        newestTitleLabel: '-',
        daysActive: 10,
        totalDaysInPeriod: 365,
        mostActiveDayLabel: '-',
        statusPostsCount: 0,
        messagesReceivedCount: 0,
        listActivityCount: 0,
        biggestFanName: '-',
        sociabilityLabel: 'Calm',
        purificationLabel: 'Clean',
        topAnime: topAnime,
        topNewAnime: topNewAnime,
        topManga: const [],
        monthlyActivityCurrent: List.filled(12, 0),
        monthlyActivityPrev: List.filled(12, 0),
        peakMonthLabel: '-',
        peakMonthCount: 0,
        quietMonthLabel: '-',
        quietMonthCount: 0,
        radarAxes: const ['Action'],
        genreRadarCurrent: const [50],
        genreRadarPrev: const [0],
        formatBreakdown: const [],
        topTags: const [],
        topStudios: const [],
        scoreHistogram: List.filled(10, 0),
        releaseDecades: const {},
        heroRank: 'S',
        personaTitle: 'Hero',
        personaQuote: 'Quote',
        matchedHeroId: 'yuna',
        rpgStats: const [],
      );
    }

    test('buildPlaylistFromRaw prioritizes new anime OP -> ED, falls back to top anime, and skips inserts/dubs', () {
      final new1 = makeAnime(101, 'New Anime A', releaseYear: 2026);
      final new2 = makeAnime(102, 'New Anime B', releaseYear: 2026);
      final top1 = makeAnime(201, 'Top Anime Classic', releaseYear: 2014);

      final rawItems = [
        // Insert & Dub should be ignored
        {
          'linked_ids': {'anilist': 101},
          'songType': 'Insert Song',
          'songName': 'Insert Track',
          'songArtist': 'Artist I',
          'audio': 'ins.mp3',
        },
        {
          'linked_ids': {'anilist': 101},
          'songType': 'Opening 1',
          'songName': 'Dub OP',
          'songArtist': 'Dub Artist',
          'isDub': true,
          'audio': 'dub.mp3',
        },
        // New Anime A has ED 1 only
        {
          'linked_ids': {'anilist': 101},
          'songType': 'Ending 1',
          'songName': 'New A ED',
          'songArtist': 'Artist A',
          'audio': 'new_a_ed.mp3',
        },
        // New Anime B has OP 1
        {
          'linked_ids': {'anilist': 102},
          'songType': 'Opening 1',
          'songName': 'New B OP',
          'songArtist': 'Artist B',
          'audio': 'new_b_op.mp3',
        },
        // Top Anime Classic has OP 1 (used as fallback after new anime themes)
        {
          'linked_ids': {'anilist': 201},
          'songType': 'Opening 1',
          'songName': 'Top Classic OP',
          'songArtist': 'Artist T',
          'audio': 'top_op.mp3',
        },
      ];

      final yearSummary = makeSummary(
        year: 2026,
        topNewAnime: [new1, new2],
        topAnime: [top1, new1],
      );
      final yearPlaylist = WrappedSoundtrackService.buildPlaylistFromRaw(
        summary: yearSummary,
        rawItems: rawItems,
        maxTracks: 5,
      );

      expect(yearPlaylist.map((t) => t.songName).toList(), [
        'New B OP',
        'New A ED',
        'Top Classic OP',
      ]);
      expect(yearPlaylist[0].fromNewAnime, isTrue);
      expect(yearPlaylist[2].fromNewAnime, isFalse);

      // When topNewAnime has no songs, fallback immediately plays topAnime OP
      final fallbackSummary = makeSummary(
        year: 2026,
        topNewAnime: [makeAnime(999, 'Empty New Anime')],
        topAnime: [top1],
      );
      final fallbackPlaylist = WrappedSoundtrackService.buildPlaylistFromRaw(
        summary: fallbackSummary,
        rawItems: rawItems,
        maxTracks: 5,
      );
      expect(fallbackPlaylist.map((t) => t.songName).toList(), ['Top Classic OP']);

      // All-Time (year: null) puts topAnime before topNewAnime
      final allTimeSummary = makeSummary(
        year: null,
        topNewAnime: [new2],
        topAnime: [top1, new2],
      );
      final allTimePlaylist = WrappedSoundtrackService.buildPlaylistFromRaw(
        summary: allTimeSummary,
        rawItems: rawItems,
        maxTracks: 5,
      );
      expect(allTimePlaylist.first.songName, 'Top Classic OP');
    });

    testWidgets('WrappedScreen auto-plays with fade-in, supports Next, auto-advance, Pause, and Mini-Playlist sheet', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = FakeWrappedRepository(buildSampleWrappedRaw());

      const tracks = [
        WrappedSoundtrackTrack(
          trackId: 'wrapped:20517:OP 1:Hoshi to Hana',
          mediaId: 20517,
          animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
          songName: 'Hoshi to Hana',
          artist: 'Sanshuu Chuugaku Yuusha-bu',
          shortBadge: 'OP 1',
          isOpening: true,
          fromNewAnime: true,
          audioUrls: ['https://eudist.animemusicquiz.com/op1.mp3'],
        ),
        WrappedSoundtrackTrack(
          trackId: 'wrapped:20517:ED 1:Aurora Days',
          mediaId: 20517,
          animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
          songName: 'Aurora Days',
          artist: 'Sanshuu Chuugaku Yuusha-bu',
          shortBadge: 'ED 1',
          isOpening: false,
          fromNewAnime: true,
          audioUrls: ['https://eudist.animemusicquiz.com/ed1.mp3'],
        ),
        WrappedSoundtrackTrack(
          trackId: 'wrapped:20800:OP 1:Egao no Kimi e',
          mediaId: 20800,
          animeTitle: 'Washio Sumi',
          songName: 'Egao no Kimi e',
          artist: 'Suzuko Mimori',
          shortBadge: 'OP 1',
          isOpening: true,
          fromNewAnime: false,
          audioUrls: ['https://eudist.animemusicquiz.com/op2.mp3'],
        ),
      ];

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
            wrappedRepositoryProvider.overrideWithValue(fakeRepo),
            wrappedSoundtrackServiceProvider.overrideWithValue(
              _FakeWrappedSoundtrackService(tracks),
            ),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticGuestController(repo);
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

      // Auto-plays track 1 with fade-in & softer background volume
      final playCalls = methodCalls.where((c) => c.method == 'play').toList();
      expect(playCalls, isNotEmpty);
      final firstArgs = Map<String, dynamic>.from(playCalls.first.arguments as Map);
      expect(firstArgs['trackId'], tracks[0].trackId);
      expect(firstArgs['fadeInMs'] as int, greaterThan(0));
      expect(firstArgs['volume'] as double, lessThan(1.0));

      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);

      // Tap Next track -> advances to Track 2
      await tester.tap(find.byTooltip('Next track'));
      await tester.pump();
      expect(find.text('Aurora Days'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);

      // Simulate native track completion -> auto-advances to Track 3
      final codec = const StandardMethodCodec();
      await messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onStateChanged', {
            'trackId': tracks[1].trackId,
            'status': 'completed',
          }),
        ),
        (_) {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Egao no Kimi e'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);

      // Tap queue pill -> opens Mini-Playlist Bottom Sheet & switch back to Track 1
      await tester.tap(find.text('3/3'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Wrapped Soundtrack'), findsOneWidget);
      expect(find.text('3 tracks'), findsOneWidget);

      await tester.tap(find.text('Hoshi to Hana').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('1/3'), findsOneWidget);

      // Pause stops auto-advance
      await tester.tap(find.byTooltip('Pause soundtrack'));
      await tester.pump();
      expect(methodCalls.any((c) => c.method == 'pause'), isTrue);
    });
  });
}
