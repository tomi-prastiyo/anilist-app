import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/notifications/data/local_notification_service.dart';
import 'package:anilist_app/features/notifications/presentation/notification_settings_provider.dart';
import 'package:anilist_app/features/oath/domain/oath_model.dart';
import 'package:anilist_app/features/oath/presentation/oath_provider.dart';
import 'package:anilist_app/features/settings/data/github_update_service.dart';
import 'package:anilist_app/features/settings/data/local_backup_service.dart';
import 'package:anilist_app/features/settings/presentation/github_update_controller.dart';
import 'package:anilist_app/features/settings/presentation/widgets/backup_preview_sheet.dart';
import 'package:anilist_app/features/settings/presentation/widgets/backup_restore_card.dart';
import 'package:anilist_app/features/settings/presentation/widgets/update_available_sheet.dart';

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeUpdateService extends GitHubUpdateService {
  int callCount = 0;
  UpdateCheckResult nextResult;

  _FakeUpdateService(this.nextResult);

  @override
  Future<UpdateCheckResult> checkForUpdate({required String currentVersion}) async {
    callCount++;
    return nextResult;
  }
}

CharacterOath _sampleOath({
  required int id,
  required String name,
  OathRingStyle ring = OathRingStyle.sakuraBlossom,
}) {
  return CharacterOath(
    characterId: id,
    characterName: name,
    primaryMediaTitle: 'Yuuki Yuuna wa Yuusha de Aru',
    ringStyle: ring,
    vowMessage: 'Forever in full bloom.',
    marriedAt: DateTime(2026, 12, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GitHubUpdateService', () {
    test('compareVersions handles prefixes, build metadata, and prereleases', () {
      expect(GitHubUpdateService.compareVersions('v1.11.0', '1.10.0'), greaterThan(0));
      expect(GitHubUpdateService.compareVersions('v2.0.0', 'v1.99.9'), greaterThan(0));
      expect(GitHubUpdateService.compareVersions('1.10.0+11', 'v1.10.0'), 0);
      expect(GitHubUpdateService.compareVersions('1.10.0', '1.10.1'), lessThan(0));
      expect(GitHubUpdateService.compareVersions('1.11.0-beta.1', '1.11.0'), lessThan(0));
      expect(GitHubUpdateService.compareVersions('1.11.0-rc.1', '1.11.0-beta.2'), greaterThan(0));
      expect(GitHubUpdateService.compareVersions('1.11', '1.11.0'), 0);
    });

    test('parseReleaseJson selects Mankai APK and ignores draft/prerelease', () {
      expect(
        GitHubUpdateService.parseReleaseJson({'draft': true, 'tag_name': 'v2.0.0'}),
        isNull,
      );
      expect(
        GitHubUpdateService.parseReleaseJson({'prerelease': true, 'tag_name': 'v2.0.0-rc1'}),
        isNull,
      );

      final parsed = GitHubUpdateService.parseReleaseJson({
        'tag_name': 'v1.11.0',
        'name': 'Mankai v1.11.0',
        'body': '## Highlights\n- Faster updates',
        'html_url': 'https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.11.0',
        'published_at': '2026-12-23T00:00:00Z',
        'assets': [
          {
            'name': 'other.apk',
            'browser_download_url': 'https://example.com/other.apk',
            'size': 1000,
          },
          {
            'name': 'Mankai-v1.11.0.apk',
            'browser_download_url': 'https://example.com/Mankai-v1.11.0.apk',
            'size': 26 * 1024 * 1024,
          },
        ],
      });

      expect(parsed, isNotNull);
      expect(parsed!.version, '1.11.0');
      expect(parsed.apkName, 'Mankai-v1.11.0.apk');
      expect(parsed.formattedApkSize, '26.0 MB');
    });

    test('checkForUpdate maps updateAvailable, upToDate, and HTTP 403/429 rate limits', () async {
      final availDio = Dio()
        ..httpClientAdapter = _StubAdapter((_) async {
          return ResponseBody.fromString(
            jsonEncode({
              'tag_name': 'v1.12.0',
              'name': 'Mankai v1.12.0',
              'body': 'Notes',
              'html_url': 'https://example.com/rel',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });
      final avail = await GitHubUpdateService(dio: availDio)
          .checkForUpdate(currentVersion: '1.10.0');
      expect(avail.status, UpdateCheckStatus.updateAvailable);

      final same = await GitHubUpdateService(dio: availDio)
          .checkForUpdate(currentVersion: '1.12.0');
      expect(same.status, UpdateCheckStatus.upToDate);

      final rateDio = Dio()
        ..httpClientAdapter = _StubAdapter((_) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'API rate limit exceeded'}),
            403,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });
      final limited = await GitHubUpdateService(dio: rateDio)
          .checkForUpdate(currentVersion: '1.10.0');
      expect(limited.status, UpdateCheckStatus.rateLimited);
    });
  });

  group('GitHubUpdateController', () {
    test('defaults auto-check ON, throttles 24h, and honors skipReleaseTag on auto-check only', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      const release = GitHubReleaseInfo(
        tagName: 'v1.11.0',
        version: '1.11.0',
        name: 'Mankai v1.11.0',
        body: 'Changelog',
        htmlUrl: 'https://example.com/release',
      );
      final fakeService = _FakeUpdateService(
        const UpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          release: release,
        ),
      );
      final controller = GitHubUpdateController(storage, fakeService);

      expect(controller.state.autoCheckEnabled, isTrue);

      final t0 = DateTime(2026, 12, 23, 8, 0);
      final first = await controller.checkForUpdates(
        force: false,
        currentVersionOverride: '1.10.0',
        now: t0,
      );
      expect(first.status, UpdateCheckStatus.updateAvailable);
      expect(fakeService.callCount, 1);

      // Within 24h -> skipped
      final second = await controller.checkForUpdates(
        force: false,
        currentVersionOverride: '1.10.0',
        now: t0.add(const Duration(hours: 6)),
      );
      expect(second.status, UpdateCheckStatus.idle);
      expect(fakeService.callCount, 1);

      // Skip tag -> auto-check after 24h suppresses notification, manual still shows it
      await controller.skipReleaseTag('v1.11.0');
      final third = await controller.checkForUpdates(
        force: false,
        currentVersionOverride: '1.10.0',
        now: t0.add(const Duration(hours: 25)),
      );
      expect(third.status, UpdateCheckStatus.upToDate);
      expect(fakeService.callCount, 2);

      final manual = await controller.checkForUpdates(
        force: true,
        currentVersionOverride: '1.10.0',
        now: t0.add(const Duration(hours: 25)),
      );
      expect(manual.status, UpdateCheckStatus.updateAvailable);
      expect(fakeService.callCount, 3);
    });
  });

  group('LocalBackupService & restore providers', () {
    test('encodes round-trip JSON with zero tokens and zero recent searches', () {
      final oath = _sampleOath(id: 88636, name: 'Yuuna Yuuki');
      final input = MankaiBackupData(
        exportedAt: DateTime.utc(2026, 12, 23, 1, 0),
        appVersion: '1.10.0',
        oaths: [oath],
        primaryOathCharacterId: 88636,
        preferences: const MankaiBackupPreferences(
          themeMode: 'yuyuyu',
          yuyuyuHeroineId: 'fuu',
          titleLanguage: 'ENGLISH',
          displayAdultContent: true,
          notifAiringReminders: true,
          notifAiringLeadMinutes: 15,
          notifAnilistInbox: false,
          notifInboxReplies: true,
          notifInboxSocial: false,
          notifInboxAiring: true,
          notifCheckIntervalMinutes: 60,
        ),
      );

      final jsonStr = LocalBackupService.encodeBackup(input);
      expect(jsonStr.contains('access_token'), isFalse);
      expect(jsonStr.contains('mal_access_token'), isFalse);
      expect(jsonStr.contains('refresh_token'), isFalse);
      expect(jsonStr.contains('recentSearches'), isFalse);
      expect(jsonStr.contains('recent_searches'), isFalse);

      final decoded = LocalBackupService.decodeAndValidate(jsonStr);
      expect(decoded.oaths.length, 1);
      expect(decoded.oaths.first.characterName, 'Yuuna Yuuki');
      expect(decoded.primaryOathCharacterId, 88636);
      expect(decoded.preferences, input.preferences);
    });

    test('rejects corrupt JSON, wrong app name, and unsupported schemaVersion', () {
      expect(
        () => LocalBackupService.decodeAndValidate('not json'),
        throwsA(isA<LocalBackupException>()),
      );
      expect(
        () => LocalBackupService.decodeAndValidate('{"app":"Other","schemaVersion":1}'),
        throwsA(isA<LocalBackupException>()),
      );
      expect(
        () => LocalBackupService.decodeAndValidate('{"app":"Mankai","schemaVersion":99}'),
        throwsA(isA<LocalBackupException>()),
      );
    });

    test('mergeOaths preserves existing in Merge mode and overwrites in Replace mode', () {
      final local = [_sampleOath(id: 1, name: 'Yuuna')];
      final incoming = [
        _sampleOath(id: 1, name: 'Yuuna Backup'),
        _sampleOath(id: 2, name: 'Mimori'),
      ];

      final merged = LocalBackupService.mergeOaths(
        existing: local,
        existingPrimaryId: 1,
        incoming: incoming,
        incomingPrimaryId: 2,
        replaceExisting: false,
      );
      expect(merged.oaths.map((o) => o.characterId).toList(), [1, 2]);
      expect(merged.oaths.first.characterName, 'Yuuna');
      expect(merged.addedCount, 1);
      expect(merged.primaryCharacterId, 1);

      final replaced = LocalBackupService.mergeOaths(
        existing: local,
        existingPrimaryId: 1,
        incoming: incoming,
        incomingPrimaryId: 2,
        replaceExisting: true,
      );
      expect(replaced.oaths.length, 2);
      expect(replaced.oaths.first.characterName, 'Yuuna Backup');
      expect(replaced.primaryCharacterId, 2);
    });

    test('OathController.restoreOaths and NotificationSettingsNotifier.applyBackupPreferences persist safely', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      final oathCtrl = OathController(storage);
      await oathCtrl.marry(_sampleOath(id: 1, name: 'Yuuna'));
      final res = await oathCtrl.restoreOaths(
        oaths: [_sampleOath(id: 2, name: 'Itsuki')],
        primaryCharacterId: 2,
        replaceExisting: false,
      );
      expect(res.addedCount, 1);
      expect(res.totalCount, 2);
      expect(oathCtrl.state.primaryCharacterId, 1);

      final notifCtrl = NotificationSettingsNotifier(
        storage: storage,
        secureStorage: SecureStorageService(),
        service: LocalNotificationService(),
        isAuthenticated: false,
        titleLanguage: 'ROMAJI',
      );
      await notifCtrl.applyBackupPreferences(
        airingReminders: false,
        airingLeadMinutes: 30,
        anilistInbox: false,
        inboxReplies: false,
        inboxSocial: true,
        inboxAiring: true,
        checkIntervalMinutes: 60,
      );
      expect(notifCtrl.state.enabled, isFalse);
      expect(notifCtrl.state.airingReminders, isFalse);
      expect(notifCtrl.state.airingLeadMinutes, 30);
      expect(notifCtrl.state.checkIntervalMinutes, 60);
    });
  });

  group('Paket 2 Widgets on 360dp width', () {
    testWidgets('UpdateAvailableSheet renders cleanly across themes without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final release = GitHubReleaseInfo(
        tagName: 'v1.11.0',
        version: '1.11.0',
        name: 'Mankai v1.11.0 — Update Checker 🌸',
        body: '## Highlights\n- In-app GitHub updates\n- Local Backup & Restore',
        htmlUrl: 'https://github.com/tomi-prastiyo/anilist-app/releases/tag/v1.11.0',
        publishedAt: DateTime(2026, 12, 23),
        apkName: 'Mankai-v1.11.0.apk',
        apkDownloadUrl: 'https://example.com/Mankai-v1.11.0.apk',
        apkSizeBytes: 26 * 1024 * 1024,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: UpdateAvailableSheet(
              currentVersion: '1.10.0',
              release: release,
              onSkipVersion: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update Available'), findsOneWidget);
      expect(find.text('Download APK'), findsOneWidget);
      expect(find.text('View on GitHub'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BackupPreviewSheet and BackupRestoreCard render cleanly on 360dp', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final backup = MankaiBackupData(
        exportedAt: DateTime(2026, 12, 23, 12, 0),
        appVersion: '1.10.0',
        oaths: [_sampleOath(id: 88636, name: 'Yuuna Yuuki')],
        primaryOathCharacterId: 88636,
        preferences: const MankaiBackupPreferences(),
        skippedInvalidOathCount: 1,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const BackupRestoreCard(),
                    BackupPreviewSheet(
                      backup: backup,
                      existingOathCount: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Local Backup & Restore'), findsOneWidget);
      expect(find.text('Export File'), findsOneWidget);
      expect(find.text('Import File'), findsOneWidget);
      expect(find.text('Merge Oaths'), findsOneWidget);
      expect(find.text('Replace All'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
