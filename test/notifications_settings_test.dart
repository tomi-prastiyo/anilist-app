import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/features/notifications/data/local_notification_service.dart';
import 'package:anilist_app/features/notifications/presentation/notification_settings_provider.dart';
import 'package:anilist_app/features/settings/presentation/settings_screen.dart';

import 'helpers/fake_repositories.dart';
class _FakeLocalNotificationService extends LocalNotificationService {
  bool grantPermission = true;
  int requestPermissionCalls = 0;
  int syncConfigCalls = 0;
  int cancelAllCalls = 0;
  int scheduleCalls = 0;
  int testNotifCalls = 0;
  Map<String, dynamic>? lastSyncConfig;
  List<AiringReminderItem> lastScheduled = const [];

  @override
  Future<bool> hasPermission() async => grantPermission;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return grantPermission;
  }

  @override
  Future<bool> showTestNotification({
    String title = 'Mankai Notifications Active',
    String body = 'Episode reminders and AniList background alerts are enabled.',
  }) async {
    testNotifCalls++;
    return grantPermission;
  }

  @override
  Future<void> syncConfig({
    required bool enabled,
    required bool airingEnabled,
    required bool inboxEnabled,
    required int intervalMinutes,
    required String? accessToken,
    required bool allowReplies,
    required bool allowSocial,
    required bool allowAiring,
    required String titleLanguage,
    required int baselineLatestId,
  }) async {
    syncConfigCalls++;
    lastSyncConfig = {
      'enabled': enabled,
      'airingEnabled': airingEnabled,
      'inboxEnabled': inboxEnabled,
      'intervalMinutes': intervalMinutes,
      'accessToken': accessToken,
      'allowReplies': allowReplies,
      'allowSocial': allowSocial,
      'allowAiring': allowAiring,
      'titleLanguage': titleLanguage,
      'baselineLatestId': baselineLatestId,
    };
  }

  @override
  Future<void> scheduleAiringReminders(List<AiringReminderItem> items) async {
    scheduleCalls++;
    lastScheduled = items;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }
}

void main() {
  group('Local Notifications & Settings Tests', () {
    test('extractUpcomingAiringReminders scopes to CURRENT/REPEATING, applies leadMinutes, dedups, and sorts', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1_700_000_000_000);
      final nowSec = now.millisecondsSinceEpoch ~/ 1000;

      final rawLists = [
        {
          'status': 'CURRENT',
          'entries': [
            {
              'status': 'CURRENT',
              'media': {
                'id': 10,
                'title': {'romaji': 'Later Show'},
                'nextAiringEpisode': {
                  'episode': 5,
                  'airingAt': nowSec + 7200,
                },
              },
            },
            {
              'status': 'CURRENT',
              'media': {
                'id': 20,
                'title': {'romaji': 'Sooner Show'},
                'nextAiringEpisode': {
                  'episode': 2,
                  'airingAt': nowSec + 3600,
                },
              },
            },
            {
              'status': 'CURRENT',
              'media': {
                'id': 20,
                'title': {'romaji': 'Sooner Show'},
                'nextAiringEpisode': {
                  'episode': 2,
                  'airingAt': nowSec + 3600,
                },
              },
            },
            {
              'status': 'CURRENT',
              'media': {
                'id': 30,
                'title': {'romaji': 'Already Triggered By Lead'},
                'nextAiringEpisode': {
                  'episode': 4,
                  'airingAt': nowSec + 600, // 10 min away < 15 min lead
                },
              },
            },
            {
              'status': 'CURRENT',
              'media': {
                'id': 40,
                'title': {'romaji': 'Too Far Show'},
                'nextAiringEpisode': {
                  'episode': 8,
                  'airingAt': nowSec + 8 * 86400, // > 7 days
                },
              },
            },
          ],
        },
        {
          'status': 'REPEATING',
          'entries': [
            {
              'status': 'REPEATING',
              'media': {
                'id': 50,
                'title': {'romaji': 'Rewatch Show'},
                'nextAiringEpisode': {
                  'episode': 11,
                  'timeUntilAiring': 5400,
                },
              },
            },
          ],
        },
        {
          'status': 'PLANNING',
          'entries': [
            {
              'status': 'PLANNING',
              'media': {
                'id': 60,
                'title': {'romaji': 'Planning Ignored'},
                'nextAiringEpisode': {
                  'episode': 1,
                  'airingAt': nowSec + 2400,
                },
              },
            },
          ],
        },
      ];

      final extracted = LocalNotificationService.extractUpcomingAiringReminders(
        rawMediaLists: rawLists,
        titleLanguage: 'ROMAJI',
        leadMinutes: 15,
        now: now,
      );

      expect(extracted.map((e) => e.mediaId).toList(), [20, 50, 10]);
      expect(extracted.first.triggerAtEpochMs, (nowSec + 3600 - 15 * 60) * 1000);
      expect(extracted.first.leadMinutes, 15);
    });

    test('NotificationSettingsNotifier defaults OFF, honors denied permission, and cancels on disable', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final fakeService = _FakeLocalNotificationService();
      final secureStorage = SecureStorageService();

      final notifier = NotificationSettingsNotifier(
        storage: storage,
        secureStorage: secureStorage,
        service: fakeService,
        isAuthenticated: false,
        titleLanguage: 'ROMAJI',
      );

      expect(notifier.state.enabled, isFalse);

      // Permission denied keeps master toggle OFF
      fakeService.grantPermission = false;
      final deniedRes = await notifier.setMasterEnabled(true);
      expect(deniedRes, NotificationToggleResult.permissionDenied);
      expect(notifier.state.enabled, isFalse);
      expect(storage.getBool(LocalStorageService.keyNotificationsEnabled), isFalse);

      // Permission granted enables & syncs
      fakeService.grantPermission = true;
      final okRes = await notifier.setMasterEnabled(true);
      expect(okRes, NotificationToggleResult.enabled);
      expect(notifier.state.enabled, isTrue);
      expect(fakeService.syncConfigCalls, 1);

      // Disabling cancels all native alarms & WorkManager jobs
      final offRes = await notifier.setMasterEnabled(false);
      expect(offRes, NotificationToggleResult.disabled);
      expect(notifier.state.enabled, isFalse);
      expect(fakeService.cancelAllCalls, 1);
    });

    testWidgets('SettingsScreen collapses notifications by default and reveals/toggles cleanly on 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeNotif = _FakeLocalNotificationService();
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
            localNotificationServiceProvider.overrideWithValue(fakeNotif),
            animeListControllerProvider.overrideWith((ref) => animeController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const SettingsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('NOTIFICATIONS'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Master switch defaults OFF and sub-options stay hidden
      expect(find.text('Enable Notifications'), findsOneWidget);
      expect(find.text('Episode Airing Reminders'), findsNothing);
      expect(find.text('AniList Inbox Alerts'), findsNothing);
      expect(find.text('Send Test'), findsNothing);

      // Toggle Master Switch ON -> sub-options and Send Test appear without overflow
      await tester.ensureVisible(
        find.byKey(const ValueKey('notifications_master_switch')),
      );
      await tester.tap(find.byKey(const ValueKey('notifications_master_switch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeNotif.requestPermissionCalls, 1);
      expect(find.text('Episode Airing Reminders'), findsOneWidget);
      expect(find.text('AniList Inbox Alerts'), findsOneWidget);
      expect(find.text('Send Test'), findsOneWidget);

      await tester.ensureVisible(find.text('Send Test'));
      await tester.tap(find.text('Send Test'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(fakeNotif.testNotifCalls, 1);

      // Toggle Master Switch OFF -> cancels all and collapses sub-options
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('notifications_master_switch')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('notifications_master_switch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeNotif.cancelAllCalls, 1);
      expect(find.text('Episode Airing Reminders'), findsNothing);
      expect(find.text('Send Test'), findsNothing);
    });
  });
}
