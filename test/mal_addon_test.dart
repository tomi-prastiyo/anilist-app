import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/api_constants.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/anime_songs/data/anime_songs_repository.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/mal_addon/data/mal_api_client.dart';
import 'package:anilist_app/features/mal_addon/data/mal_models.dart';
import 'package:anilist_app/features/mal_addon/data/mal_sync_diff_engine.dart';
import 'package:anilist_app/features/mal_addon/data/mal_sync_mapper.dart';
import 'package:anilist_app/features/mal_addon/data/mal_sync_queue.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_addon_controller.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_addon_settings_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_catalog_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_media_detail_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_sync_center_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/widgets/mal_dual_score_badge.dart';
import 'package:anilist_app/features/mal_addon/presentation/widgets/mal_entry_editor_sheet.dart';
import 'package:anilist_app/features/media_detail/data/media_detail_repository.dart';
import 'package:anilist_app/features/media_detail/presentation/widgets/media_theme_songs_card.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/settings/presentation/settings_screen.dart';

import 'helpers/fake_repositories.dart';
void main() {
  group('MAL Add-On (Fase 1) Tests', () {
    test('MalSyncMapper maps Anime/Manga statuses, 5 score scales, and dates accurately', () {
      expect(MalSyncMapper.mapAniListStatusToMal('CURRENT', isManga: false), 'watching');
      expect(MalSyncMapper.mapAniListStatusToMal('CURRENT', isManga: true), 'reading');
      expect(MalSyncMapper.mapAniListStatusToMal('REPEATING', isManga: false), 'watching');
      expect(MalSyncMapper.mapAniListStatusToMal('COMPLETED', isManga: true), 'completed');
      expect(MalSyncMapper.mapAniListStatusToMal('PAUSED', isManga: false), 'on_hold');
      expect(MalSyncMapper.mapAniListStatusToMal('DROPPED', isManga: true), 'dropped');
      expect(MalSyncMapper.mapAniListStatusToMal('PLANNING', isManga: false), 'plan_to_watch');
      expect(MalSyncMapper.mapAniListStatusToMal('PLANNING', isManga: true), 'plan_to_read');

      expect(MalSyncMapper.isRepeatingStatus('REPEATING'), isTrue);
      expect(MalSyncMapper.isRepeatingStatus('CURRENT'), isFalse);

      expect(MalSyncMapper.convertAniListScoreToMal(null, scoreFormat: 'POINT_100'), 0);
      expect(MalSyncMapper.convertAniListScoreToMal(0, scoreFormat: 'POINT_100'), 0);
      expect(MalSyncMapper.convertAniListScoreToMal(85, scoreFormat: 'POINT_100'), 9);
      expect(MalSyncMapper.convertAniListScoreToMal(8.5, scoreFormat: 'POINT_10_DECIMAL'), 9);
      expect(MalSyncMapper.convertAniListScoreToMal(8, scoreFormat: 'POINT_10'), 8);
      expect(MalSyncMapper.convertAniListScoreToMal(4, scoreFormat: 'POINT_5'), 8);
      expect(MalSyncMapper.convertAniListScoreToMal(1, scoreFormat: 'POINT_3'), 3);
      expect(MalSyncMapper.convertAniListScoreToMal(2, scoreFormat: 'POINT_3'), 6);
      expect(MalSyncMapper.convertAniListScoreToMal(3, scoreFormat: 'POINT_3'), 9);

      expect(
        MalSyncMapper.formatFuzzyDateForMal({'year': 2026, 'month': 4, 'day': 5}),
        '2026-04-05',
      );
      expect(
        MalSyncMapper.formatFuzzyDateForMal({'year': 2026, 'month': 4, 'day': null}),
        isNull,
      );

      final animePatch = MalSyncMapper.buildMalPatchBody(
        isManga: false,
        status: 'REPEATING',
        progress: 7,
        malScore: 9,
        repeat: 2,
        startedAt: {'year': 2026, 'month': 1, 'day': 2},
        completedAt: {'year': 2026, 'month': 3, 'day': 15},
      );
      expect(animePatch['status'], 'watching');
      expect(animePatch['is_rewatching'], isTrue);
      expect(animePatch['num_watched_episodes'], 7);
      expect(animePatch['num_times_rewatched'], 2);
      expect(animePatch['score'], 9);
      expect(animePatch['start_date'], '2026-01-02');
      expect(animePatch['finish_date'], '2026-03-15');

      final mangaPatch = MalSyncMapper.buildMalPatchBody(
        isManga: true,
        status: 'CURRENT',
        progress: 42,
        progressVolumes: 6,
      );
      expect(mangaPatch['status'], 'reading');
      expect(mangaPatch['is_rereading'], isFalse);
      expect(mangaPatch['num_chapters_read'], 42);
      expect(mangaPatch['num_volumes_read'], 6);
    });

    test('MalApiClient builds PKCE plain authorization URI and valid verifier', () {
      final verifier = MalApiClient.generateCodeVerifier();
      expect(verifier.length, 128);
      expect(RegExp(r'^[A-Za-z0-9\-._~]+$').hasMatch(verifier), isTrue);

      final uri = MalApiClient.buildAuthorizationUri(
        codeVerifier: verifier,
        state: 'mankaiState123',
      );
      expect(uri.host, 'myanimelist.net');
      expect(uri.path, '/v1/oauth2/authorize');
      expect(uri.queryParameters['client_id'], ApiConstants.malClientId);
      expect(uri.queryParameters['redirect_uri'], ApiConstants.malRedirectUri);
      expect(uri.queryParameters['code_challenge'], verifier);
      expect(uri.queryParameters['code_challenge_method'], 'plain');
      expect(uri.queryParameters['response_type'], 'code');
    });

    test('MalSyncQueueStore deduplicates by mediaType+malId and round-trips JSON', () {
      const t1 = MalSyncTask(
        action: 'upsert',
        mediaType: 'ANIME',
        malId: 25519,
        title: 'Yuuki Yuuna',
        fields: {'num_watched_episodes': 4},
        enqueuedAtEpochSec: 1000,
      );
      const t2 = MalSyncTask(
        action: 'upsert',
        mediaType: 'ANIME',
        malId: 25519,
        title: 'Yuuki Yuuna',
        fields: {'num_watched_episodes': 5},
        enqueuedAtEpochSec: 1020,
      );
      const tManga = MalSyncTask(
        action: 'upsert',
        mediaType: 'MANGA',
        malId: 25519,
        title: 'Manga Same ID',
        fields: {'num_chapters_read': 2},
        enqueuedAtEpochSec: 1030,
      );

      var queue = MalSyncQueueStore.upsertTask(const [], t1);
      queue = MalSyncQueueStore.upsertTask(queue, t2);
      queue = MalSyncQueueStore.upsertTask(queue, tManga);
      expect(queue.length, 2);

      final decoded = MalSyncQueueStore.decode(MalSyncQueueStore.encode(queue));
      expect(decoded.length, 2);
      expect(decoded.first.fields['num_watched_episodes'], 5);
      expect(decoded.last.mediaType, 'MANGA');
    });

    test('MalAddonController defaults OFF, mirrors updates, skips null idMal & queues errors for retry', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final fakeSecure = _FakeMalSecureStorage();
      final fakeApi = _FakeMalApiClient(fakeSecure);
      final controller = MalAddonController(
        storage,
        fakeSecure,
        fakeApi,
        hydrateToken: false,
      );

      expect(controller.state.enabled, isFalse);
      expect(controller.state.isConnected, isFalse);

      // Should skip cleanly when disabled
      await controller.mirrorEntrySaved(
        mediaType: 'ANIME',
        malId: 25519,
        title: 'Yuuki Yuuna',
        progress: 3,
      );
      expect(fakeApi.patchCalls.length, 0);

      // Connect OAuth
      final err = await controller.completeOAuthLogin(
        code: 'auth_code',
        codeVerifier: 'verifier_value',
      );
      expect(err, isNull);
      expect(controller.state.enabled, isTrue);
      expect(controller.state.isConnected, isTrue);
      expect(controller.state.username, 'PdBearMAL');

      // Missing idMal should skip without error or API call
      await controller.mirrorEntrySaved(
        mediaType: 'ANIME',
        malId: null,
        title: 'Donghua Without MAL',
        progress: 2,
      );
      expect(fakeApi.patchCalls.length, 0);
      expect(controller.state.lastSyncSummary, contains('Skipped'));

      // Live mirror succeeds
      await controller.mirrorEntrySaved(
        mediaType: 'ANIME',
        malId: 25519,
        title: 'Yuuki Yuuna',
        status: 'CURRENT',
        progress: 6,
        rawScore: 90,
        scoreFormat: 'POINT_100',
      );
      expect(fakeApi.patchCalls.length, 1);
      expect(fakeApi.patchCalls.first['num_watched_episodes'], 6);
      expect(fakeApi.patchCalls.first['score'], 9);
      expect(controller.state.pendingQueue, isEmpty);

      // Simulate MAL offline -> enqueues without throwing
      fakeApi.shouldFail = true;
      await controller.mirrorEntrySaved(
        mediaType: 'ANIME',
        malId: 25519,
        title: 'Yuuki Yuuna',
        status: 'CURRENT',
        progress: 7,
      );
      expect(controller.state.pendingQueue.length, 1);
      expect(controller.state.pendingQueue.first.fields['num_watched_episodes'], 7);

      // Recover & retry queue
      fakeApi.shouldFail = false;
      final retryRes = await controller.retryPendingQueue(spacing: Duration.zero);
      expect(retryRes.synced, 1);
      expect(retryRes.failed, 0);
      expect(controller.state.pendingQueue, isEmpty);
      expect(fakeApi.patchCalls.length, 2);

      // MediaListRepository query includes idMal
      expect(MediaListRepository.mediaListCollectionQuery, contains('idMal'));
    });

    testWidgets('SettingsScreen shows ADD-ONS MyAnimeList tile & MalAddonSettingsScreen toggles cleanly on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              return StaticAuthController(ref.watch(authRepositoryProvider));
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.scrollUntilVisible(
        find.text('ADD-ONS'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('ADD-ONS'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('settings_mal_addon_tile')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('MyAnimeList (MAL)'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('settings_mal_addon_tile')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(MalAddonSettingsScreen), findsOneWidget);
      expect(find.text('MyAnimeList Add-on'), findsOneWidget);
      expect(find.text('Enable MyAnimeList Add-on'), findsOneWidget);

      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Connect MyAnimeList Account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MAL Add-On (Fase 2) Tests', () {
    test('MalSyncMapper reverse helpers map MAL status, 5 score scales, and fuzzy dates accurately', () {
      expect(MalSyncMapper.mapMalStatusToAniList('watching'), 'CURRENT');
      expect(MalSyncMapper.mapMalStatusToAniList('reading'), 'CURRENT');
      expect(
        MalSyncMapper.mapMalStatusToAniList('completed', isRepeating: true),
        'REPEATING',
      );
      expect(MalSyncMapper.mapMalStatusToAniList('on_hold'), 'PAUSED');
      expect(MalSyncMapper.mapMalStatusToAniList('dropped'), 'DROPPED');
      expect(MalSyncMapper.mapMalStatusToAniList('plan_to_watch'), 'PLANNING');

      expect(
        MalSyncMapper.convertMalScoreToAniList(0, scoreFormat: 'POINT_100'),
        0.0,
      );
      expect(
        MalSyncMapper.convertMalScoreToAniList(8, scoreFormat: 'POINT_100'),
        80.0,
      );
      expect(
        MalSyncMapper.convertMalScoreToAniList(9, scoreFormat: 'POINT_10_DECIMAL'),
        9.0,
      );
      expect(
        MalSyncMapper.convertMalScoreToAniList(8, scoreFormat: 'POINT_5'),
        4.0,
      );
      expect(
        MalSyncMapper.convertMalScoreToAniList(9, scoreFormat: 'POINT_3'),
        3.0,
      );

      expect(
        MalSyncMapper.parseMalDateToFuzzy('2025-04-12'),
        {'year': 2025, 'month': 4, 'day': 12},
      );
      expect(
        MalSyncMapper.parseMalDateToFuzzy('2025-04'),
        {'year': 2025, 'month': 4},
      );
      expect(MalSyncMapper.parseMalDateToFuzzy(''), isNull);
    });

    test('MalSyncDiffEngine classifies inSync, conflict, anilistOnly, malOnlyImportable, and malOnlyExclusive + deduplicates custom lists', () {
      final anilistGroups = <Map<String, dynamic>>[
        {
          'name': 'Watching',
          'isCustomList': false,
          'status': 'CURRENT',
          'entries': [
            {
              'id': 1,
              'status': 'CURRENT',
              'progress': 6,
              'score': 80,
              'media': {
                'id': 20800,
                'idMal': 25519,
                'title': {'userPreferred': 'Yuuki Yuuna'},
              },
            },
            {
              'id': 2,
              'status': 'COMPLETED',
              'progress': 12,
              'score': 90,
              'media': {
                'id': 21000,
                'idMal': 30001,
                'title': {'userPreferred': 'Matched Anime'},
              },
            },
            {
              'id': 3,
              'status': 'PLANNING',
              'progress': 0,
              'score': 0,
              'media': {
                'id': 22000,
                'idMal': 40001,
                'title': {'userPreferred': 'AniList Only Show'},
              },
            },
            {
              'id': 4,
              'status': 'CURRENT',
              'progress': 3,
              'score': 0,
              'media': {
                'id': 99001,
                'idMal': null,
                'title': {'userPreferred': 'No MAL ID Show'},
              },
            },
          ],
        },
        {
          'name': 'Hero Favorites',
          'isCustomList': true,
          'status': 'COMPLETED',
          'entries': [
            {
              'id': 2,
              'status': 'COMPLETED',
              'progress': 12,
              'score': 90,
              'media': {
                'id': 21000,
                'idMal': 30001,
                'title': {'userPreferred': 'Matched Anime'},
              },
            },
          ],
        },
      ];

      final malEntries = <MalListEntry>[
        const MalListEntry(
          malId: 25519,
          isManga: false,
          title: 'Yuuki Yuuna',
          listStatus: 'watching',
          progress: 4,
          score: 9,
        ),
        const MalListEntry(
          malId: 30001,
          isManga: false,
          title: 'Matched Anime',
          listStatus: 'completed',
          progress: 13,
          score: 9,
        ),
        const MalListEntry(
          malId: 50001,
          isManga: false,
          title: 'Importable MAL Anime',
          listStatus: 'completed',
          progress: 24,
          score: 8,
        ),
        const MalListEntry(
          malId: 9874,
          isManga: false,
          title: 'Gensou Mangekyou: The Memories of Phantasm',
          listStatus: 'watching',
          progress: 10,
          score: 8,
        ),
      ];

      final report = MalSyncDiffEngine.compute(
        anilistGroups: anilistGroups,
        malEntries: malEntries,
        isManga: false,
        scoreFormat: 'POINT_100',
        resolvedAniListByMalId: {
          50001: {
            'id': 77777,
            'idMal': 50001,
            'title': {'userPreferred': 'Importable MAL Anime'},
          },
        },
      );

      expect(report.inSyncCount, 1);
      expect(report.skippedNoMalIdCount, 1);
      expect(report.conflicts.length, 1);
      expect(report.conflicts.first.malId, 25519);
      expect(report.conflicts.first.diffReasons, contains('Ep: 6 vs 4'));
      expect(report.conflicts.first.diffReasons, contains('Score: 8 vs 9'));

      // Active episode diffs can still be muted explicitly via compareProgress: false.
      final withoutProgress = MalSyncDiffEngine.compute(
        anilistGroups: anilistGroups,
        malEntries: malEntries,
        isManga: false,
        scoreFormat: 'POINT_100',
        compareProgress: false,
      );
      expect(withoutProgress.inSyncCount, 1);
      expect(
        withoutProgress.conflicts.first.diffReasons,
        isNot(contains('Ep: 6 vs 4')),
      );
      expect(withoutProgress.conflicts.first.diffReasons, contains('Score: 8 vs 9'));

      expect(report.anilistOnly.length, 1);
      expect(report.anilistOnly.first.malId, 40001);

      expect(report.malOnlyImportable.length, 1);
      expect(report.malOnlyImportable.first.anilistMediaId, 77777);

      expect(report.malOnlyExclusive.length, 1);
      expect(report.malOnlyExclusive.first.malId, 9874);
    });

    testWidgets('MalDualScoreBadge and MalStatsComparisonCard stay hidden when OFF and render cleanly on 360dp when ON', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeMalApi = _FakeMalApiClient(_FakeMalSecureStorage())
        ..fakeStats = const MalMediaStats(
          malId: 25519,
          isManga: false,
          mean: 7.48,
          rank: 1942,
          numListUsers: 225000,
        );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            malApiClientProvider.overrideWithValue(fakeMalApi),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(
              body: Column(
                children: [
                  MalDualScoreBadge(malId: 25519, isManga: false),
                  MalStatsComparisonCard(
                    malId: 25519,
                    isManga: false,
                    anilistAverageScore: 73,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('mal_dual_score_badge')), findsNothing);
      expect(
        find.byKey(const ValueKey('mal_stats_comparison_card')),
        findsNothing,
      );

      // Enable MAL Add-on -> Dual score badge & comparison card render cleanly
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyMalAddonEnabled: true,
      });
      final prefsOn = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefsOn),
            malApiClientProvider.overrideWithValue(fakeMalApi),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    MalDualScoreBadge(malId: 25519, isManga: false),
                    SizedBox(height: 12),
                    MalStatsComparisonCard(
                      malId: 25519,
                      isManga: false,
                      anilistAverageScore: 73,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('mal_dual_score_badge')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mal_stats_comparison_card')),
        findsOneWidget,
      );
      expect(find.text('7.48 / 10'), findsOneWidget);
      expect(find.text('#1942'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MalSyncCenterScreen renders diff summary and tabs without overflow on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyMalAddonEnabled: true,
        LocalStorageService.keyMalUsername: 'TomiPr',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeMalApi = _FakeMalApiClient(_FakeMalSecureStorage().._access = 'tok')
        ..fakeUserList = const [
          MalListEntry(
            malId: 25519,
            isManga: false,
            title: 'Yuuki Yuuna wa Yuusha de Aru',
            listStatus: 'on_hold',
            progress: 4,
            score: 9,
          ),
          MalListEntry(
            malId: 9874,
            isManga: false,
            title: 'Gensou Mangekyou: The Memories of Phantasm',
            listStatus: 'watching',
            progress: 12,
            score: 8,
          ),
        ];

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageServiceProvider.overrideWithValue(
              _FakeMalSecureStorage().._access = 'tok',
            ),
            malApiClientProvider.overrideWithValue(fakeMalApi),
            mediaListRepositoryProvider.overrideWithValue(
              _FakeFase2MediaListRepository(),
            ),
            authControllerProvider.overrideWith((ref) {
              return StaticAuthController(ref.watch(authRepositoryProvider));
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const MalSyncCenterScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('MAL Sync Center'), findsOneWidget);
      expect(find.text('Conflicts: 1'), findsOneWidget);
      expect(find.text('MAL-Only: 1'), findsOneWidget);
      expect(find.text('Yuuki Yuuna wa Yuusha de Aru'), findsOneWidget);
      expect(find.text('Push → MAL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MalCatalogScreen searches MAL-only Gensou Mangekyou and opens MalEntryEditorBottomSheet cleanly on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyMalAddonEnabled: true,
        LocalStorageService.keyMalUsername: 'TomiPr',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeMalApi = _FakeMalApiClient(_FakeMalSecureStorage().._access = 'tok')
        ..fakeSearchResults = const [
          MalListEntry(
            malId: 9874,
            isManga: false,
            title: 'Gensou Mangekyou: The Memories of Phantasm',
            mediaType: 'ova',
            meanScore: 7.75,
            totalEpisodes: 18,
          ),
        ];

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageServiceProvider.overrideWithValue(
              _FakeMalSecureStorage().._access = 'tok',
            ),
            malApiClientProvider.overrideWithValue(fakeMalApi),
            mediaListRepositoryProvider.overrideWithValue(
              _FakeFase2MediaListRepository(),
            ),
            authControllerProvider.overrideWith((ref) {
              return StaticAuthController(ref.watch(authRepositoryProvider));
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const MalCatalogScreen(
              initialTab: 1,
              initialQuery: 'Gensou Mangekyou',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.text('Gensou Mangekyou: The Memories of Phantasm'),
        findsWidgets,
      );
      expect(find.text('Add to MAL'), findsOneWidget);

      await tester.tap(find.text('Add to MAL'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(MalEntryEditorBottomSheet), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Watching'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('MalMediaDetail.fromJson and MalApiClient.formatError parse full MAL metadata and readable Dio errors', () {
      final detail = MalMediaDetail.fromJson(
        {
          'id': 55315,
          'title': 'Gensou Mangekyou: The Memories of Phantasm',
          'alternative_titles': {
            'en': 'Touhou Fantasy Kaleidoscope: The Memories of Phantasm',
            'ja': '幻想万華鏡',
            'synonyms': ['Memories of Phantasm'],
          },
          'start_date': '2011-08-12',
          'end_date': '2026-05-04',
          'synopsis': 'Touhou doujin anime series.',
          'mean': 7.68,
          'rank': 1545,
          'popularity': 6877,
          'num_list_users': 12306,
          'media_type': 'ova',
          'status': 'finished_airing',
          'genres': [
            {'id': 10, 'name': 'Fantasy'},
          ],
          'studios': [
            {'id': 3068, 'name': 'Manpuku Jinja'},
          ],
          'num_episodes': 20,
          'average_episode_duration': 960,
          'start_season': {'year': 2011, 'season': 'summer'},
          'source': 'game',
          'rating': 'pg_13',
          'related_anime': [
            {
              'node': {'id': 9874, 'title': 'Musou Kakyou'},
              'relation_type_formatted': 'Alternative setting',
            },
          ],
          'my_list_status': {
            'status': 'watching',
            'score': 8,
            'num_episodes_watched': 18,
          },
        },
        isManga: false,
      );

      expect(detail.malId, 55315);
      expect(detail.studios, ['Manpuku Jinja']);
      expect(detail.genres, ['Fantasy']);
      expect(detail.related.length, 1);
      expect(detail.related.first.malId, 9874);
      expect(detail.listEntry.progress, 18);

      final timeoutErr = DioException(
        requestOptions: RequestOptions(path: '/users/@me/animelist'),
        type: DioExceptionType.receiveTimeout,
      );
      expect(
        MalApiClient.formatError(timeoutErr),
        contains('Request timed out'),
      );

      final httpErr = DioException(
        requestOptions: RequestOptions(path: '/anime/1/my_list_status'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/anime/1/my_list_status'),
          statusCode: 400,
          data: {'message': 'Invalid status'},
        ),
      );
      expect(
        MalApiClient.formatError(httpErr),
        'MAL HTTP 400: Invalid status',
      );
      expect(MalApiClient.isRateLimitError(httpErr), isFalse);

      final http307Err = DioException(
        requestOptions: RequestOptions(path: '/anime/1/my_list_status'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/anime/1/my_list_status'),
          statusCode: 307,
          data: '<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01//EN"><html></html>',
        ),
      );
      expect(MalApiClient.isRateLimitError(http307Err), isTrue);
      expect(
        MalApiClient.formatError(http307Err),
        contains('Rate limited by MyAnimeList (HTTP 307)'),
      );
      expect(MalApiClient.formatError(http307Err), isNot(contains('<!DOCTYPE')));
    });

    test('AnimeSongsRepository.parseRawSongs preserves malId for MAL-only songs with unique trackIds', () {
      final parsed = AnimeSongsRepository.parseRawSongs(
        const [
          {
            'animeENName': 'Gensou Mangekyou: The Memories of Phantasm',
            'animeJPName': 'Gensou Mangekyou: The Memories of Phantasm',
            'animeVintage': 'Summer 2011',
            'linked_ids': {
              'myanimelist': 55315,
              'anilist': null,
            },
            'songType': 'Opening 1',
            'songName': 'Iro wa Nioedo Chirinuru o',
            'songArtist': 'Yuuhei Satellite feat. senya',
            'audio': 'rs22yzprlq12ghxe.mp3',
            'HQ': 'tjwnuxk7egjjhs09.webm',
            'isDub': false,
          },
          {
            'animeENName': 'Touhou Musou Kakyou',
            'animeJPName': 'Touhou Musou Kakyou',
            'animeVintage': 'Fall 2008',
            'linked_ids': {
              'myanimelist': 9874,
              'anilist': null,
            },
            'songType': 'Opening 1',
            'songName': 'Soko ni Aru Mono',
            'songArtist': 'TOKINE',
            'audio': '4wl3wl.mp3',
            'HQ': null,
            'MQ': 'j2ikubeoj50k7cg1.webm',
            'isDub': false,
          },
        ],
      );

      expect(parsed.length, 2);
      expect(parsed[0].anilistId, isNull);
      expect(parsed[0].malId, 55315);
      expect(parsed[0].trackId, contains('mal55315'));
      expect(parsed[1].malId, 9874);
      expect(parsed[1].trackId, contains('mal9874'));
    });

    testWidgets('MalMediaDetailScreen renders full MAL metadata, genres, studios, related, and MediaThemeSongsCard on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyMalAddonEnabled: true,
        LocalStorageService.keyMalUsername: 'TomiPr',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeMalApi = _FakeMalApiClient(_FakeMalSecureStorage().._access = 'tok')
        ..fakeDetail = MalMediaDetail.fromJson(
          {
            'id': 55315,
            'title': 'Gensou Mangekyou: The Memories of Phantasm',
            'alternative_titles': {
              'en': 'Touhou Fantasy Kaleidoscope',
              'ja': '幻想万華鏡',
              'synonyms': <String>[],
            },
            'start_date': '2011-08-12',
            'synopsis': 'Touhou doujin animation across Gensokyo incidents.',
            'mean': 7.68,
            'rank': 1545,
            'popularity': 6877,
            'num_list_users': 12306,
            'media_type': 'ova',
            'status': 'finished_airing',
            'genres': [
              {'id': 10, 'name': 'Fantasy'},
            ],
            'studios': [
              {'id': 3068, 'name': 'Manpuku Jinja'},
            ],
            'num_episodes': 20,
            'average_episode_duration': 960,
            'start_season': {'year': 2011, 'season': 'summer'},
            'source': 'game',
            'rating': 'pg_13',
            'related_anime': [
              {
                'node': {'id': 9874, 'title': 'Musou Kakyou'},
                'relation_type_formatted': 'Alternative setting',
              },
            ],
            'my_list_status': {
              'status': 'watching',
              'score': 8,
              'num_episodes_watched': 18,
            },
          },
          isManga: false,
        );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageServiceProvider.overrideWithValue(
              _FakeMalSecureStorage().._access = 'tok',
            ),
            malApiClientProvider.overrideWithValue(fakeMalApi),
            mediaDetailRepositoryProvider.overrideWithValue(
              _FakeMalThemeMediaDetailRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const MalMediaDetailScreen(malId: 55315, isManga: false),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.text('Gensou Mangekyou: The Memories of Phantasm'),
        findsWidgets,
      );
      expect(find.text('Watching • Ep 18 / 20'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Fantasy'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Manpuku Jinja'), findsOneWidget);
      expect(find.text('Fantasy'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(MediaThemeSongsCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Iro wa Nioedo Chirinuru o'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MalSyncCenterScreen filters diff by title search, Score Only conflict chip, and shows Batch 25 on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyMalAddonEnabled: true,
        LocalStorageService.keyMalUsername: 'TomiPr',
      });
      final prefs = await SharedPreferences.getInstance();
      final malList = <MalListEntry>[
        const MalListEntry(
          malId: 25519,
          isManga: false,
          title: 'Yuuki Yuuna wa Yuusha de Aru',
          listStatus: 'on_hold',
          progress: 4,
          score: 9,
        ),
        for (var i = 1; i <= 26; i++)
          MalListEntry(
            malId: 60000 + i,
            isManga: false,
            title: 'Score Conflict Anime $i',
            listStatus: 'completed',
            progress: 12,
            score: 0,
          ),
      ];
      final fakeMalApi = _FakeMalApiClient(_FakeMalSecureStorage().._access = 'tok')
        ..fakeUserList = malList;

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageServiceProvider.overrideWithValue(
              _FakeMalSecureStorage().._access = 'tok',
            ),
            malApiClientProvider.overrideWithValue(fakeMalApi),
            mediaListRepositoryProvider.overrideWithValue(
              _FakeManyConflictsMediaListRepository(),
            ),
            authControllerProvider.overrideWith((ref) {
              return StaticAuthController(ref.watch(authRepositoryProvider));
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const MalSyncCenterScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Push 25 → MAL'), findsOneWidget);
      await tester.tap(find.text('Score Only'));
      await tester.pump();
      expect(find.text('Score Conflict Anime 1'), findsOneWidget);
      expect(find.text('Yuuki Yuuna wa Yuusha de Aru'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('mal_sync_search_input')),
        'Anime 26',
      );
      await tester.pump();
      expect(find.text('Score Conflict Anime 26'), findsOneWidget);
      expect(find.text('Score Conflict Anime 1'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeMalSecureStorage extends SecureStorageService {
  String? _access;
  String? _refresh;
  int? _expires;

  @override
  Future<void> saveMalTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresAtEpochSec,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
    _expires = expiresAtEpochSec;
  }

  @override
  Future<String?> getMalAccessToken() async => _access;

  @override
  Future<String?> getMalRefreshToken() async => _refresh;

  @override
  Future<int?> getMalTokenExpiresAt() async => _expires;

  @override
  Future<void> clearMalTokens() async {
    _access = null;
    _refresh = null;
    _expires = null;
  }
}

class _FakeMalApiClient extends MalApiClient {
  bool shouldFail = false;
  MalMediaStats? fakeStats;
  MalMediaDetail? fakeDetail;
  List<MalListEntry> fakeUserList = const [];
  List<MalListEntry> fakeSearchResults = const [];
  final List<Map<String, dynamic>> patchCalls = [];
  final List<(bool, int)> deleteCalls = [];

  _FakeMalApiClient(super.secureStorage);

  @override
  Future<MalMediaDetail> fetchMediaDetail({
    required bool isManga,
    required int malId,
  }) async {
    return fakeDetail ??
        MalMediaDetail.fromJson({'id': malId, 'title': 'MAL #$malId'}, isManga: isManga);
  }

  @override
  Future<MalMediaStats?> fetchMediaStats({
    required bool isManga,
    required int malId,
  }) async {
    return fakeStats;
  }

  @override
  Future<List<MalListEntry>> fetchUserMediaList({
    required bool isManga,
    int maxPages = 5,
  }) async {
    return fakeUserList;
  }

  @override
  Future<List<MalListEntry>> searchCatalog({
    required bool isManga,
    required String query,
    int limit = 20,
  }) async {
    return fakeSearchResults;
  }

  @override
  Future<({String accessToken, String refreshToken, int expiresAtEpochSec})>
      exchangeCodeForTokens({
    required String code,
    required String codeVerifier,
    String? clientId,
    String? redirectUri,
  }) async {
    const expires = 9999999999;
    await _fakePersist();
    return (
      accessToken: 'mal_tok',
      refreshToken: 'mal_ref',
      expiresAtEpochSec: expires,
    );
  }

  Future<void> _fakePersist() async {}

  @override
  Future<({int id, String name, String? picture})> fetchCurrentUser() async {
    return (id: 12345, name: 'PdBearMAL', picture: null);
  }

  @override
  Future<void> updateMediaListStatus({
    required bool isManga,
    required int malId,
    required Map<String, dynamic> fields,
  }) async {
    if (shouldFail) {
      throw StateError('Simulated MAL network error');
    }
    patchCalls.add({
      'isManga': isManga,
      'malId': malId,
      ...fields,
    });
  }

  @override
  Future<void> deleteMediaListStatus({
    required bool isManga,
    required int malId,
  }) async {
    if (shouldFail) {
      throw StateError('Simulated MAL delete error');
    }
    deleteCalls.add((isManga, malId));
  }
}

class _FakeFase2MediaListRepository extends MediaListRepository {
  _FakeFase2MediaListRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Watching',
        'isCustomList': false,
        'status': 'CURRENT',
        'entries': [
          {
            'id': 10,
            'status': 'CURRENT',
            'progress': 6,
            'score': 90,
            'media': {
              'id': 20800,
              'idMal': 25519,
              'title': {'userPreferred': 'Yuuki Yuuna wa Yuusha de Aru'},
              'coverImage': {'medium': null},
            },
          },
        ],
      },
    ];
  }

  @override
  Future<Map<int, Map<String, dynamic>>> resolveMediaByMalIds({
    required List<int> malIds,
    required String type,
  }) async {
    return const {};
  }
}

class _FakeMalThemeMediaDetailRepository extends MediaDetailRepository {
  _FakeMalThemeMediaDetailRepository()
      : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, List<Map<String, dynamic>>>> fetchMediaThemes({
    required int anilistId,
    int? malId,
    required String queryTitle,
  }) async {
    return const {
      'openings': [
        {
          'type': 'Opening 1',
          'shortBadge': 'OP 1',
          'name': 'Iro wa Nioedo Chirinuru o',
          'artist': 'Yuuhei Satellite feat. senya',
          'audioUrls': ['https://naedist.animemusicquiz.com/rs22yzprlq12ghxe.mp3'],
          'videoUrls': ['https://naedist.animemusicquiz.com/tjwnuxk7egjjhs09.webm'],
        },
      ],
      'endings': [],
      'insertSongs': [],
    };
  }
}

class _FakeManyConflictsMediaListRepository extends MediaListRepository {
  _FakeManyConflictsMediaListRepository()
      : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Completed',
        'isCustomList': false,
        'status': 'COMPLETED',
        'entries': [
          {
            'id': 10,
            'status': 'CURRENT',
            'progress': 6,
            'score': 90,
            'media': {
              'id': 20800,
              'idMal': 25519,
              'title': {'userPreferred': 'Yuuki Yuuna wa Yuusha de Aru'},
              'coverImage': {'medium': null},
            },
          },
          for (var i = 1; i <= 26; i++)
            {
              'id': 100 + i,
              'status': 'COMPLETED',
              'progress': 12,
              'score': 80,
              'media': {
                'id': 70000 + i,
                'idMal': 60000 + i,
                'title': {'userPreferred': 'Score Conflict Anime $i'},
                'coverImage': {'medium': null},
              },
            },
        ],
      },
    ];
  }

  @override
  Future<Map<int, Map<String, dynamic>>> resolveMediaByMalIds({
    required List<int> malIds,
    required String type,
  }) async {
    return const {};
  }
}
