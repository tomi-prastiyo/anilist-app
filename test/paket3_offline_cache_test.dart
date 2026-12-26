import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/media_list/data/media_list_cache_service.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/shared/widgets/offline_cache_banner.dart';

class _FakeMediaListRepo extends MediaListRepository {
  Future<List<Map<String, dynamic>>> Function()? onFetch;
  int fetchCount = 0;

  _FakeMediaListRepo({this.onFetch}) : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    fetchCount++;
    if (onFetch != null) return onFetch!();
    return [];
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
    return {'id': id, 'progress': progress};
  }
}

List<Map<String, dynamic>> _sampleLists({required int progress, String title = 'YuYuYu'}) => [
      {
        'name': 'Watching',
        'status': 'CURRENT',
        'isCustomList': false,
        'entries': [
          {
            'id': 10,
            'status': 'CURRENT',
            'progress': progress,
            'repeat': 0,
            'updatedAt': 1000,
            'media': {
              'id': 20800,
              'type': 'ANIME',
              'status': 'FINISHED',
              'episodes': 12,
              'title': {'romaji': title},
            },
          },
        ],
      },
    ];

Future<void> _waitUntil(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 3),
  Duration pollInterval = const Duration(milliseconds: 15),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out after ${timeout.inMilliseconds}ms waiting for condition.');
    }
    await Future<void>.delayed(pollInterval);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late MediaListCacheService cacheService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mankai_p3_test_');
    cacheService = MediaListCacheService(
      baseDirectoryProvider: () async => tempDir,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('MediaListCacheService', () {
    test('round-trips snapshots, isolates userId/type, reports size, and clears all', () async {
      await cacheService.write(
        userId: 1,
        type: 'ANIME',
        lists: _sampleLists(progress: 3, title: 'Yuuki Yuuna'),
        cachedAtEpochSec: 1700000000,
      );
      await cacheService.write(
        userId: 1,
        type: 'MANGA',
        lists: _sampleLists(progress: 7, title: 'Washio Sumi'),
        cachedAtEpochSec: 1700000010,
      );

      final anime = await cacheService.read(userId: 1, type: 'ANIME');
      final manga = await cacheService.read(userId: 1, type: 'MANGA');
      final otherUser = await cacheService.read(userId: 2, type: 'ANIME');

      expect(anime, isNotNull);
      expect(anime!.cachedAtEpochSec, 1700000000);
      expect((anime.lists.first['entries'] as List).first['progress'], 3);
      expect((manga!.lists.first['entries'] as List).first['progress'], 7);
      expect(otherUser, isNull);
      expect(await cacheService.getCacheSizeBytes(), greaterThan(0));

      await cacheService.clearAll();
      expect(await cacheService.getCacheSizeBytes(), 0);
      expect(await cacheService.read(userId: 1, type: 'ANIME'), isNull);
    });

    test('deletes corrupted cache JSON safely and returns null', () async {
      final dir = Directory('${tempDir.path}${Platform.pathSeparator}${MediaListCacheService.cacheSubdirName}');
      await dir.create(recursive: true);
      final corrupt = File('${dir.path}${Platform.pathSeparator}media_list_5_ANIME.json');
      await corrupt.writeAsString('{not valid json');

      final res = await cacheService.read(userId: 5, type: 'ANIME');
      expect(res, isNull);
      expect(await corrupt.exists(), isFalse);
    });

    test('serializes rapid concurrent writes without losing the latest snapshot', () async {
      for (var p = 1; p <= 5; p++) {
        // Intentionally fire writes back-to-back without awaiting each one.
        cacheService.write(
          userId: 12,
          type: 'ANIME',
          lists: _sampleLists(progress: p),
          cachedAtEpochSec: 1700000000 + p,
        );
      }

      await cacheService.flushPendingWrites();
      final latest = await cacheService.read(userId: 12, type: 'ANIME');
      expect(latest, isNotNull);
      expect(latest!.cachedAtEpochSec, 1700000005);
      expect((latest.lists.first['entries'] as List).first['progress'], 5);
    });
  });

  group('MediaListController stale-while-revalidate', () {
    test('keeps cached list and marks offline stale on network failure', () async {
      await cacheService.write(
        userId: 42,
        type: 'ANIME',
        lists: _sampleLists(progress: 4),
        cachedAtEpochSec: 1700000000,
      );

      final metas = <MediaListCacheMeta>[];
      final repo = _FakeMediaListRepo(
        onFetch: () async => throw ApiException('Offline', isNetworkError: true),
      );
      final ctrl = MediaListController(
        repo,
        42,
        'ANIME',
        cacheService: cacheService,
        onCacheMetaChanged: metas.add,
      );

      await _waitUntil(() => metas.isNotEmpty && metas.last.isOfflineStale);

      expect(ctrl.state, isA<AsyncData<List<Map<String, dynamic>>>>());
      expect((ctrl.state.value!.first['entries'] as List).first['progress'], 4);
      expect(metas.isNotEmpty, isTrue);
      expect(metas.last.isOfflineStale, isTrue);
      expect(metas.last.cachedAtEpochSec, 1700000000);
    });

    test('emits AsyncError when no cache exists and fetch fails', () async {
      final repo = _FakeMediaListRepo(
        onFetch: () async => throw ApiException('No internet', isNetworkError: true),
      );
      final ctrl = MediaListController(
        repo,
        99,
        'ANIME',
        cacheService: cacheService,
      );

      await _waitUntil(
        () => ctrl.state is AsyncError<List<Map<String, dynamic>>>,
      );
      expect(ctrl.state, isA<AsyncError<List<Map<String, dynamic>>>>());
    });

    test('updates cached snapshot on fresh fetch and after quick +1 increment', () async {
      final repo = _FakeMediaListRepo(
        onFetch: () async => _sampleLists(progress: 5),
      );
      final ctrl = MediaListController(
        repo,
        77,
        'ANIME',
        cacheService: cacheService,
      );

      await _waitUntil(
        () => ctrl.state is AsyncData<List<Map<String, dynamic>>>,
      );
      await cacheService.flushPendingWrites();
      var saved = await cacheService.read(userId: 77, type: 'ANIME');
      expect(saved, isNotNull);
      expect((saved!.lists.first['entries'] as List).first['progress'], 5);

      await ctrl.incrementProgress(
        entryId: 10,
        mediaId: 20800,
        currentProgress: 5,
        maxEpisodesOrChapters: 12,
        currentStatus: 'CURRENT',
      );
      await cacheService.flushPendingWrites();
      saved = await cacheService.read(userId: 77, type: 'ANIME');
      expect((saved!.lists.first['entries'] as List).first['progress'], 6);
    });
  });

  group('OfflineCacheBanner on 360dp', () {
    testWidgets('renders across Light, Dark, and YuYuYu themes without overflow and fires Retry', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var retried = false;
      final twoHoursAgo =
          (DateTime.now().subtract(const Duration(hours: 2))).millisecondsSinceEpoch ~/ 1000;

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme, AppTheme.yuyuyuTheme()]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: OfflineCacheBanner(
                cachedAtEpochSec: twoHoursAgo,
                onRetry: () => retried = true,
              ),
            ),
          ),
        );
        expect(find.textContaining('Offline'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });
}
