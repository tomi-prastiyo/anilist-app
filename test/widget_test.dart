import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/animations/app_motion.dart';
import 'package:anilist_app/core/constants/api_constants.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/settings/content_settings_provider.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/theme/theme_provider.dart';
import 'package:anilist_app/core/utils/date_util.dart';
import 'package:anilist_app/core/utils/media_progress_util.dart';
import 'package:anilist_app/core/utils/score_util.dart';
import 'package:anilist_app/core/utils/text_util.dart';
import 'package:anilist_app/core/utils/youtube_url_util.dart';
import 'package:anilist_app/core/widgets/anilist_bio_parser.dart';
import 'package:anilist_app/core/widgets/anilist_bio_widget.dart';
import 'package:anilist_app/features/activity/data/activity_repository.dart';
import 'package:anilist_app/features/activity/presentation/activity_screen.dart';
import 'package:anilist_app/features/activity/presentation/widgets/activity_card.dart';
import 'package:anilist_app/features/anime_songs/data/anime_songs_repository.dart';
import 'package:anilist_app/features/anime_songs/presentation/anime_songs_screen.dart';
import 'package:anilist_app/features/character_staff/data/character_staff_repository.dart';
import 'package:anilist_app/features/character_staff/presentation/character_detail_screen.dart';
import 'package:anilist_app/features/oath/domain/oath_model.dart';
import 'package:anilist_app/features/oath/presentation/oath_certificate_screen.dart';
import 'package:anilist_app/features/oath/presentation/oath_provider.dart';
import 'package:anilist_app/features/oath/presentation/widgets/mankai_oath_certificate_card.dart';
import 'package:anilist_app/features/oath/presentation/widgets/oath_ceremony_sheet.dart';
import 'package:anilist_app/features/profile/data/profile_repository.dart';
import 'package:anilist_app/shared/widgets/external_link_chip.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/domain/models/user_model.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/auth/presentation/login_screen.dart';
import 'package:anilist_app/features/auth/presentation/splash_loading_screen.dart';
import 'package:anilist_app/features/home/presentation/airing_schedule_screen.dart';
import 'package:anilist_app/features/home/presentation/home_screen.dart';
import 'package:anilist_app/features/home/presentation/widgets/anime_in_progress_shelf.dart';
import 'package:anilist_app/features/home/presentation/widgets/home_activity_feed.dart';
import 'package:anilist_app/features/home/presentation/widgets/yuyuyu_hero_banner.dart';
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
import 'package:anilist_app/features/media_detail/data/theme_audio_service.dart';
import 'package:anilist_app/features/media_detail/presentation/widgets/media_theme_songs_card.dart';
import 'package:anilist_app/features/media_editor/presentation/media_editor_bottom_sheet.dart';
import 'package:anilist_app/features/media_list/data/media_list_repository.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_screen.dart';
import 'package:anilist_app/features/navigation/presentation/main_shell_screen.dart';
import 'package:anilist_app/features/notifications/data/local_notification_service.dart';
import 'package:anilist_app/features/notifications/data/notifications_repository.dart';
import 'package:anilist_app/features/notifications/presentation/notification_read_controller.dart';
import 'package:anilist_app/features/notifications/presentation/notification_settings_provider.dart';
import 'package:anilist_app/features/profile/presentation/profile_screen.dart';
import 'package:anilist_app/features/profile/presentation/widgets/profile_favorites_tab.dart';
import 'package:anilist_app/features/search/data/search_repository.dart';
import 'package:anilist_app/features/search/presentation/search_screen.dart';
import 'package:anilist_app/features/search/presentation/widgets/search_filter_bottom_sheet.dart';
import 'package:anilist_app/features/seasonal/data/seasonal_repository.dart';
import 'package:anilist_app/features/settings/presentation/settings_screen.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_repository.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_soundtrack_service.dart';
import 'package:anilist_app/features/wrapped/presentation/wrapped_screen.dart';
import 'package:anilist_app/shared/cards/media_card.dart';
import 'package:anilist_app/shared/image/app_network_image.dart';
import 'package:anilist_app/shared/state/favourite_sync_store.dart';
import 'package:anilist_app/shared/widgets/airing_countdown.dart';
import 'package:anilist_app/shared/widgets/mankai_cute_companion.dart';
import 'package:anilist_app/shared/widgets/mankai_logo_emblem.dart';
import 'package:anilist_app/shared/widgets/mankai_motifs.dart';
import 'package:anilist_app/shared/widgets/progress_increment_pills.dart';
import 'package:anilist_app/shared/widgets/progress_shelf_card.dart';
import 'package:anilist_app/shared/widgets/random_pick_sheet.dart';

void main() {
  group('ScoreUtil Tests', () {
    test('Formats score correctly across scoring formats', () {
      expect(ScoreUtil.formatScore(85, format: 'POINT_100'), '85%');
      expect(ScoreUtil.formatScore(85, format: 'POINT_10_DECIMAL'), '8.5');
      expect(ScoreUtil.formatScore(85, format: 'POINT_10'), '9/10');
      expect(ScoreUtil.formatScore(85, format: 'POINT_5'), '4/5 ★');
      expect(ScoreUtil.formatScore(85, format: 'POINT_3'), ':)');
    });

    test('Handles null or zero score gracefully', () {
      expect(ScoreUtil.formatScore(null), '-');
      expect(ScoreUtil.formatScore(0), '-');
    });
  });

  group('DateUtil Tests', () {
    test('Fuzzy date formatting', () {
      expect(DateUtil.formatFuzzyDate({'year': 2024, 'month': 4, 'day': 1}), 'Apr 1, 2024');
      expect(DateUtil.formatFuzzyDate({'year': 2024, 'month': 4}), 'Apr 2024');
      expect(DateUtil.formatFuzzyDate({'year': 2024}), '2024');
      expect(DateUtil.formatFuzzyDate(null), '?');
    });

    test('Countdown formatting', () {
      expect(DateUtil.formatCountdown(3600), '1h 0m');
      expect(DateUtil.formatCountdown(86400 + 3600), '1d 1h');
      expect(DateUtil.formatCountdown(0), 'Aired');
    });
  });

  group('TextUtil Tests', () {
    test('Strips html tags correctly', () {
      expect(TextUtil.stripHtml('<b>Hello</b> <br>world!'), 'Hello\nworld!');
      expect(TextUtil.stripHtml('&quot;AniList&quot; &amp; Manga'), '"AniList" & Manga');
    });

    test('Selects user preferred title', () {
      final titleMap = {
        'romaji': 'Sousou no Frieren',
        'english': 'Frieren: Beyond Journey\'s End',
        'native': '葬送のフリーレン',
      };
      expect(TextUtil.getPreferredTitle(titleMap, preference: 'ROMAJI'), 'Sousou no Frieren');
      expect(TextUtil.getPreferredTitle(titleMap, preference: 'ENGLISH'), 'Frieren: Beyond Journey\'s End');
      expect(TextUtil.getPreferredTitle(titleMap, preference: 'NATIVE'), '葬送のフリーレン');
    });
  });

  group('Search Filter & Cache Tests', () {
    test('Cache memory isolation prevents empty results when switching sort options', () {
      final Map<String, List<Map<String, dynamic>>> searchCache = {};
      List<Map<String, dynamic>> results = [];

      final newItems = [
        {'id': 1, 'title': 'Attack on Titan'},
        {'id': 2, 'title': 'Death Note'},
      ];

      final key1 = 'Anime:::::::POPULARITY_DESC::1';
      searchCache[key1] = List<Map<String, dynamic>>.from(newItems);
      results = List<Map<String, dynamic>>.from(newItems);

      // Reset for next filter
      results = [];

      // Ensure cache was not wiped out
      expect(searchCache[key1]!.length, 2);

      // Restore from cache
      if (searchCache.containsKey(key1) && searchCache[key1]!.isNotEmpty) {
        results = List<Map<String, dynamic>>.from(searchCache[key1]!);
      }

      expect(results.length, 2);
      expect(results.first['title'], 'Attack on Titan');
    });
  });

  group('AniListBioParser Tests', () {
    test('Preserves centering, blockquote nested video, and inline hybrid markdown (ChrisLefko sample)', () {
      const sampleHtml = '''
<h1><center>𝑩𝒐𝒏𝒋𝒐𝒖𝒓</center></h1>
<center>OnlyWorldDaiStar in [Anime Music Quiz](https://animemusicquiz.com/) | Certified __Zoomer__</center>
<blockquote>
<h1><strong>Banger of the Week</strong></h1>
<p><em>&quot;Aoi Photograph&quot; by Kurata Mariko</em> from Nine (OP)<br />
<em>Don't forget to <strong>Unmute</strong>, gang!</em></p>
<video muted loop autoplay controls><source src='https://naedist.animemusicquiz.com/yx2kba.webm'></video>
</blockquote>
''';
      final blocks = AniListBioParser.parse(bioHtml: sampleHtml);
      expect(blocks.length, 3);

      final heading = blocks[0] as BioHeadingBlock;
      expect(heading.level, 1);
      expect(heading.align, BioAlign.center);
      expect((heading.spans.first as BioTextSpan).text, '𝑩𝒐𝒏𝒋𝒐𝒖𝒓');

      final centeredLine = blocks[1] as BioParagraphBlock;
      expect(centeredLine.align, BioAlign.center);
      expect(centeredLine.spans.any((s) => s is BioTextSpan && s.linkUrl == 'https://animemusicquiz.com/' && s.text == 'Anime Music Quiz'), isTrue);
      expect(centeredLine.spans.any((s) => s is BioTextSpan && s.bold && s.text == 'Zoomer'), isTrue);

      final quote = blocks[2] as BioBlockquoteBlock;
      expect(quote.children.any((c) => c is BioHeadingBlock && c.level == 1), isTrue);
      expect(quote.children.any((c) => c is BioVideoBlock && !c.isYoutube && c.url == 'https://naedist.animemusicquiz.com/yx2kba.webm'), isTrue);
    });

    test('Groups horizontal images on the same line into BioMediaRowBlock (LazyCoolz sample)', () {
      const html = '''
<h1><center>&quot;<strong>SAYA SANGE</strong>&quot;</center></h1>
<p><img width='220' src='https://example.com/1.gif'> <img width='220' src='https://example.com/2.gif'> <img width='220' src='https://example.com/3.gif'></p>
''';
      final blocks = AniListBioParser.parse(bioHtml: html);
      expect(blocks.length, 2);
      final mediaRow = blocks[1] as BioMediaRowBlock;
      expect(mediaRow.images.length, 3);
      expect(mediaRow.images.first.widthHint, 220);
    });

    test('Raw AniList markdown fallback handles ~~~centering~~~, webm, youtube, and spoilers inside blockquotes', () {
      const raw = '> # Featured\n> Check this out:\n> webm(https://cdn.example.com/op.webm)\n\n~~~Hello Centered World~~~\n\n~!Secret Ending!~';
      final blocks = AniListBioParser.parse(rawBio: raw);
      expect(blocks.any((b) => b is BioBlockquoteBlock && b.children.any((c) => c is BioVideoBlock)), isTrue);
      expect(blocks.any((b) => b is BioParagraphBlock && b.align == BioAlign.center), isTrue);
      expect(
        blocks.any((b) => b is BioParagraphBlock && b.spans.any((s) => s is BioTextSpan && s.spoiler && s.text == 'Secret Ending')),
        isTrue,
      );
    });

    test('Parses AniList compiled YouTube div embed (Ekkaiaenoia bio)', () {
      const html =
          "<p>Old Anime Enjoyer</p>\n<p>Big Fan</p>\n<div class='youtube' id='https://www.youtube.com/watch?v=6ICda9fc6oA'></div>";
      final blocks = AniListBioParser.parse(bioHtml: html);
      expect(blocks.length, 3);
      final video = blocks[2] as BioVideoBlock;
      expect(video.isYoutube, isTrue);
      expect(video.url, 'https://www.youtube.com/watch?v=6ICda9fc6oA');
    });
  });

  group('FavouriteSyncStore Tests', () {
    test('Resolves recent love & unlove toggles ahead of stale server cache', () {
      final store = FavouriteSyncStore();

      expect(store.resolve(FavouriteKind.character, 88636, true), isTrue);

      // Unlove overrides stale server `true`
      store.record(FavouriteKind.character, 88636, false);
      expect(store.resolve(FavouriteKind.character, 88636, true), isFalse);

      // Re-love overrides stale server `false`
      store.record(FavouriteKind.character, 88636, true);
      expect(store.resolve(FavouriteKind.character, 88636, false), isTrue);
    });

    test('applyToList removes unloved items and appends newly loved preview', () {
      final store = FavouriteSyncStore();
      final serverChars = [
        {'id': 84491, 'name': {'userPreferred': 'Cocoa Hoto'}},
        {'id': 88636, 'name': {'userPreferred': 'Yuuna Yuuki'}},
      ];

      store.record(FavouriteKind.character, 88636, false);
      final afterUnlove = store.applyToList(FavouriteKind.character, serverChars);
      expect(afterUnlove.map((e) => e['id']), [84491]);

      store.record(
        FavouriteKind.character,
        99999,
        true,
        itemPreview: {'id': 99999, 'name': {'userPreferred': 'Mimori Tougou'}},
      );
      final afterAdd = store.applyToList(FavouriteKind.character, serverChars);
      expect(afterAdd.map((e) => e['id']), [84491, 99999]);
    });
  });

  group('Mankai Branding, Splash & Login Tests', () {
    testWidgets('SplashLoadingScreen renders Mankai logo & zero AL text', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: SplashLoadingScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MankaiLogoEmblem), findsOneWidget);
      expect(find.text('Mankai'), findsOneWidget);
      expect(find.text('SANSHU HERO CLUB • ANILIST'), findsOneWidget);
      expect(find.text('AL'), findsNothing);
    });

    testWidgets('LoginScreen renders Mankai Hero Club UI & zero AL text without overflow', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticUnauthController(repo);
            }),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(MankaiLogoEmblem), findsOneWidget);
      expect(find.text('Mankai'), findsOneWidget);
      expect(find.text('SANSHU HERO CLUB EDITION'), findsOneWidget);
      expect(find.text('Log In with AniList'), findsOneWidget);
      expect(find.text('Create AniList Account'), findsOneWidget);
      expect(find.text('Token Login'), findsNothing);
      expect(find.text('Enter AniList Token'), findsNothing);
      expect(find.text('Continue as Guest'), findsOneWidget);
      expect(find.text('Powered by AniList'), findsOneWidget);
      expect(find.text('AL'), findsNothing);
    });
  });

  group('Notification Read/Unread & Unread Count Tests', () {
    test('Tracks server unread baseline, markRead, markUnread, and markAllRead', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final fakeRepo = _FakeNotificationsRepository();
      final notifier = NotificationReadNotifier(storage, fakeRepo);

      notifier.syncServerCount(3);
      await notifier.setLoadedNotificationIds([503, 502, 501, 500]);

      expect(notifier.state.unreadCount, 3);
      expect(notifier.state.isUnread(0, 503), isTrue);
      expect(notifier.state.isUnread(1, 502), isTrue);
      expect(notifier.state.isUnread(2, 501), isTrue);
      expect(notifier.state.isUnread(3, 500), isFalse);

      // Mark one read -> count decrements from 3 to 2
      await notifier.markRead(503);
      expect(notifier.state.unreadCount, 2);
      expect(notifier.state.isUnread(0, 503), isFalse);

      // Mark an older item unread -> count increments to 3
      await notifier.markUnread(500);
      expect(notifier.state.unreadCount, 3);
      expect(notifier.state.isUnread(3, 500), isTrue);

      // Mark all read -> resets server count and clears forced unread items
      await notifier.markAllRead();
      expect(notifier.state.unreadCount, 0);
      expect(fakeRepo.resetCalled, isTrue);

      // Toggling back unread after markAllRead still shows unread = 1
      await notifier.markUnread(501);
      expect(notifier.state.unreadCount, 1);
      expect(notifier.state.isUnread(2, 501), isTrue);
    });
  });

  group('Guest Mode Global-Only Activity Tests', () {
    testWidgets('HomeActivityFeed & ActivityScreen hide Following toggle in Guest Mode',
        (tester) async {
      SharedPreferences.setMockInitialValues({'key_is_guest': true});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(
            home: Scaffold(body: HomeActivityFeed()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Global'), findsOneWidget);
      expect(find.text('Following'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(home: ActivityScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Global Activity'), findsOneWidget);
      expect(find.text('Following'), findsNothing);
      expect(find.text('Friends Only'), findsNothing);
    });
  });

  group('Performance & Maintainability Optimization Tests', () {
    testWidgets('AppTheme caches ThemeData instances across repeated calls', (tester) async {
      final heroine = YuYuYuAssets.heroines.first;
      expect(identical(AppTheme.lightTheme, AppTheme.lightTheme), isTrue);
      expect(identical(AppTheme.darkTheme, AppTheme.darkTheme), isTrue);
      expect(
        identical(AppTheme.yuyuyuTheme(heroine), AppTheme.yuyuyuTheme(heroine)),
        isTrue,
      );
    });

    test('animateEntrance skips animation wrapper beyond staggered cap', () {
      const marker = SizedBox(key: ValueKey('marker'));
      expect(identical(marker.animateEntrance(index: 10), marker), isTrue);
      expect(identical(marker.animateEntrance(index: 0), marker), isFalse);
    });

    test('MediaListController optimistic updates deep-clone and cleanly revert on error', () async {
      final repo = _FakeMediaListRepository();
      final controller = MediaListController(repo, 123, 'MANGA');

      // Wait for initial async loadLists() triggered in constructor
      await Future<void>.delayed(Duration.zero);

      repo.shouldThrowOnSave = true;

      // Capture optimistic value mid-flight before Future rejects or verify clean revert
      await controller.incrementProgress(
        entryId: 10,
        mediaId: 200,
        currentProgress: 5,
        maxEpisodesOrChapters: 12,
      );

      final entryAfterProgFail =
          (controller.state.value!.first['entries'] as List).first as Map<String, dynamic>;
      expect(entryAfterProgFail['progress'], 5);
      expect(entryAfterProgFail['status'], 'CURRENT');

      await controller.incrementVolume(
        entryId: 10,
        mediaId: 200,
        currentVolumes: 2,
        maxVolumes: 5,
      );

      final entryAfterVolFail =
          (controller.state.value!.first['entries'] as List).first as Map<String, dynamic>;
      expect(entryAfterVolFail['progressVolumes'], 2);

      // Now allow save to succeed and verify optimistic state persists
      repo.shouldThrowOnSave = false;
      await controller.incrementProgress(
        entryId: 10,
        mediaId: 200,
        currentProgress: 5,
        maxEpisodesOrChapters: 12,
      );
      await controller.incrementVolume(
        entryId: 10,
        mediaId: 200,
        currentVolumes: 2,
        maxVolumes: 5,
      );

      final entrySuccess =
          (controller.state.value!.first['entries'] as List).first as Map<String, dynamic>;
      expect(entrySuccess['progress'], 6);
      expect(entrySuccess['progressVolumes'], 3);
    });

    testWidgets('MainShellScreen lazily activates IndexedStack tabs on demand', (tester) async {
      SharedPreferences.setMockInitialValues({'key_is_guest': true});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(home: MainShellScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(IndexedStack), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(MediaListScreen, skipOffstage: false), findsNothing);
      expect(find.byType(SearchScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ProfileScreen, skipOffstage: false), findsNothing);

      // Tap Search tab to lazily mount SearchScreen while keeping HomeScreen alive offstage
      await tester.tap(find.text('Search'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byType(MediaListScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ProfileScreen, skipOffstage: false), findsNothing);
    });
  });

  group('UI/UX Friendliness Overhaul Tests', () {
    testWidgets('Guest ProfileScreen exposes Settings button in AppBar', (tester) async {
      SharedPreferences.setMockInitialValues({'key_is_guest': true});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.text('Sign In with AniList'), findsOneWidget);
    });

    testWidgets(
      'MediaEditorBottomSheet shows Volumes only for MANGA and opens tap-to-type progress dialog',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        // 1. MANGA shows Volumes, Chapters, Rereads
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authControllerProvider.overrideWith((ref) {
                final repo = ref.watch(authRepositoryProvider);
                return _StaticGuestController(repo);
              }),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: MediaEditorBottomSheet(
                  key: const ValueKey('manga_editor'),
                  mediaId: 100,
                  mediaType: 'MANGA',
                  maxCount: 50,
                  maxVolumes: 10,
                  initialEntry: const {
                    'id': 1,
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

        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Volumes'), findsOneWidget);
        expect(find.text('Rereads'), findsOneWidget);
        expect(find.text('12 / 50'), findsOneWidget);
        expect(find.text('3 / 10'), findsOneWidget);
        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Save Entry'), findsNothing);

        // 2. ANIME omits Volumes, keeps sticky Save button visible above bottom system nav bar & tapping counter opens numeric dialog
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authControllerProvider.overrideWith((ref) {
                final repo = ref.watch(authRepositoryProvider);
                return _StaticGuestController(repo);
              }),
            ],
            child: MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 804),
                  viewPadding: EdgeInsets.only(bottom: 48),
                ),
                child: Scaffold(
                  body: MediaEditorBottomSheet(
                    key: const ValueKey('anime_editor'),
                    mediaId: 101,
                    mediaType: 'ANIME',
                    maxCount: 12,
                    initialEntry: const {
                      'id': 2,
                      'status': 'CURRENT',
                      'progress': 5,
                      'repeat': 0,
                    },
                    onSaved: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Episodes'), findsOneWidget);
        expect(find.text('Volumes'), findsNothing);
        expect(find.text('5 / 12'), findsOneWidget);
        final saveFinder = find.text('Save');
        expect(saveFinder, findsOneWidget);
        expect(find.text('Save Entry'), findsNothing);
        expect(tester.getTopLeft(saveFinder).dy < 150, isTrue);

        await tester.tap(find.text('5 / 12'));
        await tester.pumpAndSettle();

        expect(find.text('Set Episodes'), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
      },
    );

    testWidgets('SearchScreen displays Quick Explore pills and saved Recent chips',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.keyRecentSearches: ['Yuuki Yuuna', 'Madoka'],
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(home: SearchScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Seasonal Chart'), findsOneWidget);
      expect(find.text('Airing Schedule'), findsOneWidget);
      expect(find.text('Anime Songs'), findsOneWidget);
      expect(find.text('Recent Searches'), findsOneWidget);
      expect(find.text('Yuuki Yuuna'), findsOneWidget);
      expect(find.text('Madoka'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);

      // Quick Explore pills share the top strip while Recent Searches sit cleanly below
      final seasonalRect = tester.getRect(find.text('Seasonal Chart'));
      final airingRect = tester.getRect(find.text('Airing Schedule'));
      final songsRect = tester.getRect(find.text('Anime Songs'));
      final recentHeaderRect = tester.getRect(find.text('Recent Searches'));
      final recentChipRect = tester.getRect(find.text('Yuuki Yuuna'));

      expect((seasonalRect.top - airingRect.top).abs(), lessThan(2.0));
      expect((seasonalRect.top - songsRect.top).abs(), lessThan(2.0));
      expect(recentHeaderRect.top, greaterThan(seasonalRect.bottom));
      expect(recentChipRect.top, greaterThan(recentHeaderRect.bottom));

      // Remove a single recent chip via its close icon
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Yuuki Yuuna'), findsNothing);
      expect(find.text('Madoka'), findsOneWidget);

      // Clear remaining history and hide the Recent Searches header
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('Madoka'), findsNothing);
      expect(find.text('Recent Searches'), findsNothing);
      expect(find.text('Anime Songs'), findsOneWidget);

      // Typing prefixes slowly across 300ms debounces must NOT save 'n' or 'na'
      await tester.enterText(find.byType(TextField), 'n');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(find.byType(TextField), 'na');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(find.byType(TextField), 'nanoha');
      await tester.pump(const Duration(milliseconds: 350));

      final storage = LocalStorageService(prefs);
      expect(storage.getRecentSearches(), isEmpty);

      // Explicit submit records ONLY 'nanoha' (case-insensitive dedup + >=2 chars)
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump(const Duration(milliseconds: 50));
      expect(storage.getRecentSearches(), ['nanoha']);

      await storage.addRecentSearch('x');
      await storage.addRecentSearch('NANOHA');
      expect(storage.getRecentSearches(), ['NANOHA']);
    });

    testWidgets('AiringScheduleScreen hides My List chip and defaults to public in GuestMode',
        (tester) async {
      SharedPreferences.setMockInitialValues({'key_is_guest': true});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: const MaterialApp(home: AiringScheduleScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Airing Schedule'), findsOneWidget);
      expect(find.text('My List'), findsNothing);
    });
  });

  group('YuYuYu Mankai UI Redesign Tests', () {
    test('ThemeModeNotifier defaults to AppThemeMode.yuyuyu when unset', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final defaultNotifier = ThemeModeNotifier(storage);
      expect(defaultNotifier.state, AppThemeMode.yuyuyu);

      defaultNotifier.setThemeMode(AppThemeMode.dark);
      expect(ThemeModeNotifier(storage).state, AppThemeMode.dark);

      defaultNotifier.setThemeMode(AppThemeMode.light);
      expect(ThemeModeNotifier(storage).state, AppThemeMode.light);

      defaultNotifier.setThemeMode(AppThemeMode.system);
      expect(ThemeModeNotifier(storage).state, AppThemeMode.system);
    });

    testWidgets('YuYuYuHeroBanner displays Heroine lore and switches active Heroine on tap',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(body: YuYuYuHeroBanner()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('HERO TERMINAL • SANSHU HERO CLUB'), findsOneWidget);
      expect(find.text('Yuuna Yuuki'), findsOneWidget);
      expect(find.text('Sakura • Gyuki'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('heroine_switch_mimori')));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Mimori Tougou'), findsOneWidget);
      expect(find.text('Morning Glory • Aobozu'), findsOneWidget);
    });

    testWidgets('MankaiSectionHeader renders MankaiBlossomGlyph only in YuYuYu theme',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: const Scaffold(
            body: MankaiSectionHeader(
              title: 'ACTIVITY',
              dotColor: AppColors.brandBlue,
            ),
          ),
        ),
      );
      expect(find.byType(MankaiBlossomGlyph), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: MankaiSectionHeader(
              title: 'ACTIVITY',
              dotColor: AppColors.brandBlue,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MankaiBlossomGlyph), findsNothing);
    });
  });

  group('Rewatch Logic, Progress UX, Cute Mascot & 18+ Sync Tests', () {
    test('MediaProgressUtil handles COMPLETED <-> REPEATING transitions cleanly', () {
      final startRewatch = MediaProgressUtil.resolveStatusChange(
        previousStatus: 'COMPLETED',
        nextStatus: 'REPEATING',
        currentProgress: 24,
        currentVolumes: 6,
        currentRepeat: 1,
        maxCount: 24,
        maxVolumes: 6,
        startedAt: const {'year': 2024, 'month': 1, 'day': 10},
        completedAt: const {'year': 2024, 'month': 2, 'day': 15},
        isManga: true,
      );
      expect(startRewatch.status, 'REPEATING');
      expect(startRewatch.progress, 0);
      expect(startRewatch.progressVolumes, 0);
      expect(startRewatch.repeat, 1);
      expect(startRewatch.completedAt, const {'year': 2024, 'month': 2, 'day': 15});

      final finishRewatch = MediaProgressUtil.resolveStatusChange(
        previousStatus: 'REPEATING',
        nextStatus: 'COMPLETED',
        currentProgress: 23,
        currentVolumes: 5,
        currentRepeat: 1,
        maxCount: 24,
        maxVolumes: 6,
        startedAt: startRewatch.startedAt,
        completedAt: startRewatch.completedAt,
        isManga: true,
      );
      expect(finishRewatch.status, 'COMPLETED');
      expect(finishRewatch.progress, 24);
      expect(finishRewatch.progressVolumes, 6);
      expect(finishRewatch.repeat, 2);
      expect(finishRewatch.repeatIncremented, isTrue);
    });

    test('MediaProgressUtil hides + button when COMPLETED, maxed, or caught up to airing', () {
      expect(
        MediaProgressUtil.canIncrementProgress(
          status: 'COMPLETED',
          progress: 12,
          media: {'type': 'ANIME', 'episodes': 12},
        ),
        isFalse,
      );
      expect(
        MediaProgressUtil.canIncrementProgress(
          status: 'CURRENT',
          progress: 5,
          media: {
            'type': 'ANIME',
            'episodes': 12,
            'nextAiringEpisode': {'episode': 6},
          },
        ),
        isFalse,
      );
      expect(
        MediaProgressUtil.canIncrementProgress(
          status: 'CURRENT',
          progress: 4,
          media: {
            'type': 'ANIME',
            'episodes': 12,
            'nextAiringEpisode': {'episode': 6},
          },
        ),
        isTrue,
      );
      expect(
        MediaProgressUtil.canIncrementVolume(
          status: 'CURRENT',
          progressVolumes: 10,
          media: {'type': 'MANGA', 'volumes': 10},
        ),
        isFalse,
      );
    });

    test('MediaListController bumps repeat + 1 and moves REPEATING entry to COMPLETED', () async {
      final repo = _FakeRepeatingMediaListRepository();
      final controller = MediaListController(repo, 123, 'ANIME');
      await Future<void>.delayed(Duration.zero);

      await controller.incrementProgress(
        entryId: 20,
        mediaId: 300,
        currentProgress: 11,
        maxEpisodesOrChapters: 12,
        currentStatus: 'REPEATING',
        currentRepeat: 1,
      );

      expect(repo.lastSavedStatus, 'COMPLETED');
      expect(repo.lastSavedRepeat, 2);
      final repeatingGroup = controller.state.value!
          .firstWhere((g) => g['status'] == 'REPEATING');
      final completedGroup = controller.state.value!
          .firstWhere((g) => g['status'] == 'COMPLETED');
      expect((repeatingGroup['entries'] as List), isEmpty);
      expect((completedGroup['entries'] as List).length, 1);
      expect((completedGroup['entries'] as List).first['repeat'], 2);
    });

    testWidgets('AnimeInProgressShelf includes REPEATING and hides +1 when caught up',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeShelfAnimeRepository();
      final controller = MediaListController(repo, 123, 'ANIME');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            animeListControllerProvider.overrideWith((ref) => controller),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(body: AnimeInProgressShelf()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Rewatching #2'), findsOneWidget);
      expect(find.text('Watching'), findsOneWidget);
      // Caught-up airing entry hides +1 and shows 'Latest', while rewatch entry shows +1
      expect(find.text('Latest'), findsOneWidget);
      expect(find.byType(ProgressIncrementPills), findsOneWidget);
    });

    test('AdultContentNotifier & SearchRepository sync and apply 18+ flag', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final spyApi = _SpyApiClient();
      final fakeAuthRepo = _FakeAdultAuthRepository(spyApi, storage);
      final authCtrl = _StaticGuestController(fakeAuthRepo);

      const user = UserModel(id: 1, name: 'Hero', displayAdultContent: true);
      expect(user.displayAdultContent, isTrue);

      final notifier = AdultContentNotifier(
        initialValue: false,
        storage: storage,
        authRepo: fakeAuthRepo,
        authController: authCtrl,
        isAuthenticated: true,
      );
      final ok = await notifier.setAdultContent(true);
      expect(ok, isTrue);
      expect(notifier.state, isTrue);
      expect(fakeAuthRepo.lastUpdatedAdult, isTrue);
      expect(storage.displayAdultContent, isTrue);

      final searchRepo = SearchRepository(spyApi);
      await searchRepo.searchMedia(page: 1, type: 'ANIME', includeAdult: false);
      expect(spyApi.lastVariables?['isAdult'], isFalse);

      await searchRepo.searchMedia(page: 1, type: 'ANIME', includeAdult: true);
      expect(spyApi.lastVariables?.containsKey('isAdult'), isFalse);
    });

    testWidgets('MankaiFloatingMascot renders local chibi and opens greeting bubble on tap',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: Center(
              child: MankaiFloatingMascot(
                assetPath: YuYuYuAssets.heroines.first.chibiAsset,
                accentColor: YuYuYuAssets.heroines.first.accentColor,
                greetingText: YuYuYuAssets.heroines.first.cuteGreeting,
                size: 96,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(Image), findsOneWidget);
      await tester.tap(find.byType(MankaiFloatingMascot));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(YuYuYuAssets.heroines.first.cuteGreeting), findsOneWidget);

      // Advance past bubble timer & hop duration to leave zero pending timers
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('Audit Fixes & Polish Tests', () {
    testWidgets('AppNetworkImage sets at most one memCache dimension to avoid squishing',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppNetworkImage(
                imageUrl: 'https://example.com/yuuna.jpg',
                width: 54,
                height: 54,
                alignment: Alignment(0, -0.35),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final cached = tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
      expect(cached.memCacheWidth != null, isTrue);
      expect(cached.memCacheHeight, isNull);
      expect(cached.alignment, const Alignment(0, -0.35));
    });

    test('TitleLanguageNotifier updates local storage and syncs to AuthRepository', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final spyApi = _SpyApiClient();
      final fakeAuthRepo = _FakeAdultAuthRepository(spyApi, storage);
      final authCtrl = _StaticGuestController(fakeAuthRepo);

      final notifier = TitleLanguageNotifier(
        initialValue: 'ROMAJI',
        storage: storage,
        authRepo: fakeAuthRepo,
        authController: authCtrl,
        isAuthenticated: true,
      );

      final ok = await notifier.setTitleLanguage('ENGLISH');
      expect(ok, isTrue);
      expect(notifier.state, 'ENGLISH');
      expect(fakeAuthRepo.lastUpdatedTitleLanguage, 'ENGLISH');
      expect(storage.titleLanguage, 'ENGLISH');
    });

    test('ActivityRepository filters out isAdult media when includeAdult is false', () async {
      final api = _MockActivityApiClient();
      final repo = ActivityRepository(api);

      final safeRes = await repo.fetchActivities(page: 1, includeAdult: false);
      expect((safeRes['activities'] as List).length, 1);
      expect((safeRes['activities'] as List).first['id'], 1);

      final adultRes = await repo.fetchActivities(page: 1, includeAdult: true);
      expect((adultRes['activities'] as List).length, 2);
    });

    test('MediaListRepository sends explicit null FuzzyDate map when clearing dates', () async {
      final spyApi = _SpyApiClient();
      final repo = MediaListRepository(spyApi);

      await repo.saveMediaListEntry(
        id: 1,
        mediaId: 100,
        clearStartedAt: true,
        clearCompletedAt: true,
      );

      expect(spyApi.lastVariables?['startedAt'], {'year': null, 'month': null, 'day': null});
      expect(spyApi.lastVariables?['completedAt'], {'year': null, 'month': null, 'day': null});
    });
  });

  group('Finish Date, Quick Increment & Full YuYuYu Cast Tests', () {
    test('MediaProgressUtil treats {year: null} fuzzy date as unset and sets dates accurately', () {
      final now = DateTime(2026, 11, 28);
      const todayMap = {'year': 2026, 'month': 11, 'day': 28};

      expect(
        MediaProgressUtil.hasFuzzyDate({'year': null, 'month': null, 'day': null}),
        isFalse,
      );
      expect(MediaProgressUtil.hasFuzzyDate({'year': 2025}), isTrue);

      // 1. CURRENT -> COMPLETED sets completedAt = today and keeps existing startedAt
      final curComplete = MediaProgressUtil.resolveQuickIncrement(
        currentStatus: 'CURRENT',
        currentProgress: 11,
        maxCount: 12,
        existingStartedAt: {'year': 2026, 'month': 1, 'day': 5},
        existingCompletedAt: {'year': null, 'month': null, 'day': null},
        isManga: false,
        now: now,
      );
      expect(curComplete.status, 'COMPLETED');
      expect(curComplete.statusChanged, isTrue);
      expect(curComplete.startedAtChanged, isFalse);
      expect(curComplete.startedAt, {'year': 2026, 'month': 1, 'day': 5});
      expect(curComplete.completedAtChanged, isTrue);
      expect(curComplete.completedAt, todayMap);

      // 2. REPEATING -> COMPLETED sets fresh completedAt = today even with older date & bumps repeat
      final repComplete = MediaProgressUtil.resolveQuickIncrement(
        currentStatus: 'REPEATING',
        currentProgress: 11,
        currentRepeat: 1,
        maxCount: 12,
        existingStartedAt: {'year': 2024, 'month': 1, 'day': 10},
        existingCompletedAt: {'year': 2024, 'month': 2, 'day': 15},
        isManga: false,
        now: now,
      );
      expect(repComplete.status, 'COMPLETED');
      expect(repComplete.repeat, 2);
      expect(repComplete.repeatChanged, isTrue);
      expect(repComplete.completedAtChanged, isTrue);
      expect(repComplete.completedAt, todayMap);

      // 3. CURRENT 0 -> 1 sets startedAt = today
      final firstEp = MediaProgressUtil.resolveQuickIncrement(
        currentStatus: 'CURRENT',
        currentProgress: 0,
        maxCount: 12,
        existingStartedAt: {'year': null, 'month': null, 'day': null},
        isManga: false,
        now: now,
      );
      expect(firstEp.status, 'CURRENT');
      expect(firstEp.startedAtChanged, isTrue);
      expect(firstEp.startedAt, todayMap);
      expect(firstEp.completedAtChanged, isFalse);

      // 4. PLANNING / PAUSED / DROPPED +1 promotes to CURRENT and sets startedAt = today
      for (final passive in ['PLANNING', 'PAUSED', 'DROPPED']) {
        final promoted = MediaProgressUtil.resolveQuickIncrement(
          currentStatus: passive,
          currentProgress: 0,
          maxCount: 12,
          isManga: false,
          now: now,
        );
        expect(promoted.status, 'CURRENT');
        expect(promoted.statusChanged, isTrue);
        expect(promoted.startedAtChanged, isTrue);
        expect(promoted.startedAt, todayMap);
      }

      // 5. 1-episode movie/OVA +1 sets BOTH startedAt & completedAt and marks COMPLETED
      final movieDone = MediaProgressUtil.resolveQuickIncrement(
        currentStatus: 'PLANNING',
        currentProgress: 0,
        maxCount: 1,
        isManga: false,
        now: now,
      );
      expect(movieDone.status, 'COMPLETED');
      expect(movieDone.startedAtChanged, isTrue);
      expect(movieDone.startedAt, todayMap);
      expect(movieDone.completedAtChanged, isTrue);
      expect(movieDone.completedAt, todayMap);

      // 6. Manga +Ch completion syncs progressVolumes = maxVolumes & sets completedAt
      final mangaDone = MediaProgressUtil.resolveQuickIncrement(
        currentStatus: 'CURRENT',
        currentProgress: 49,
        currentVolumes: 8,
        maxCount: 50,
        maxVolumes: 10,
        existingStartedAt: {'year': 2025, 'month': 5, 'day': 1},
        isManga: true,
        now: now,
      );
      expect(mangaDone.status, 'COMPLETED');
      expect(mangaDone.volumesChanged, isTrue);
      expect(mangaDone.progressVolumes, 10);
      expect(mangaDone.completedAtChanged, isTrue);
      expect(mangaDone.completedAt, todayMap);
    });

    test('MediaProgressUtil.resolveQuickVolumeIncrement promotes PLANNING to CURRENT', () {
      final now = DateTime(2026, 11, 28);
      final volRes = MediaProgressUtil.resolveQuickVolumeIncrement(
        currentStatus: 'PLANNING',
        currentVolumes: 0,
        maxVolumes: 12,
        existingStartedAt: {'year': null, 'month': null, 'day': null},
        now: now,
      );
      expect(volRes.status, 'CURRENT');
      expect(volRes.statusChanged, isTrue);
      expect(volRes.progressVolumes, 1);
      expect(volRes.startedAtChanged, isTrue);
      expect(volRes.startedAt, {'year': 2026, 'month': 11, 'day': 28});
    });

    test('MediaListController.incrementProgress sends completedAt & startedAt and moves group',
        () async {
      final repo = _FakeTransitionMediaListRepository();
      final controller = MediaListController(repo, 123, 'ANIME');
      await Future<void>.delayed(Duration.zero);

      final today = MediaProgressUtil.todayFuzzyDate();

      // 0 -> 1 sets startedAt on CURRENT
      await controller.incrementProgress(
        entryId: 10,
        mediaId: 100,
        currentProgress: 0,
        maxEpisodesOrChapters: 12,
        currentStatus: 'CURRENT',
      );
      expect(repo.lastSavedStartedAt, today);
      expect(repo.lastSavedCompletedAt, isNull);

      // 11 -> 12 on CURRENT sets completedAt and moves to COMPLETED
      await controller.incrementProgress(
        entryId: 11,
        mediaId: 101,
        currentProgress: 11,
        maxEpisodesOrChapters: 12,
        currentStatus: 'CURRENT',
      );
      expect(repo.lastSavedStatus, 'COMPLETED');
      expect(repo.lastSavedCompletedAt, today);

      // 11 -> 12 on REPEATING bumps repeat and sets fresh completedAt = today
      await controller.incrementProgress(
        entryId: 12,
        mediaId: 102,
        currentProgress: 11,
        maxEpisodesOrChapters: 12,
        currentStatus: 'REPEATING',
        currentRepeat: 1,
      );
      expect(repo.lastSavedStatus, 'COMPLETED');
      expect(repo.lastSavedRepeat, 2);
      expect(repo.lastSavedCompletedAt, today);

      final completedGroup =
          controller.state.value!.firstWhere((g) => g['status'] == 'COMPLETED');
      final completedIds =
          (completedGroup['entries'] as List).map((e) => e['id']).toSet();
      expect(completedIds, containsAll([11, 12]));
    });

    test('YuYuYuAssets exposes all 22 unique heroes across 5 franchise chapters', () {
      expect(YuYuYuAssets.heroines.length, 22);
      final ids = YuYuYuAssets.heroines.map((h) => h.id).toSet();
      expect(ids.length, 22);

      expect(YuYuYuAssets.byChapter('All').length, 22);
      expect(YuYuYuAssets.byChapter('YuYuYu').length, 6);
      expect(YuYuYuAssets.byChapter('WaSuYu').length, 2);
      expect(YuYuYuAssets.byChapter('NoWaYu').length, 6);
      expect(YuYuYuAssets.byChapter('KuMeYu').length, 5);
      expect(YuYuYuAssets.byChapter('YuYuYui').length, 3);
    });
  });

  group('Unified Activity & Profile Favorites Redesign Tests', () {
    test('ActivityRepository passes activityType filter and mutations send expected variables',
        () async {
      final spyApi = _SpyApiClient();
      final repo = ActivityRepository(spyApi);

      await repo.fetchActivities(page: 1, activityType: 'TEXT', includeAdult: true);
      expect(spyApi.lastVariables?['type'], 'TEXT');
      expect(spyApi.lastVariables?['page'], 1);

      await repo.saveTextActivity(id: 42, text: 'Mankai episode 12 was peak!');
      expect(spyApi.lastVariables?['id'], 42);
      expect(spyApi.lastVariables?['text'], 'Mankai episode 12 was peak!');

      await repo.toggleActivitySubscription(activityId: 99, subscribe: true);
      expect(spyApi.lastVariables?['activityId'], 99);
      expect(spyApi.lastVariables?['subscribe'], isTrue);
    });

    testWidgets('ActivityCard renders unified Status & List cards with preferred titles and actions',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: ListView(
              children: [
                ActivityCard(
                  activity: {
                    '__typename': 'TextActivity',
                    'id': 1,
                    'text': 'Finished rewatching **YuYuYu** tonight!',
                    'likeCount': 4,
                    'replyCount': 2,
                    'isLiked': true,
                    'isSubscribed': true,
                    'createdAt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
                    'user': {'id': 7, 'name': 'HeroUser', 'avatar': {}},
                  },
                  accentColor: YuYuYuAssets.heroines.first.accentColor,
                  currentViewerId: 7,
                  onUserTap: () {},
                  onLikeTap: () {},
                  onLikesCountTap: () {},
                  onCommentsTap: () {},
                  onSubscribeTap: () {},
                  onEditTap: () {},
                  onDeleteTap: () {},
                ),
                ActivityCard(
                  activity: {
                    '__typename': 'ListActivity',
                    'id': 2,
                    'status': 'watched episode',
                    'progress': '12',
                    'likeCount': 1,
                    'replyCount': 0,
                    'isLiked': false,
                    'isSubscribed': false,
                    'createdAt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
                    'user': {'id': 8, 'name': 'FriendUser', 'avatar': {}},
                    'media': {
                      'id': 20800,
                      'type': 'ANIME',
                      'format': 'TV',
                      'title': {
                        'romaji': 'Yuuki Yuuna wa Yuusha de Aru',
                        'english': 'Yuki Yuna is a Hero',
                      },
                      'coverImage': {},
                    },
                  },
                  titleLanguage: 'ENGLISH',
                  accentColor: YuYuYuAssets.heroines.first.accentColor,
                  currentViewerId: 7,
                  onUserTap: () {},
                  onLikeTap: () {},
                  onLikesCountTap: () {},
                  onCommentsTap: () {},
                  onSubscribeTap: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Yuki Yuna is a Hero'), findsOneWidget);
      expect(find.text('TV'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Reply'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active_rounded), findsAtLeastNWidgets(1));
    });

    testWidgets(
        'ProfileFavoritesTab renders Favorites Showcase, rank badges, face framing & category filters',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Scaffold(
              body: ProfileFavoritesTab(
                favAnime: const [
                  {
                    'id': 20800,
                    'format': 'TV',
                    'averageScore': 76,
                    'title': {'romaji': 'Yuuki Yuuna wa Yuusha de Aru'},
                    'coverImage': {},
                  },
                ],
                favManga: const [],
                favCharacters: const [
                  {
                    'id': 88636,
                    'name': {'userPreferred': 'Yuuna Yuuki'},
                    'image': {'large': 'https://example.com/yuuna.jpg'},
                  },
                ],
                favStaff: const [
                  {
                    'id': 1,
                    'name': {'userPreferred': 'Haruka Terui'},
                    'image': {'large': 'https://example.com/haruka.jpg'},
                    'primaryOccupations': ['Voice Actor'],
                  },
                ],
                favStudios: const [
                  {'id': 418, 'name': 'Studio Gokumi'},
                ],
                accentColor: YuYuYuAssets.heroines.first.accentColor,
                canReorder: true,
                onOpenReorder: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Favorites Showcase'), findsOneWidget);
      expect(find.text('4 curated picks across your hall of fame'), findsOneWidget);
      expect(find.text('Reorder'), findsOneWidget);
      expect(find.text('#1'), findsAtLeastNWidgets(2));
      expect(find.text('Yuuki Yuuna wa Yuusha de Aru'), findsOneWidget);
      expect(find.text('Yuuna Yuuki'), findsOneWidget);

      // Verify face framing on favorite character portrait before scrolling
      final cached = tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage).first);
      expect(cached.alignment, const Alignment(0, -0.35));

      // Scroll down to Studios showcase pill
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Studio Gokumi'), findsOneWidget);

      // Switch to Chars filter tab cleanly (scroll back up & ensure chip is in view)
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.text('Chars (1)'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Chars (1)'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Yuuna Yuuki'), findsOneWidget);
    });
  });

  group('Activity Likes Viewer, Redesigned Bio & YouTube Playback Tests', () {
    test('YoutubeUrlUtil extracts video IDs across all formats and builds nocookie embeds', () {
      const id = 'dQw4w9WgXcQ';
      expect(YoutubeUrlUtil.extractVideoId('https://www.youtube.com/watch?v=$id'), id);
      expect(YoutubeUrlUtil.extractVideoId('https://youtu.be/$id?t=12'), id);
      expect(YoutubeUrlUtil.extractVideoId('https://www.youtube.com/shorts/$id'), id);
      expect(YoutubeUrlUtil.extractVideoId('https://www.youtube.com/live/$id'), id);
      expect(YoutubeUrlUtil.extractVideoId('https://www.youtube.com/embed/$id'), id);
      expect(YoutubeUrlUtil.extractVideoId('https://music.youtube.com/watch?v=$id'), id);
      expect(YoutubeUrlUtil.extractVideoId(id), id);
      expect(
        YoutubeUrlUtil.embedUrl('https://youtu.be/$id', autoplay: true),
        'https://www.youtube-nocookie.com/embed/$id?autoplay=1&playsinline=1&rel=0&modestbranding=1',
      );
      expect(
        YoutubeUrlUtil.thumbnailUrl('https://www.youtube.com/shorts/$id'),
        'https://img.youtube.com/vi/$id/hqdefault.jpg',
      );
    });

    test('AniListBioParser parses youtu.be and shorts inside youtube(...) into BioVideoBlock', () {
      const raw = 'youtube(https://youtu.be/6ICda9fc6oA)\n\nyoutube(https://www.youtube.com/shorts/dQw4w9WgXcQ)';
      final blocks = AniListBioParser.parse(rawBio: raw);
      final videos = blocks.whereType<BioVideoBlock>().toList();
      expect(videos.length, 2);
      expect(videos[0].isYoutube, isTrue);
      expect(videos[0].url, 'https://www.youtube.com/watch?v=6ICda9fc6oA');
      expect(videos[1].isYoutube, isTrue);
      expect(videos[1].url, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
    });

    testWidgets('ActivityCard shows Liked-by preview strip with names and opens Likes callback',
        (tester) async {
      var likesTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: ActivityCard(
              activity: {
                '__typename': 'TextActivity',
                'id': 50,
                'text': 'YuYuYu rewatch night!',
                'likeCount': 3,
                'replyCount': 0,
                'isLiked': false,
                'createdAt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
                'user': {'id': 1, 'name': 'PdBear', 'avatar': {}},
                'likes': [
                  {'id': 2, 'name': 'Yuuna', 'avatar': {}},
                  {'id': 3, 'name': 'Mimori', 'avatar': {}},
                ],
              },
              accentColor: YuYuYuAssets.heroines.first.accentColor,
              currentViewerId: 1,
              onUserTap: () {},
              onLikeTap: () {},
              onLikesCountTap: () => likesTapped = true,
              onCommentsTap: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Liked by Yuuna & 2 others'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('activity_likes_preview')));
      await tester.pump();
      expect(likesTapped, isTrue);
    });

    testWidgets(
        'AniListBioWidget renders redesigned header, YouTube preview card, and empty template CTA',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Populated Bio with YouTube link
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AniListBioWidget(
                bio: 'Hello! youtube(https://youtu.be/6ICda9fc6oA)',
                accentColor: YuYuYuAssets.heroines.first.accentColor,
                isOwn: true,
                onSaveBio: (_) async => true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('About & Bio'), findsOneWidget);
      expect(find.text('Play YouTube Video'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('Popup'), findsOneWidget);

      // 2. Empty own Bio renders invitation with Write Bio & Use Template
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: AniListBioWidget(
              bio: '',
              accentColor: YuYuYuAssets.heroines.first.accentColor,
              isOwn: true,
              onSaveBio: (_) async => true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Express Yourself'), findsOneWidget);
      expect(find.text('Write Bio'), findsOneWidget);
      expect(find.text('Use Template'), findsOneWidget);
    });
  });

  group('Release Date Sort, Friend Lists & True Random Pick Tests', () {
    test('MediaListScreen.releaseDateSortKey extracts YYYYMMDD, seasonYear fallback & 0 for unknown', () {
      expect(
        MediaListScreen.releaseDateSortKey({
          'startDate': {'year': 2024, 'month': 4, 'day': 12},
        }),
        20240412,
      );
      expect(
        MediaListScreen.releaseDateSortKey({
          'seasonYear': 2014,
          'startDate': {'year': null, 'month': null, 'day': null},
        }),
        20140000,
      );
      expect(MediaListScreen.releaseDateSortKey({'startDate': null}), 0);
    });

    testWidgets(
        'MediaListScreen loads friend list read-only with Release Date sort and zero +1 buttons',
        (tester) async {
      SharedPreferences.setMockInitialValues({'key_is_guest': true});
      final prefs = await SharedPreferences.getInstance();
      final friendRepo = _FakeFriendMediaListRepository();
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mediaListRepositoryProvider.overrideWithValue(friendRepo),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const MediaListScreen(
              type: 'ANIME',
              userId: 99,
              userName: 'Mimori',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Mimori's Anime"), findsOneWidget);
      expect(find.text('Older Show'), findsOneWidget);
      expect(find.text('Newer Show'), findsOneWidget);
      // Read-only friend list hides +1 increment buttons
      expect(find.text('+1'), findsNothing);

      // Open Sort menu -> verify Release Date (Newest) & (Oldest) options
      await tester.tap(find.text('Last Updated'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Release Date (Newest)'), findsOneWidget);
      expect(find.text('Release Date (Oldest)'), findsOneWidget);

      await tester.ensureVisible(find.text('Release Date (Newest)'));
      await tester.tap(find.text('Release Date (Newest)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Release Date (Newest)'), findsOneWidget);
      // Newer Show (2025) should appear above Older Show (2014)
      final newerTop = tester.getTopLeft(find.text('Newer Show')).dy;
      final olderTop = tester.getTopLeft(find.text('Older Show')).dy;
      expect(newerTop, lessThan(olderTop));
    });

    test('SearchRepository.fetchRandomMediaBatch discovers across random pages with filters',
        () async {
      final api = _MockRandomSearchApiClient();
      final repo = SearchRepository(api);

      final res = await repo.fetchRandomMediaBatch(
        type: 'ANIME',
        genreIn: const ['Mahou Shoujo'],
        includeAdult: false,
        seed: 42,
      );

      expect(res.lastPage, 50);
      expect(res.media.length, 1);
      expect(res.media.first['id'], 20800);
      // Verify it queried page 1 first then a randomized page in 1..50
      expect(api.requestedPages.first, 1);
      expect(api.requestedPages.last, inInclusiveRange(1, 50));
      expect(api.lastVariables?['isAdult'], isFalse);
      expect(api.lastVariables?['genreIn'], ['Mahou Shoujo']);
    });

    testWidgets(
        'RandomPickSheet fetches async batch, displays metadata, and fires Spin Again once per tap',
        (tester) async {
      var fetchCalls = 0;
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: RandomPickSheet(
              mediaList: const [],
              titlePreference: 'ROMAJI',
              contextTitle: 'Random Anime Pick',
              onFetchMore: () async {
                fetchCalls++;
                return [
                  {
                    'id': 20800,
                    'format': 'TV',
                    'episodes': 12,
                    'averageScore': 84,
                    'seasonYear': 2014,
                    'genres': ['Drama', 'Mahou Shoujo'],
                    'title': {'romaji': 'Yuuki Yuuna wa Yuusha de Aru'},
                    'coverImage': {},
                  },
                  {
                    'id': 122292,
                    'format': 'TV',
                    'episodes': 12,
                    'averageScore': 82,
                    'seasonYear': 2021,
                    'genres': ['Action', 'Drama'],
                    'title': {'romaji': 'Yuuki Yuuna wa Yuusha de Aru: Dai Mankai no Shou'},
                    'coverImage': {},
                  },
                ];
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(fetchCalls, 1);
      expect(find.text('TV'), findsOneWidget);
      expect(find.text('12 eps'), findsOneWidget);
      expect(find.text('★ 84%').evaluate().isNotEmpty || find.text('★ 82%').evaluate().isNotEmpty,
          isTrue);

      // Tap Spin Again once -> triggers fetch (since only 1 unseen left <= 2 threshold)
      await tester.tap(find.text('Spin Again'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(fetchCalls, 2);
    });
  });

  group('Mankai AniList Wrapped Tests', () {
    test('WrappedCalculator.compute computes YoY stats, Hot Take, social pulse & 22-Hero match',
        () {
      expect(WrappedCalculator.normalizeScore(8.5, 'POINT_10_DECIMAL'), 85.0);
      expect(WrappedCalculator.normalizeScore(4.0, 'POINT_5'), 80.0);

      final raw = _buildSampleWrappedRaw();
      final summary = WrappedCalculator.compute(raw, year: 2026, referenceYear: 2026);

      expect(summary.animeCompleted, 2);
      expect(summary.animeCompletedDelta, 1); // 2 in 2026 vs 1 in 2025
      expect(summary.episodesWatched, 24); // 1-12 Gochuumon + 1-12 Yuuki Yuuna rewatch in 2026
      expect(summary.animeRewatches, 1);
      expect(summary.mangaCompleted, 1);
      expect(summary.chaptersRead, 45);
      expect(summary.firstCompleted?.titleRomaji, 'Yuuki Yuuna wa Yuusha de Aru');
      expect(summary.lastCompleted?.titleRomaji, 'Gochuumon wa Usagi desu ka?');
      expect(summary.hottestTake?.scoreDiff, 20); // 95 - 75
      expect(summary.biggestFanName, 'CrossRein');
      expect(summary.biggestFanLikes, 2);
      expect(summary.daysActive, 2);
      expect(summary.statusPostsCount, 1);
      expect(summary.listActivityCount, 2);
      expect(summary.monthlyActivityCurrent.length, 12);
      expect(summary.monthlyActivityPrev.length, 12);
      expect(summary.genreRadarCurrent.length, 12);
      expect(summary.topTags.any((t) => t.name == 'Magic'), isTrue);
      expect(
        YuYuYuAssets.heroines.any((h) => h.id == summary.matchedHeroId),
        isTrue,
      );

      // All-Time includes historical repeats + 2025 entries
      final allTime = WrappedCalculator.compute(raw, year: null, referenceYear: 2026);
      expect(allTime.episodesWatched, 60); // 24 (Yuuna+repeat) + 12 (Gochiusa) + 24 (2025)
    });

    test(
        'WrappedCalculator protects against bulk imports, partial dates, PLANNING entries & end-of-month days',
        () {
      // 1. Exact month clamping (Jan 31, Mar 31, Leap Feb 29)
      final (jan31, janKnown) = WrappedCalculator.parseFuzzyDateWithPrecision(
          {'year': 2025, 'month': 1, 'day': 31});
      expect(jan31, DateTime(2025, 1, 31));
      expect(janKnown, isTrue);

      final (feb29, _) = WrappedCalculator.parseFuzzyDateWithPrecision(
          {'year': 2024, 'month': 2, 'day': 31});
      expect(feb29, DateTime(2024, 2, 29));

      final (yearOnly, hasMonth) =
          WrappedCalculator.parseFuzzyDateWithPrecision({'year': 2025, 'month': null});
      expect(yearOnly, DateTime(2025, 1, 1));
      expect(hasMonth, isFalse);

      // 2. Progress string parser
      expect(WrappedCalculator.parseActivityProgressDelta('watched episode', '5 - 12'), 8);
      expect(WrappedCalculator.parseActivityProgressDelta('read chapter', '42'), 1);
      expect(WrappedCalculator.parseActivityProgressDelta('plans to watch', '1'), 0);

      // 3. Bulk undated import + PLANNING exclusion + partial-date Jan-spike prevention
      final bulkEntries = List.generate(
        20,
        (i) => WrappedMediaEntry(
          mediaId: 9000 + i,
          type: 'ANIME',
          format: 'TV',
          listStatus: 'COMPLETED',
          titleRomaji: 'Bulk Imported #$i',
          rawScore: 85,
          normalizedScore: 85,
          globalAverageScore: 75,
          progress: 12,
          progressVolumes: 0,
          totalEpisodesOrChapters: 12,
          durationMinutes: 24,
          repeat: 3,
          isAdult: false,
          completedAt: null,
          startedAt: null,
          updatedAt: DateTime(2024, 1, 2, 10, i),
          genres: const ['Action'],
          tags: const ['Swordplay'],
          studios: const [],
        ),
      );
      final planningEntry = WrappedMediaEntry(
        mediaId: 7777,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'PLANNING',
        titleRomaji: 'Should Never Appear',
        rawScore: 100,
        normalizedScore: 100,
        globalAverageScore: 50,
        progress: 0,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        completedAt: DateTime(2025, 1, 1),
        completedMonthKnown: false,
        genres: const ['Drama'],
        tags: const [],
        studios: const [],
      );
      final yearOnlyCompleted = WrappedMediaEntry(
        mediaId: 8888,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Year Only Show',
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 80,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 4, // historical repeats shouldn't multiply into 2025!
        isAdult: false,
        completedAt: DateTime(2025, 1, 1),
        completedMonthKnown: false,
        genres: const ['Comedy'],
        tags: const [],
        studios: const [],
      );

      final raw = WrappedRawData(
        userId: 55,
        userName: 'Tester',
        scoreFormat: 'POINT_100',
        animeEntries: [...bulkEntries, planningEntry, yearOnlyCompleted],
        mangaEntries: const [],
        activities: const [],
      );

      final summary2024 = WrappedCalculator.compute(raw, year: 2024, referenceYear: 2026);
      expect(summary2024.animeCompleted, 0);
      expect(summary2024.episodesWatched, 0);

      final summary2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);
      expect(summary2025.animeCompleted, 1); // Only Year Only Show; PLANNING excluded
      expect(summary2025.episodesWatched, 12); // Lifetime repeat=4 not inflated into 2025
      expect(summary2025.monthlyActivityCurrent[0], 0); // Month-unknown date did not spike Jan!
      expect(summary2025.topAnime.any((e) => e.mediaId == 7777), isFalse);
    });

    test(
        'WrappedCalculator 2-pass prevents ID_DESC double-counting & preserves rewatched 2025 completions',
        () {
      // Simulate ID_DESC order: 'completed' activity arrives BEFORE 'watched episode 1 - 11'
      // AND entry completedAt was overwritten to 2026 during a later rewatch.
      final rewatchedEntry = WrappedMediaEntry(
        mediaId: 30001,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Rewatched Show',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 80,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 1,
        isAdult: false,
        startedAt: DateTime(2025, 3, 1),
        completedAt: DateTime(2026, 1, 15), // overwritten by 2026 rewatch!
        genres: const ['Drama'],
        tags: const ['Magic'],
        studios: const [],
      );

      final raw = WrappedRawData(
        userId: 77,
        userName: 'Tester',
        scoreFormat: 'POINT_100',
        animeEntries: [rewatchedEntry],
        mangaEntries: const [],
        activities: [
          // ID_DESC order: newest ('completed') comes BEFORE 'watched episode 1 - 11'
          WrappedActivitySample(
            id: 200,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 3, 20),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 30001,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 199,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 3, 10),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 11',
            mediaId: 30001,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
        ],
      );

      final summary2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);
      // Must count 12 (11 from '1 - 11' + 1 final episode for 'completed'), NOT 23!
      expect(summary2025.episodesWatched, 12);
      // Must still credit completion in 2025 despite completedAt overwritten to 2026!
      expect(summary2025.animeCompleted, 1);
    });

    test(
        'WrappedCalculator chronological state machine handles same-year watch+rewatch, cross-year finish, partial vs full rewatch & tie-breaker',
        () {
      expect(WrappedCalculator.parseActivityRange('watched episode', '1 - 12'), (12, 12));
      expect(WrappedCalculator.parseActivityRange('rewatched episode', '8'), (1, 8));
      expect(WrappedCalculator.parseActivityRange('plans to watch', '1 - 12'), (0, null));
      expect(WrappedCalculator.parseActivityRange('completed', null), (0, null));

      final showWatchAndRewatch = WrappedMediaEntry(
        mediaId: 40001,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Double Run Show',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 80,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 1,
        isAdult: false,
        startedAt: DateTime(2025, 2, 1),
        completedAt: DateTime(2025, 3, 1),
        genres: const ['Action'],
        tags: const [],
        studios: const [],
      );

      final crossYearShow = WrappedMediaEntry(
        mediaId: 40002,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Cross Year Show',
        rawScore: 88,
        normalizedScore: 88,
        globalAverageScore: 78,
        progress: 24,
        progressVolumes: 0,
        totalEpisodesOrChapters: 24,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2024, 11, 1),
        completedAt: DateTime(2025, 1, 10),
        genres: const ['Drama'],
        tags: const [],
        studios: const [],
      );

      final partialRewatchShow = WrappedMediaEntry(
        mediaId: 40003,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Partial Rewatch Show',
        rawScore: 85,
        normalizedScore: 85,
        globalAverageScore: 80,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2023, 4, 1),
        completedAt: DateTime(2023, 5, 1),
        genres: const ['Comedy'],
        tags: const [],
        studios: const [],
      );

      final fullBareRewatchShow = WrappedMediaEntry(
        mediaId: 40004,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Full Rewatch Show',
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 82,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 1,
        isAdult: false,
        startedAt: DateTime(2022, 5, 1),
        completedAt: DateTime(2022, 6, 1),
        genres: const ['Fantasy'],
        tags: const [],
        studios: const [],
      );

      final droppedIn2025Show = WrappedMediaEntry(
        mediaId: 40005,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'CURRENT', // resumed later in 2026
        titleRomaji: 'Later Resumed Show',
        rawScore: 60,
        normalizedScore: 60,
        globalAverageScore: 70,
        progress: 5,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 4, 1),
        completedAt: null,
        genres: const ['Action'],
        tags: const [],
        studios: const [],
      );

      final raw = WrappedRawData(
        userId: 88,
        userName: 'StateTester',
        scoreFormat: 'POINT_100',
        animeEntries: [
          showWatchAndRewatch,
          crossYearShow,
          partialRewatchShow,
          fullBareRewatchShow,
          droppedIn2025Show,
        ],
        mangaEntries: const [],
        // Unsorted ID_DESC order to ensure chronological state machine sorts first.
        activities: [
          // 2025-05-01: dropped 40005
          WrappedActivitySample(
            id: 509,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 5, 1, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'dropped',
            progressText: null,
            mediaId: 40005,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // 2025-04-12: 2 low-delta activities (tie count=2 vs Mar 06, lower delta=2)
          WrappedActivitySample(
            id: 508,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 4, 12, 18),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched episode',
            progressText: '8',
            mediaId: 40003,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 507,
            kind: 'TEXT',
            createdAt: DateTime(2025, 4, 12, 10),
            replyCount: 0,
            likedByNames: const [],
          ),
          // 2025-03-06: 2 activities with total progress delta = 12 (wins Most Active Day tie!)
          WrappedActivitySample(
            id: 506,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 3, 6, 20),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: null,
            mediaId: 40004,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 505,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 3, 6, 15),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched episode',
            progressText: '1 - 12',
            mediaId: 40001,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // Earlier in 2025 for 40001: watched 1 - 11 then completed (= 12 eps)
          WrappedActivitySample(
            id: 504,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 3, 1, 20),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 40001,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 503,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 2, 10, 20),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 11',
            mediaId: 40001,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // Cross-year 40002: 2025 finishes 21 - 23 + completed (= 4 eps), 2024 had 1 - 20 (= 20 eps)
          WrappedActivitySample(
            id: 502,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 1, 10, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 40002,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 501,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 1, 5, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '21 - 23',
            mediaId: 40002,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 500,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2024, 12, 20, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 20',
            mediaId: 40002,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
        ],
      );

      final summary2024 = WrappedCalculator.compute(raw, year: 2024, referenceYear: 2026);
      expect(summary2024.episodesWatched, 20);
      expect(summary2024.animeCompleted, 0);

      final summary2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);
      // 40001: 12+12=24, 40002: 4, 40003: 1 (partial rewatch), 40004: 12 (full bare rewatch) => 41 eps
      expect(summary2025.episodesWatched, 41);
      // Completion events: 40001 (watch + full rewatch = 2), 40002 (1), 40004 (1) => 4
      expect(summary2025.animeCompleted, 4);
      // Rewatches: 40001 full rewatch + 40004 bare rewatch = 2 (40003 partial ep 8 = 0)
      expect(summary2025.animeRewatches, 2);
      // Activity-driven drop preserved even though entry is now CURRENT
      expect(summary2025.animeDropped, 1);
      // Tie-breaker picks Mar 06 (12 eps delta vs Apr 12's 1 ep delta)
      expect(summary2025.mostActiveDayLabel, 'Mar 06');
    });

    test(
        'WrappedCalculator filters pre-account years, ranks favourites/TV #1, fixes single-shot/mid-run rewatches & Most Active Day by progress',
        () {
      final gochiusaBloom = WrappedMediaEntry(
        mediaId: 104198,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'REPEATING',
        titleRomaji: 'Gochuumon wa Usagi desu ka? BLOOM',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 78,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 4,
        isAdult: false,
        startedAt: DateTime(2025, 6, 1),
        completedAt: DateTime(2025, 6, 1),
        genres: const ['Comedy', 'Slice of Life'],
        tags: const [],
        studios: const [],
      );

      final priPriSpecial = WrappedMediaEntry(
        mediaId: 50002,
        type: 'ANIME',
        format: 'SPECIAL',
        listStatus: 'COMPLETED',
        titleRomaji: 'PriPri Special',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 80,
        progress: 1,
        progressVolumes: 0,
        totalEpisodesOrChapters: 1,
        durationMinutes: 5,
        repeat: 7,
        isAdult: false,
        startedAt: DateTime(2025, 10, 29),
        completedAt: DateTime(2025, 10, 29),
        genres: const ['Action'],
        tags: const [],
        studios: const [],
      );

      final singleShotRewatchShow = WrappedMediaEntry(
        mediaId: 50003,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Princess Principal',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 75,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 7,
        isAdult: false,
        startedAt: DateTime(2025, 6, 25),
        completedAt: DateTime(2025, 6, 25),
        genres: const ['Action'],
        tags: const [],
        studios: const [],
      );

      final midRunRewatchShow = WrappedMediaEntry(
        mediaId: 50004,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Mid Run Rewatch Show',
        rawScore: 8,
        normalizedScore: 80,
        globalAverageScore: 72,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 7, 1),
        completedAt: DateTime(2025, 8, 1),
        genres: const ['Comedy'],
        tags: const [],
        studios: const [],
      );

      final silentCurrent2025 = WrappedMediaEntry(
        mediaId: 50005,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'CURRENT',
        titleRomaji: 'Fall 2025 Watched In 2026',
        rawScore: 0,
        normalizedScore: 0,
        globalAverageScore: 80,
        progress: 22,
        progressVolumes: 0,
        totalEpisodesOrChapters: 24,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 12, 1),
        completedAt: null,
        genres: const ['Drama'],
        tags: const [],
        studios: const [],
      );

      final preAccount2017Entry = WrappedMediaEntry(
        mediaId: 50006,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Classroom of the Elite',
        rawScore: 8,
        normalizedScore: 80,
        globalAverageScore: 78,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2017, 10, 17),
        completedAt: null,
        genres: const ['Drama'],
        tags: const [],
        studios: const [],
      );

      final stray2021Manga = WrappedMediaEntry(
        mediaId: 50007,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'CURRENT',
        titleRomaji: 'Makeine',
        rawScore: 8,
        normalizedScore: 80,
        globalAverageScore: 80,
        progress: 10,
        progressVolumes: 0,
        totalEpisodesOrChapters: 0,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2021, 8, 11),
        completedAt: null,
        genres: const ['Comedy'],
        tags: const [],
        studios: const [],
      );

      final mangaKubo = WrappedMediaEntry(
        mediaId: 50008,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Kubo-san',
        rawScore: 9,
        normalizedScore: 90,
        globalAverageScore: 80,
        progress: 144,
        progressVolumes: 0,
        totalEpisodesOrChapters: 144,
        durationMinutes: 0,
        repeat: 1,
        isAdult: false,
        startedAt: DateTime(2024, 5, 1),
        completedAt: DateTime(2024, 6, 1),
        genres: const ['Romance'],
        tags: const [],
        studios: const [],
      );

      final raw = WrappedRawData(
        userId: 6550560,
        userName: 'PdBear',
        userCreatedAt: DateTime(2024, 1, 2),
        favouriteAnimeIds: const [104198], // Gochiusa BLOOM is user favourite!
        scoreFormat: 'POINT_10_DECIMAL',
        animeEntries: [
          gochiusaBloom,
          priPriSpecial,
          singleShotRewatchShow,
          midRunRewatchShow,
          silentCurrent2025,
          preAccount2017Entry,
        ],
        mangaEntries: [stray2021Manga, mangaKubo],
        activities: [
          // Single-shot rewatched '12' -> credits full 12 eps + 1 rewatch
          WrappedActivitySample(
            id: 600,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 25, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 50003,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // Gochiusa BLOOM completion in 2025
          WrappedActivitySample(
            id: 601,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 1, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 104198,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // PriPri Special completion
          WrappedActivitySample(
            id: 602,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 10, 29, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1',
            mediaId: 50002,
            mediaType: 'ANIME',
            mediaDuration: 5,
          ),
          // Mid-run rewatch followed by watched episode + completed => 0 fake rewatches
          WrappedActivitySample(
            id: 603,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 10, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 5',
            mediaId: 50004,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 604,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 12, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched episode',
            progressText: '1 - 5',
            mediaId: 50004,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 605,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 15, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '6 - 11',
            mediaId: 50004,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          WrappedActivitySample(
            id: 606,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 16, 12),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 50004,
            mediaType: 'ANIME',
            mediaDuration: 24,
          ),
          // Mar 06: 2 manga activities totaling 47 chapters -> beats Aug 03 (8 acts, 10 eps)
          WrappedActivitySample(
            id: 610,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 3, 6, 10),
            replyCount: 0,
            likedByNames: const [],
            status: 'read chapter',
            progressText: '58 - 67',
            mediaId: 50008,
            mediaType: 'MANGA',
          ),
          WrappedActivitySample(
            id: 611,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 3, 6, 17),
            replyCount: 0,
            likedByNames: const [],
            status: 'reread chapter',
            progressText: '79 - 115',
            mediaId: 50008,
            mediaType: 'MANGA',
          ),
          // Aug 03: 8 low-progress acts (1 ep each)
          for (int k = 0; k < 8; k++)
            WrappedActivitySample(
              id: 620 + k,
              kind: 'ANIME_LIST',
              createdAt: DateTime(2025, 8, 3, 18, k),
              replyCount: 0,
              likedByNames: const [],
              status: 'watched episode',
              progressText: '${k + 1}',
              mediaId: 50009 + k,
              mediaType: 'ANIME',
              mediaDuration: 24,
            ),
        ],
      );

      final summary2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);
      // 1. Pre-account stray years (2017, 2021) must not appear in availableYears
      expect(summary2025.availableYears.contains(2017), isFalse);
      expect(summary2025.availableYears.contains(2021), isFalse);
      expect(summary2025.availableYears, containsAll([2026, 2025, 2024]));

      // 2. Top 1 Anime must be user favourite Gochiusa BLOOM (not Princess Principal repeat=7!)
      expect(summary2025.topAnime.first.mediaId, 104198);
      // Among non-favs with score 100, TV (50003) beats SPECIAL (50002)
      expect(summary2025.topAnime[1].mediaId, 50003);

      // 3. Rewatches: 50003 (1) + Gochiusa (1) + PriPri (1) = 3 (MidRun 50004 = 0!)
      expect(summary2025.animeRewatches, 3);

      // 4. Episodes: 12 (50003) + 12 (104198) + 1 (50002) + 17 (50004: 5+5+6+1) + 8 (Aug 03) = 50;
      //    silentCurrent2025 (22 eps) must NOT be dumped into 2025!
      expect(summary2025.episodesWatched, 50);

      // 5. Most Active Day picks Mar 06 (47 ch) over Aug 03 (8 acts, 8 eps)
      expect(summary2025.mostActiveDayLabel, 'Mar 06');
    });

    test(
        'WrappedCalculator deduplicates franchises via relations, boosts rewatched new anime in topNewAnime, and separates topRewatchAnime',
        () {
      WrappedMediaEntry animeEntry({
        required int id,
        required String title,
        String format = 'TV',
        double score = 100,
        int repeat = 0,
        int avgScore = 80,
        List<int> related = const [],
      }) {
        return WrappedMediaEntry(
          mediaId: id,
          type: 'ANIME',
          format: format,
          listStatus: 'COMPLETED',
          titleRomaji: title,
          rawScore: score / 10,
          normalizedScore: score,
          globalAverageScore: avgScore,
          progress: format == 'MOVIE' ? 1 : 12,
          progressVolumes: 0,
          totalEpisodesOrChapters: format == 'MOVIE' ? 1 : 12,
          durationMinutes: format == 'MOVIE' ? 110 : 24,
          repeat: repeat,
          isAdult: false,
          startedAt: DateTime(2025, 1, 10),
          completedAt: DateTime(2025, 6, 1),
          genres: const ['Mahou Shoujo', 'Action'],
          tags: const [],
          studios: const [],
          relatedMediaIds: related,
        );
      }

      final gochiusa = animeEntry(id: 104198, title: 'Gochiusa BLOOM', repeat: 4, avgScore: 78);
      final madokaTv = animeEntry(
        id: 9756,
        title: 'Madoka TV',
        format: 'TV',
        repeat: 6,
        avgScore: 83,
        related: const [11977, 11979, 11981],
      );
      final madokaM1 = animeEntry(
        id: 11977,
        title: 'Madoka Movie 1',
        format: 'MOVIE',
        repeat: 6,
        avgScore: 80,
        related: const [9756, 11979, 11981],
      );
      final madokaM2 = animeEntry(
        id: 11979,
        title: 'Madoka Movie 2',
        format: 'MOVIE',
        repeat: 6,
        avgScore: 82,
        related: const [9756, 11977, 11981],
      );
      final madokaM3 = animeEntry(
        id: 11981,
        title: 'Madoka Rebellion',
        format: 'MOVIE',
        repeat: 6,
        avgScore: 84, // higher avgScore than TV, but formatTier prefers TV!
        related: const [9756, 11977, 11979],
      );
      final priPriTv = animeEntry(
        id: 98505,
        title: 'Princess Principal',
        format: 'TV',
        repeat: 7,
        avgScore: 75,
        related: const [101595],
      );
      final priPriCh1 = animeEntry(
        id: 101595,
        title: 'PriPri Crown Handler 1',
        format: 'MOVIE',
        repeat: 7,
        avgScore: 77,
        related: const [98505],
      );
      final silentWitchNew = animeEntry(
        id: 80001,
        title: 'Silent Witch',
        format: 'TV',
        repeat: 2, // Watched first time in 2025 + rewatched 2x with friends!
        avgScore: 75,
      );
      final yozakuraNew = animeEntry(
        id: 80002,
        title: 'Yozakura New',
        format: 'TV',
        repeat: 3, // Rewatched later in 2026, 0 rewatches in 2025!
        avgScore: 85,
      );

      final raw = WrappedRawData(
        userId: 99,
        userName: 'FranchiseTester',
        userCreatedAt: DateTime(2024, 1, 1),
        favouriteAnimeIds: const [104198, 9756, 98505],
        scoreFormat: 'POINT_10_DECIMAL',
        animeEntries: [
          gochiusa,
          madokaTv,
          madokaM1,
          madokaM2,
          madokaM3,
          priPriTv,
          priPriCh1,
          silentWitchNew,
          yozakuraNew,
        ],
        mangaEntries: const [],
        activities: [
          // Pure rewatches (no 'completed' first watch in 2025)
          WrappedActivitySample(
            id: 700,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 104198,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 701,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 19),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 9756,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 702,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 19, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1',
            mediaId: 11977,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 703,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 19, 2),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1',
            mediaId: 11979,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 704,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 7, 19, 3),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1',
            mediaId: 11981,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 705,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 25),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 98505,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 706,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 26),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '1',
            mediaId: 101595,
            mediaType: 'ANIME',
          ),
          // Brand-new 2025 Silent Witch: first completed + 2x rewatched with friends
          WrappedActivitySample(
            id: 710,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 8, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 11',
            mediaId: 80001,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 711,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 8, 2),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 80001,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 712,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 9, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 80001,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 713,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 10, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched',
            progressText: '12',
            mediaId: 80001,
            mediaType: 'ANIME',
          ),
          // Brand-new 2025 YozakuraNew: completed once, 0 rewatches
          WrappedActivitySample(
            id: 720,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 5, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 11',
            mediaId: 80002,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 721,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 5, 2),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 80002,
            mediaType: 'ANIME',
          ),
        ],
      );

      final s2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);
      // 1. Top Anime has 5 distinct franchises (TV Madoka & TV PriPri win over Movies)
      expect(s2025.topAnime.map((e) => e.mediaId).toList(), [
        104198, // Gochiusa BLOOM
        9756, // Madoka TV (other 3 movies deduplicated)
        98505, // Princess Principal TV (Crown Handler 1 deduplicated)
        80002, // Yozakura New (global 85)
        80001, // Silent Witch (global 75)
      ]);

      // 2. Best New in 2025 keeps Silent Witch AND boosts it #1 over Yozakura via 2x same-year rewatches!
      expect(s2025.topNewAnime.map((e) => e.mediaId).toList(), [80001, 80002]);

      // 3. Top Rewatches 2025 includes only pure rewatches (excludes Silent Witch) & deduplicates franchises!
      expect(s2025.topRewatchAnime.map((e) => e.mediaId).toList(), [104198, 9756, 98505]);

      // 4. All-Time keeps topNewAnime/topRewatchAnime empty while deduplicating topAnime
      final sAll = WrappedCalculator.compute(raw, year: null, referenceYear: 2026);
      expect(sAll.topNewAnime, isEmpty);
      expect(sAll.topRewatchAnime, isEmpty);
      expect(sAll.topAnime.map((e) => e.mediaId).toList(), [
        104198,
        9756,
        98505,
        80002,
        80001,
      ]);
    });

    test(
        'WrappedCalculator enforces whole-Wrapped accuracy for Top Manga split, bare completed=1ch, mid-season rewatch->completed=0, Backlog Survivor, & DROPPED taste exclusion',
        () {
      // 1. Active ongoing scored manga (Arifureta) -> should enter topManga & topNewManga
      final arifuretaManga = WrappedMediaEntry(
        mediaId: 86274,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Arifureta Manga',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 75,
        progress: 103,
        progressVolumes: 0,
        totalEpisodesOrChapters: 0,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 1, 2),
        completedAt: null,
        genres: const ['Fantasy'],
        tags: const ['Isekai'],
        studios: const [],
      );

      // 2. Pure reread manga (Kubo-san) -> topManga & topRereadManga
      final kuboManga = WrappedMediaEntry(
        mediaId: 112981,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Kubo-san',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 81,
        progress: 158,
        progressVolumes: 0,
        totalEpisodesOrChapters: 158,
        durationMinutes: 0,
        repeat: 1,
        isAdult: false,
        startedAt: DateTime(2025, 7, 1),
        completedAt: DateTime(2025, 7, 3),
        genres: const ['Comedy', 'Romance'],
        tags: const ['School'],
        studios: const [],
      );

      // 3. Bare completed (no progress, startedAt==null, 60 ch) -> credits 1 chapter only!
      final bareCompletedManga = WrappedMediaEntry(
        mediaId: 132233,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Class no Daikirai',
        rawScore: 6,
        normalizedScore: 60,
        globalAverageScore: 70,
        progress: 60,
        progressVolumes: 0,
        totalEpisodesOrChapters: 60,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        startedAt: null,
        completedAt: DateTime(2025, 3, 22),
        genres: const ['Romance'],
        tags: const [],
        studios: const [],
      );

      // 4. Zero-activity undated-start silent manga (Unnamed Memory) -> excluded from 2025!
      final silentUndatedManga = WrappedMediaEntry(
        mediaId: 120040,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Unnamed Memory Silent',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 78,
        progress: 63,
        progressVolumes: 0,
        totalEpisodesOrChapters: 63,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        startedAt: null,
        completedAt: DateTime(2025, 6, 1),
        genres: const ['Drama'],
        tags: const ['Tragedy'],
        studios: const [],
      );

      // 5. Anime with mid-season rewatch immediately before completed (GQuuuuuuX) -> 0 fake rewatch!
      final gquuuuuux = WrappedMediaEntry(
        mediaId: 90001,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'GQuuuuuuX',
        rawScore: 8,
        normalizedScore: 80,
        globalAverageScore: 76,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 4, 9),
        completedAt: DateTime(2025, 6, 25),
        genres: const ['Sci-Fi'],
        tags: const ['Mecha'],
        studios: const ['Khara'],
      );

      // 6. 2022->2024 anime rewatched 1 ep in 2025 -> must NOT pollute 2025 Backlog Survivor!
      final oldLongBacklogAnime = WrappedMediaEntry(
        mediaId: 90002,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Honzuki Old Span',
        rawScore: 10,
        normalizedScore: 100,
        globalAverageScore: 78,
        progress: 14,
        progressVolumes: 0,
        totalEpisodesOrChapters: 14,
        durationMinutes: 24,
        repeat: 2,
        isAdult: false,
        startedAt: DateTime(2022, 10, 1),
        completedAt: DateTime(2024, 5, 9), // 586 days span, completed in 2024!
        genres: const ['Fantasy'],
        tags: const ['Magic'],
        studios: const ['Ajia-do'],
      );

      // 7. Dropped anime in 2025 -> counted in animeDropped, excluded from Radar/Tags/Studios!
      final droppedAnime = WrappedMediaEntry(
        mediaId: 90003,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'DROPPED',
        titleRomaji: 'Dropped Show',
        rawScore: 4,
        normalizedScore: 40,
        globalAverageScore: 65,
        progress: 2,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        startedAt: DateTime(2025, 2, 1),
        completedAt: null,
        genres: const ['Ecchi'],
        tags: const ['DroppedOnlyTag'],
        studios: const ['DroppedStudio'],
      );

      final raw = WrappedRawData(
        userId: 101,
        userName: 'FullAuditTester',
        userCreatedAt: DateTime(2024, 1, 1),
        scoreFormat: 'POINT_10_DECIMAL',
        animeEntries: [gquuuuuux, oldLongBacklogAnime, droppedAnime],
        mangaEntries: [
          arifuretaManga,
          kuboManga,
          bareCompletedManga,
          silentUndatedManga,
        ],
        activities: [
          // Arifureta read chapters 93 - 103 (= 11 chapters)
          WrappedActivitySample(
            id: 800,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 1, 2),
            replyCount: 0,
            likedByNames: const [],
            status: 'read chapter',
            progressText: '93 - 103',
            mediaId: 86274,
            mediaType: 'MANGA',
          ),
          // Kubo-san reread chapters 150 - 157 (= 8) + reread 158 (= 1) -> 9 chapters & 1 reread
          WrappedActivitySample(
            id: 801,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 7, 2),
            replyCount: 0,
            likedByNames: const [],
            status: 'reread chapter',
            progressText: '150 - 157',
            mediaId: 112981,
            mediaType: 'MANGA',
          ),
          WrappedActivitySample(
            id: 802,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 7, 3),
            replyCount: 0,
            likedByNames: const [],
            status: 'reread',
            progressText: '158',
            mediaId: 112981,
            mediaType: 'MANGA',
          ),
          // Class no Daikirai bare completed (startedAt==null -> +1 chapter, not +60)
          WrappedActivitySample(
            id: 803,
            kind: 'MANGA_LIST',
            createdAt: DateTime(2025, 3, 22),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 132233,
            mediaType: 'MANGA',
          ),
          // GQuuuuuuX: watched 1 - 11, rewatched 1 - 11, then completed -> 0 animeRewatches!
          WrappedActivitySample(
            id: 804,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 15),
            replyCount: 0,
            likedByNames: const [],
            status: 'watched episode',
            progressText: '1 - 11',
            mediaId: 90001,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 805,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 20),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched episode',
            progressText: '1 - 11',
            mediaId: 90001,
            mediaType: 'ANIME',
          ),
          WrappedActivitySample(
            id: 806,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 6, 25),
            replyCount: 0,
            likedByNames: const [],
            status: 'completed',
            progressText: null,
            mediaId: 90001,
            mediaType: 'ANIME',
          ),
          // Honzuki partial rewatch 1 ep in 2025 (completed in 2024)
          WrappedActivitySample(
            id: 807,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 12, 13),
            replyCount: 0,
            likedByNames: const [],
            status: 'rewatched episode',
            progressText: '1',
            mediaId: 90002,
            mediaType: 'ANIME',
          ),
          // Dropped show activity
          WrappedActivitySample(
            id: 808,
            kind: 'ANIME_LIST',
            createdAt: DateTime(2025, 2, 1),
            replyCount: 0,
            likedByNames: const [],
            status: 'dropped',
            progressText: null,
            mediaId: 90003,
            mediaType: 'ANIME',
          ),
        ],
      );

      final s2025 = WrappedCalculator.compute(raw, year: 2025, referenceYear: 2026);

      // Manga accuracy: 11 (Arifureta) + 9 (Kubo-san) + 1 (Class no Daikirai) = 21 (NOT 63 from Unnamed Memory or 60 from Class no Daikirai!)
      expect(s2025.chaptersRead, 21);
      // Manga completed events: Kubo-san reread (1) + Class no Daikirai completed (1) = 2 (Unnamed Memory excluded)
      expect(s2025.mangaCompleted, 2);
      // Mean score excludes silent Unnamed Memory (100, 100, 60 => 86.67)
      expect(s2025.mangaMeanScore, closeTo(86.67, 0.2));
      // Top Manga includes active scored Arifureta, Top New Manga gets Arifureta & Class no Daikirai, Top Rereads gets Kubo-san!
      expect(s2025.topManga.map((e) => e.mediaId), containsAll([86274, 112981, 132233]));
      expect(s2025.topManga.map((e) => e.mediaId).contains(120040), isFalse);
      expect(s2025.topNewManga.map((e) => e.mediaId).toList(), [86274, 132233]);
      expect(s2025.topRereadManga.map((e) => e.mediaId).toList(), [112981]);

      // Mid-season rewatch -> completed counts 0 rewatches and stays in topNewAnime
      expect(s2025.animeRewatches, 0);
      expect(s2025.topNewAnime.map((e) => e.mediaId).toList(), [90001]);

      // Backlog Survivor reflects GQuuuuuuX (2025-completed, 77d), NOT Honzuki (2024-completed 586d!)
      expect(s2025.backlogSurvivorLabel, 'GQuuuuuuX (77d)');

      // DROPPED counted in animeDropped, excluded from Ecchi radar axis, tags, and studios
      expect(s2025.animeDropped, 1);
      final echIdx = s2025.radarAxes.indexOf('ECH');
      expect(s2025.genreRadarCurrent[echIdx], 0.0);
      expect(s2025.topTags.any((t) => t.name == 'DroppedOnlyTag'), isFalse);
      expect(s2025.topStudios.contains('DroppedStudio'), isFalse);
    });

    testWidgets(
        'WrappedScreen renders 9 slides, Bento Poster & 22 YuYuYu Hero themes without overflow',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = _FakeWrappedRepository(_buildSampleWrappedRaw());

      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            wrappedRepositoryProvider.overrideWithValue(fakeRepo),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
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

      // Verify Story Mode Slide 1 + direct Save PNG & Share buttons
      expect(find.text('Mankai Wrapped 2026'), findsWidgets);
      expect(find.textContaining('1 / '), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsOneWidget);
      expect(find.byIcon(Icons.share_rounded), findsOneWidget);

      // Navigate to Slide 2..5 and verify export buttons stay present on all Story slides
      await tester.tap(find.text('Next →'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('2 / '), findsOneWidget);
      expect(find.text('Your Journey Totals'), findsOneWidget);

      for (int step = 0; step < 3; step++) {
        await tester.tap(find.text('Next →'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.textContaining('5 / '), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsOneWidget);
      expect(find.byIcon(Icons.share_rounded), findsOneWidget);

      // Switch to Bento Poster Portrait view & verify balanced charts/studios cards
      await tester.tap(find.text('Bento'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Top Anime'), findsOneWidget);
      expect(find.text('Top Manga'), findsOneWidget);
      expect(find.text('Genre Stats Radar'), findsOneWidget);
      expect(find.text('Format Breakdown'), findsOneWidget);
      expect(find.text('Score Distribution'), findsOneWidget);

      // Switch to Widescreen Bento view & verify zero overflow with IntrinsicHeight & left column charts
      await tester.tap(find.text('Widescreen Bento'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Top Studios & Pace'), findsOneWidget);

      // Switch back to Portrait before Hero picker
      await tester.tap(find.text('Portrait (9:16)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Open 22 YuYuYu Heroes picker sheet & select Mimori
      await tester.tap(find.text('Heroes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('22 YuYuYu Hero Themes'), findsOneWidget);
      expect(YuYuYuAssets.heroines.length, 22);

      await tester.ensureVisible(find.text('Mimori').last);
      await tester.tap(find.text('Mimori').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('Mimori'), findsWidgets);

      // Switching back from Bento to Story must reset slide progress & indicator back to Slide 1
      await tester.tap(find.text('Story'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('1 / '), findsOneWidget);
      expect(find.textContaining('PERSONAL ANILIST WRAPPED'), findsOneWidget);
    });

    testWidgets(
        'WrappedScreen shows non-blocking in-canvas Hero transition card while fetching heavy year activity',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final completer = Completer<WrappedRawData>();
      final sampleRaw = _buildSampleWrappedRaw();
      final fakeRepo = _FakeWrappedRepository(
        sampleRaw,
        yearActivitiesLoaded: false,
        yearLoadCompleter: completer,
      );

      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            wrappedRepositoryProvider.overrideWithValue(fakeRepo),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticGuestController(repo);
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
      expect(find.textContaining('1 / '), findsOneWidget);

      // Select year 2025 -> triggers non-blocking Hero transition card
      await tester.tap(find.text('2025'));
      await tester.pump();

      expect(find.text('Crafting 2025 Wrapped...'), findsOneWidget);
      expect(find.text('2025 • 50 activities (p. 1)'), findsOneWidget);
      expect(find.text('Back to 2026'), findsOneWidget);
      expect(find.text('Please wait...'), findsNothing);
      expect(find.text('Next →'), findsNothing);

      // Completing load dismisses transition card and renders Story navigation
      completer.complete(sampleRaw);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Crafting 2025 Wrapped...'), findsNothing);

      await tester.tap(find.text('Next →'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('2 / '), findsOneWidget);
    });
  });

  group('MediaThemeSongs Tests', () {
    test('parseAndSortThemes sorts numerically, separates Inserts, drops dubs & dedups', () {
      final parsed = MediaDetailRepository.parseAndSortThemes([
        {
          'songType': 'Ending 4',
          'songName': 'Aurora Days',
          'songArtist': 'Suzuko Mimori',
          'songLength': 89.2,
          'isDub': false,
          'audio': 'qeapdf.mp3',
        },
        {
          'songType': 'Ending 1',
          'songName': 'Aurora Days',
          'songArtist': 'Sanshuu Chuugaku Yuusha-bu',
          'songLength': 90,
          'isDub': false,
          'audio': 'zkdur1.mp3',
        },
        {
          'songType': 'Ending 1',
          'songName': 'Aurora Days',
          'songArtist': 'Sanshuu Chuugaku Yuusha-bu',
          'isDub': false,
          'audio': 'zkdur1.mp3',
        },
        {
          'songType': 'Opening 1',
          'songName': 'Hoshi to Hana',
          'songArtist': 'Sanshuu Chuugaku Yuusha-bu',
          'isDub': false,
          'audio': '2ugvn2.mp3',
          'HQ': '0grh9w.webm',
        },
        {
          'songType': 'Opening 1',
          'songName': 'Hoshi to Hana (Dub)',
          'songArtist': 'English Cast',
          'isDub': true,
          'audio': 'dub.mp3',
        },
        {
          'songType': 'Insert Song',
          'songName': 'Yuugao',
          'songArtist': 'Emi Evans',
          'isDub': false,
          'audio': '9ebszj.mp3',
          'MQ': 'yuugao_mq.webm',
        },
      ]);

      expect(parsed['openings']!.length, 1);
      expect(parsed['openings']!.first['shortBadge'], 'OP 1');
      expect(parsed['openings']!.first['audioUrls'], [
        'https://eudist.animemusicquiz.com/2ugvn2.mp3',
        'https://naedist.animemusicquiz.com/2ugvn2.mp3',
      ]);
      expect(parsed['openings']!.first['videoUrls'], [
        'https://eudist.animemusicquiz.com/0grh9w.webm',
        'https://naedist.animemusicquiz.com/0grh9w.webm',
      ]);

      expect(parsed['endings']!.map((e) => e['shortBadge']).toList(), ['ED 1', 'ED 4']);
      expect(parsed['insertSongs']!.length, 1);
      expect(parsed['insertSongs']!.first['name'], 'Yuugao');
      expect(parsed['insertSongs']!.first['shortBadge'], 'IN');
      expect(parsed['insertSongs']!.first['videoUrls'], [
        'https://eudist.animemusicquiz.com/yuugao_mq.webm',
        'https://naedist.animemusicquiz.com/yuugao_mq.webm',
      ]);
    });

    testWidgets('MediaThemeSongsCard supports in-app audio/video & external redirect menu without 360dp overflow', (tester) async {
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
              child: MediaThemeSongsCard(
                animeTitle: 'Yuuki Yuuna wa Yuusha de Aru',
                openings: const [
                  {
                    'type': 'Opening 1',
                    'shortBadge': 'OP 1',
                    'name': 'Hoshi to Hana',
                    'artist': 'Sanshuu Chuugaku Yuusha-bu',
                    'songLength': 90,
                    'audioUrls': ['https://eudist.animemusicquiz.com/2ugvn2.mp3'],
                    'videoUrls': ['https://eudist.animemusicquiz.com/0grh9w.webm'],
                  },
                ],
                endings: const [
                  {
                    'type': 'Ending 1',
                    'shortBadge': 'ED 1',
                    'name': 'Aurora Days',
                    'artist': 'Sanshuu Chuugaku Yuusha-bu',
                    'songLength': 90,
                    'audioUrls': ['https://eudist.animemusicquiz.com/zkdur1.mp3'],
                    'videoUrls': ['https://eudist.animemusicquiz.com/2b3a68.webm'],
                  },
                ],
                insertSongs: const [
                  {
                    'type': 'Insert Song',
                    'shortBadge': 'IN',
                    'name': 'Yuugao',
                    'artist': 'Emi Evans',
                    'songLength': 185,
                    'audioUrls': ['https://eudist.animemusicquiz.com/9ebszj.mp3'],
                    'videoUrls': ['https://eudist.animemusicquiz.com/168zj0.webm'],
                  },
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('3 tracks'), findsOneWidget);
      expect(find.text('Openings (1)'), findsOneWidget);
      expect(find.text('Endings (1)'), findsOneWidget);
      expect(find.text('Inserts (1)'), findsOneWidget);
      expect(find.text('Hoshi to Hana'), findsOneWidget);
      expect(find.byTooltip('Play preview in app'), findsWidgets);
      expect(find.byTooltip('Watch video in app'), findsWidgets);
      expect(find.byTooltip('Watch on AnimeThemes'), findsNothing);
      expect(find.byTooltip('Search on YouTube'), findsNothing);

      // Open external links & track options menu
      await tester.tap(find.byTooltip('Open link & options').first);
      await tester.pumpAndSettle();
      expect(find.text('Open Audio Link'), findsOneWidget);
      expect(find.text('Open Video Link'), findsOneWidget);
      expect(find.text('Copy Track Info'), findsOneWidget);

      // Close menu & switch to Inserts tab
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inserts (1)'));
      await tester.pump();
      expect(find.text('Yuugao'), findsOneWidget);
      expect(find.text('Emi Evans • 3:05'), findsOneWidget);

      // Re-render without insert songs -> Inserts tab disappears
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: MediaThemeSongsCard(
                animeTitle: 'Example',
                openings: const [
                  {'type': 'Opening 1', 'name': 'Op Song', 'artist': 'Artist'},
                ],
                endings: const [],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Inserts (0)'), findsNothing);
      expect(find.text('1 track'), findsOneWidget);
    });
  });

  group('Anime Search Year & Season Filter Tests', () {
    testWidgets('SearchFilterBottomSheet exposes Year & Season for Anime only and applies values', (tester) async {
      SearchFilterData? applied;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: ctx,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => SearchFilterBottomSheet(
                      initialFilter: SearchFilterData(),
                      isAnime: true,
                      onApply: (f) => applied = f,
                    ),
                  );
                },
                child: const Text('Open Filter'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Filter'));
      await tester.pumpAndSettle();

      expect(find.text('Year & Season'), findsOneWidget);
      expect(find.text('Any Year'), findsOneWidget);
      expect(find.text('Winter'), findsOneWidget);
      expect(find.text('Spring'), findsOneWidget);
      expect(find.text('Summer'), findsOneWidget);
      expect(find.text('Fall'), findsOneWidget);

      await tester.tap(find.text('Any Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Spring'));
      await tester.pump();

      // Scroll down to Tags section inside ListView & test inline filter + 3-state cycling
      await tester.drag(find.byType(ListView), const Offset(0, -420));
      await tester.pumpAndSettle();
      expect(find.text('Tags'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Isekai');
      await tester.pumpAndSettle();
      final isekaiChip = find.descendant(
        of: find.byType(Wrap),
        matching: find.text('Isekai'),
      );
      await tester.ensureVisible(isekaiChip);
      await tester.pumpAndSettle();
      await tester.tap(isekaiChip); // Included
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Harem');
      await tester.pumpAndSettle();
      final haremChip = find.descendant(
        of: find.byType(Wrap),
        matching: find.text('Harem'),
      );
      await tester.ensureVisible(haremChip);
      await tester.pumpAndSettle();
      await tester.tap(haremChip); // Included
      await tester.pumpAndSettle();
      await tester.ensureVisible(haremChip);
      await tester.pumpAndSettle();
      await tester.tap(haremChip); // Excluded
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(applied, isNotNull);
      expect(applied!.seasonYear, 2025);
      expect(applied!.season, 'SPRING');
      expect(applied!.includedTags, ['Isekai']);
      expect(applied!.excludedTags, ['Harem']);
      expect(applied!.activeFilterCountFor(isAnime: true), 4);
      expect(applied!.activeFilterCountFor(isAnime: false), 2);

      // Manga filter hides Year & Season controls but retains Tags & NOVEL format
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(),
          home: Scaffold(
            body: SearchFilterBottomSheet(
              initialFilter: SearchFilterData(),
              isAnime: false,
              onApply: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('Year & Season'), findsNothing);
      expect(find.text('Spring'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Tags'),
        120.0,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tags'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('NOVEL'),
        150.0,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('NOVEL'), findsOneWidget);
    });

    test('SearchRepository.searchMedia passes season, seasonYear, tagIn & tagNotIn', () async {
      final spyApi = _SpyApiClient();
      final repo = SearchRepository(spyApi);

      await repo.searchMedia(
        page: 1,
        type: 'ANIME',
        season: 'SPRING',
        seasonYear: 2025,
        tagIn: const ['Isekai', 'Magic'],
        tagNotIn: const ['Harem'],
      );

      expect(spyApi.lastVariables?['type'], 'ANIME');
      expect(spyApi.lastVariables?['season'], 'SPRING');
      expect(spyApi.lastVariables?['seasonYear'], 2025);
      expect(spyApi.lastVariables?['tagIn'], ['Isekai', 'Magic']);
      expect(spyApi.lastVariables?['tagNotIn'], ['Harem']);
    });
  });

  _registerWrappedSoundtrackTests();
  _registerAnimeSongsTests();
}

class _StaticUnauthController extends AuthController {
  _StaticUnauthController(super.repo);

  @override
  Future<void> checkAuth() async {
    state = Unauthenticated();
  }
}

class _StaticGuestController extends AuthController {
  _StaticGuestController(super.repo) {
    state = GuestMode();
  }

  @override
  Future<void> checkAuth() async {
    state = GuestMode();
  }
}

class _FakeNotificationsRepository extends NotificationsRepository {
  bool resetCalled = false;

  _FakeNotificationsRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<int> fetchUnreadCount() async => resetCalled ? 0 : 3;

  @override
  Future<void> resetServerUnreadCount() async {
    resetCalled = true;
  }
}

class _FakeMediaListRepository extends MediaListRepository {
  bool shouldThrowOnSave = false;

  _FakeMediaListRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Reading',
        'status': 'CURRENT',
        'entries': [
          {
            'id': 10,
            'status': 'CURRENT',
            'progress': 5,
            'progressVolumes': 2,
            'score': 0,
            'media': {'id': 200},
          },
        ],
      },
    ];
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
    Map<String, int>? startedAt,
    Map<String, int>? completedAt,
    bool clearStartedAt = false,
    bool clearCompletedAt = false,
  }) async {
    if (shouldThrowOnSave) {
      throw ApiException('Simulated save failure');
    }
    return {
      'id': id,
      'progress': progress,
      'progressVolumes': progressVolumes,
      'status': status,
    };
  }
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async =>
      {};
}

class _FakeRepeatingMediaListRepository extends MediaListRepository {
  String? lastSavedStatus;
  int? lastSavedRepeat;

  _FakeRepeatingMediaListRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Rewatching',
        'status': 'REPEATING',
        'entries': [
          {
            'id': 20,
            'status': 'REPEATING',
            'progress': 11,
            'repeat': 1,
            'media': {'id': 300, 'episodes': 12},
          },
        ],
      },
    ];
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
    Map<String, int>? startedAt,
    Map<String, int>? completedAt,
    bool clearStartedAt = false,
    bool clearCompletedAt = false,
  }) async {
    lastSavedStatus = status;
    lastSavedRepeat = repeat;
    return {
      'id': id,
      'progress': progress,
      'status': status,
      'repeat': repeat,
    };
  }
}

class _FakeShelfAnimeRepository extends MediaListRepository {
  _FakeShelfAnimeRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Watching',
        'status': 'CURRENT',
        'entries': [
          {
            'id': 1,
            'status': 'CURRENT',
            'progress': 5,
            'updatedAt': 100,
            'media': {
              'id': 101,
              'type': 'ANIME',
              'episodes': 12,
              'title': {'romaji': 'Caught Up Airing'},
              'nextAiringEpisode': {'episode': 6},
            },
          },
        ],
      },
      {
        'name': 'Rewatching',
        'status': 'REPEATING',
        'entries': [
          {
            'id': 2,
            'status': 'REPEATING',
            'progress': 4,
            'repeat': 1,
            'updatedAt': 200,
            'media': {
              'id': 102,
              'type': 'ANIME',
              'episodes': 12,
              'title': {'romaji': 'Yuuki Yuuna'},
            },
          },
        ],
      },
    ];
  }
}

class _SpyApiClient extends ApiClient {
  Map<String, dynamic>? lastVariables;

  _SpyApiClient() : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    lastVariables = variables == null ? null : Map<String, dynamic>.from(variables);
    return {};
  }
}

class _FakeAdultAuthRepository extends AuthRepository {
  bool? lastUpdatedAdult;
  String? lastUpdatedTitleLanguage;

  _FakeAdultAuthRepository(ApiClient api, LocalStorageService storage)
      : super(api, SecureStorageService(), storage);

  @override
  Future<bool> updateDisplayAdultContent(bool enabled) async {
    lastUpdatedAdult = enabled;
    return enabled;
  }

  @override
  Future<String> updateTitleLanguage(String language) async {
    lastUpdatedTitleLanguage = language;
    return language;
  }
}

class _MockActivityApiClient extends ApiClient {
  _MockActivityApiClient() : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    return {
      'Page': {
        'pageInfo': {'currentPage': 1, 'hasNextPage': false},
        'activities': [
          {
            'id': 1,
            'media': {'id': 10, 'isAdult': false},
          },
          {
            'id': 2,
            'media': {'id': 11, 'isAdult': true},
          },
        ],
      },
    };
  }
}

class _FakeTransitionMediaListRepository extends MediaListRepository {
  String? lastSavedStatus;
  int? lastSavedRepeat;
  Map<String, int>? lastSavedStartedAt;
  Map<String, int>? lastSavedCompletedAt;

  _FakeTransitionMediaListRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Watching',
        'status': 'CURRENT',
        'entries': [
          {
            'id': 10,
            'status': 'CURRENT',
            'progress': 0,
            'repeat': 0,
            'startedAt': {'year': null, 'month': null, 'day': null},
            'completedAt': {'year': null, 'month': null, 'day': null},
            'media': {'id': 100, 'episodes': 12},
          },
          {
            'id': 11,
            'status': 'CURRENT',
            'progress': 11,
            'repeat': 0,
            'startedAt': {'year': 2026, 'month': 1, 'day': 2},
            'completedAt': {'year': null, 'month': null, 'day': null},
            'media': {'id': 101, 'episodes': 12},
          },
        ],
      },
      {
        'name': 'Rewatching',
        'status': 'REPEATING',
        'entries': [
          {
            'id': 12,
            'status': 'REPEATING',
            'progress': 11,
            'repeat': 1,
            'startedAt': {'year': 2024, 'month': 1, 'day': 10},
            'completedAt': {'year': 2024, 'month': 2, 'day': 15},
            'media': {'id': 102, 'episodes': 12},
          },
        ],
      },
    ];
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
    Map<String, int>? startedAt,
    Map<String, int>? completedAt,
    bool clearStartedAt = false,
    bool clearCompletedAt = false,
  }) async {
    lastSavedStatus = status;
    lastSavedRepeat = repeat;
    lastSavedStartedAt = startedAt;
    lastSavedCompletedAt = completedAt;
    return {
      'id': id,
      'progress': progress,
      'status': status,
      'repeat': repeat,
      'startedAt': startedAt,
      'completedAt': completedAt,
    };
  }
}

class _FakeFriendMediaListRepository extends MediaListRepository {
  _FakeFriendMediaListRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type,
  }) async {
    return [
      {
        'name': 'Watching',
        'status': 'CURRENT',
        'entries': [
          {
            'id': 1,
            'status': 'CURRENT',
            'progress': 3,
            'updatedAt': 500,
            'score': 80,
            'media': {
              'id': 201,
              'type': 'ANIME',
              'episodes': 12,
              'seasonYear': 2014,
              'startDate': {'year': 2014, 'month': 10, 'day': 17},
              'title': {'romaji': 'Older Show'},
            },
          },
          {
            'id': 2,
            'status': 'CURRENT',
            'progress': 1,
            'updatedAt': 400,
            'score': 90,
            'media': {
              'id': 202,
              'type': 'ANIME',
              'episodes': 12,
              'seasonYear': 2025,
              'startDate': {'year': 2025, 'month': 1, 'day': 5},
              'title': {'romaji': 'Newer Show'},
            },
          },
        ],
      },
    ];
  }
}

class _MockRandomSearchApiClient extends ApiClient {
  final List<int> requestedPages = [];
  Map<String, dynamic>? lastVariables;

  _MockRandomSearchApiClient() : super(SecureStorageService());

  @override
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    lastVariables = variables == null ? null : Map<String, dynamic>.from(variables);
    final page = variables?['page'] as int? ?? 1;
    requestedPages.add(page);
    return {
      'Page': {
        'pageInfo': {'currentPage': page, 'hasNextPage': true, 'lastPage': 50},
        'media': [
          {
            'id': 20800,
            'format': 'TV',
            'episodes': 12,
            'title': {'romaji': 'Yuuki Yuuna wa Yuusha de Aru'},
          },
        ],
      },
    };
  }
}

WrappedRawData _buildSampleWrappedRaw() {
  return WrappedRawData(
    userId: 1001,
    userName: 'PdBear',
    scoreFormat: 'POINT_100',
    animeEntries: [
      WrappedMediaEntry(
        mediaId: 20800,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Yuuki Yuuna wa Yuusha de Aru',
        rawScore: 95,
        normalizedScore: 95,
        globalAverageScore: 75,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 1,
        isAdult: false,
        releaseYear: 2014,
        startedAt: DateTime(2026, 2, 1),
        completedAt: DateTime(2026, 2, 1),
        updatedAt: DateTime(2026, 2, 1),
        genres: const ['Drama', 'Mahou Shoujo', 'Fantasy'],
        tags: const ['Magic', 'Female Protagonist'],
        studios: const ['Studio Gokumi'],
      ),
      WrappedMediaEntry(
        mediaId: 20517,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Gochuumon wa Usagi desu ka?',
        rawScore: 90,
        normalizedScore: 90,
        globalAverageScore: 79,
        progress: 12,
        progressVolumes: 0,
        totalEpisodesOrChapters: 12,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: 2014,
        startedAt: DateTime(2026, 7, 10),
        completedAt: DateTime(2026, 8, 12),
        updatedAt: DateTime(2026, 8, 12),
        genres: const ['Comedy', 'Slice of Life'],
        tags: const ['Cute Girls', 'Magic'],
        studios: const ['White Fox'],
      ),
      WrappedMediaEntry(
        mediaId: 1001,
        type: 'ANIME',
        format: 'TV',
        listStatus: 'COMPLETED',
        titleRomaji: 'Older Year Entry',
        rawScore: 80,
        normalizedScore: 80,
        globalAverageScore: 80,
        progress: 24,
        progressVolumes: 0,
        totalEpisodesOrChapters: 24,
        durationMinutes: 24,
        repeat: 0,
        isAdult: false,
        releaseYear: 2023,
        completedAt: DateTime(2025, 3, 6),
        updatedAt: DateTime(2025, 3, 6),
        genres: const ['Action'],
        tags: const ['Action'],
        studios: const ['A-1 Pictures'],
      ),
    ],
    mangaEntries: [
      WrappedMediaEntry(
        mediaId: 86001,
        type: 'MANGA',
        format: 'MANGA',
        listStatus: 'COMPLETED',
        titleRomaji: 'Yagate Kimi ni Naru',
        rawScore: 92,
        normalizedScore: 92,
        globalAverageScore: 85,
        progress: 45,
        progressVolumes: 8,
        totalEpisodesOrChapters: 45,
        durationMinutes: 0,
        repeat: 0,
        isAdult: false,
        releaseYear: 2015,
        completedAt: DateTime(2026, 5, 14),
        updatedAt: DateTime(2026, 5, 14),
        genres: const ['Drama', 'Romance'],
        tags: const ['School Club'],
        studios: const [],
      ),
    ],
    activities: [
      WrappedActivitySample(
        id: 1,
        kind: 'ANIME_LIST',
        createdAt: DateTime(2026, 8, 12, 10),
        replyCount: 1,
        likedByNames: const ['CrossRein', 'PdBear'],
        status: 'watched episode',
        progressText: '1 - 12',
        mediaId: 20517,
        mediaType: 'ANIME',
        mediaDuration: 24,
      ),
      WrappedActivitySample(
        id: 2,
        kind: 'ANIME_LIST',
        createdAt: DateTime(2026, 8, 12, 14),
        replyCount: 0,
        likedByNames: const ['CrossRein'],
        status: 'rewatched episode',
        progressText: '1 - 12',
        mediaId: 20800,
        mediaType: 'ANIME',
        mediaDuration: 24,
      ),
      WrappedActivitySample(
        id: 3,
        kind: 'TEXT',
        createdAt: DateTime(2026, 5, 14, 21),
        replyCount: 2,
        likedByNames: const ['MimoriFan'],
      ),
    ],
  );
}

class _FakeWrappedRepository extends WrappedRepository {
  final WrappedRawData data;
  final bool yearActivitiesLoaded;
  final Completer<WrappedRawData>? yearLoadCompleter;

  _FakeWrappedRepository(
    this.data, {
    this.yearActivitiesLoaded = true,
    this.yearLoadCompleter,
  }) : super(ApiClient(SecureStorageService()));

  @override
  bool hasActivitiesForYear(int userId, int year) => yearActivitiesLoaded;

  @override
  bool hasAllTimeActivitiesLoaded(int userId) => yearActivitiesLoaded;

  @override
  Future<WrappedRawData> ensureAllTimeActivitiesLoaded(
    int userId, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(50, 1);
    if (yearLoadCompleter != null) return yearLoadCompleter!.future;
    return data;
  }

  @override
  Future<WrappedRawData> ensureYearAndPrevLoaded(
    int userId,
    int? year, {
    void Function(int loadedCount, int page)? onProgress,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(50, 1);
    if (yearLoadCompleter != null) return yearLoadCompleter!.future;
    return data;
  }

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

void _registerWrappedSoundtrackTests() {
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
      final fakeRepo = _FakeWrappedRepository(_buildSampleWrappedRaw());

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
              return _StaticGuestController(repo);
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

class _StaticAuthController extends AuthController {
  _StaticAuthController(super.repo) {
    state = Authenticated(const UserModel(id: 123, name: 'Hero'));
  }

  @override
  Future<void> checkAuth() async {
    state = Authenticated(const UserModel(id: 123, name: 'Hero'));
  }
}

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

class _FakeProfileMediaTestRepository extends ProfileRepository {
  _FakeProfileMediaTestRepository() : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchUserProfile({
    int? userId,
    String? userName,
  }) async {
    return {
      'id': userId ?? 123,
      'name': userName ?? 'Hero',
      'about': 'Yuusha-bu',
      'aboutHtml': '<p>Yuusha-bu</p>',
      'isFollowing': false,
      'isFollower': false,
      'avatar': {'large': null, 'medium': null},
      'bannerImage': null,
      'statistics': {
        'anime': {
          'count': 5,
          'meanScore': 80,
          'standardDeviation': 5,
          'minutesWatched': 1200,
          'episodesWatched': 50,
          'statuses': const [],
          'scores': const [],
          'formats': const [],
          'genres': const [],
        },
        'manga': {
          'count': 2,
          'meanScore': 82,
          'chaptersRead': 20,
          'volumesRead': 2,
          'statuses': const [],
          'scores': const [],
          'genres': const [],
        },
      },
      'favourites': {
        'anime': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'manga': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'characters': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'staff': {'pageInfo': {'hasNextPage': false}, 'nodes': const []},
        'studios': {'nodes': const []},
      },
    };
  }

  @override
  Future<Map<String, int>> fetchFollowCounts({required int userId}) async {
    return {'following': 12, 'followers': 34};
  }
}

void _registerAnimeSongsTests() {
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
      final mediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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
      final fakeProfileRepo = _FakeProfileMediaTestRepository();
      final fakeMediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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
              return _StaticAuthController(repo);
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
      final fakeMediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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
      final fakeMediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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

  _registerNotificationSettingsTests();
}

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

void _registerNotificationSettingsTests() {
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
      final fakeMediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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

  group('Mankai Oath (Character Marriage) Tests', () {
    test('CharacterOath computes days, birthday, anniversary, serial, slots & bond', () {
      final oath = CharacterOath(
        characterId: 88842,
        characterName: 'Yuuki Yuuna',
        characterNativeName: '結城友奈',
        primaryMediaTitle: 'Yuuki Yuuna wa Yuusha de Aru',
        birthMonth: 3,
        birthDay: 21,
        ringStyle: OathRingStyle.sakuraBlossom,
        vowMessage: 'You’re likely to succeed if you try!',
        marriedAt: DateTime(2025, 12, 2, 18, 30),
        partnerNickname: 'Tomi',
      );

      expect(oath.certificateNumber, 'MK-2025-88842');
      expect(oath.daysTogether(DateTime(2025, 12, 2, 23, 0)), 1);
      expect(oath.daysTogether(DateTime(2026, 12, 2, 4, 0)), 366);
      expect(oath.isAnniversaryToday(DateTime(2025, 12, 2)), isFalse);
      expect(oath.isAnniversaryToday(DateTime(2026, 12, 2)), isTrue);
      expect(oath.isCharacterBirthdayToday(DateTime(2026, 3, 21)), isTrue);
      expect(oath.isCharacterBirthdayToday(DateTime(2026, 3, 22)), isFalse);
      expect(oath.daysUntilNextAnniversary(DateTime(2026, 12, 1)), 1);

      final roundTrip = CharacterOath.fromJson(oath.toJson());
      expect(roundTrip, equals(oath));

      expect(OathState.unlockedRingSlots(completedCount: 0), 1);
      expect(OathState.unlockedRingSlots(completedCount: 49), 1);
      expect(OathState.unlockedRingSlots(completedCount: 50), 2);
      expect(OathState.unlockedRingSlots(completedCount: 500), 11);
      expect(OathState.unlockedRingSlots(completedCount: 1200), 25);

      final summary = OathState.summarizeAniListCompletions(
        [
          {
            'status': 'COMPLETED',
            'isCustomList': false,
            'entries': [
              {'id': 1, 'status': 'COMPLETED', 'repeat': 2, 'media': {'id': 10}},
              {'id': 2, 'status': 'COMPLETED', 'repeat': 0, 'media': {'id': 11}},
            ],
          },
          {
            'status': 'REPEATING',
            'isCustomList': false,
            'entries': [
              {'id': 3, 'status': 'REPEATING', 'repeat': 1, 'media': {'id': 12}},
            ],
          },
          {
            'status': 'CURRENT',
            'isCustomList': false,
            'entries': [
              {'id': 4, 'status': 'CURRENT', 'repeat': 3, 'media': {'id': 13}},
            ],
          },
          {
            'name': 'Custom Favorites',
            'status': null,
            'isCustomList': true,
            'entries': [
              {'id': 5, 'status': 'COMPLETED', 'repeat': 4, 'media': {'id': 99}},
            ],
          },
        ],
        [
          {
            'status': 'COMPLETED',
            'isCustomList': false,
            'entries': [
              {'id': 6, 'status': 'COMPLETED', 'repeat': 1, 'media': {'id': 20}},
            ],
          },
        ],
      );
      expect(summary.uniqueCompleted, 4);
      expect(summary.totalRepeats, 7);
      expect(summary.effectiveTotal, 11);

      final lv1 = OathState.computeBondLevel(daysTogether: 1, sharedCompletedMedia: 0);
      expect(lv1.level, 1);
      expect(lv1.title, 'First Blossom');
      final high = OathState.computeBondLevel(daysTogether: 300, sharedCompletedMedia: 5);
      expect(high.level, 10);
      expect(high.title, 'Full Bloom Eternal');
      expect(high.progress, 1.0);

      expect(
        CharacterOath.sanitizeVow('Line one\nline   two   ${'a' * 160}'),
        hasLength(CharacterOath.maxVowLength),
      );
      expect(CharacterOath.maxVowLength, 140);
      expect(
        CharacterOath.sanitizeVow('Forever\nin   bloom'),
        'Forever in bloom',
      );

      final femaleStyle = OathCertificateStyle.fromAniListGender('Female');
      expect(femaleStyle, OathCertificateStyle.brideFloral);
      expect(femaleStyle.roleTag, 'BRIDE');
      expect(femaleStyle.defaultRingStyle, OathRingStyle.sakuraBlossom);

      final maleStyle = OathCertificateStyle.fromAniListGender('Male');
      expect(maleStyle, OathCertificateStyle.groomRoyal);
      expect(maleStyle.roleTag, 'GROOM');
      expect(maleStyle.defaultRingStyle, OathRingStyle.shinjuGold);

      final nbStyle = OathCertificateStyle.fromAniListGender('Non-binary');
      expect(nbStyle, OathCertificateStyle.belovedCelestial);
      expect(nbStyle.roleTag, 'BELOVED');
      expect(nbStyle.defaultRingStyle, OathRingStyle.twilightCrystal);

      expect(
        OathCertificateStyle.fromAniListGender(null),
        OathCertificateStyle.belovedCelestial,
      );

      final maleOath = CharacterOath(
        characterId: 1001,
        characterName: 'Gintoki Sakata',
        characterGender: 'Male',
        certificateStyle: OathCertificateStyle.groomRoyal,
        ringStyle: OathRingStyle.shinjuGold,
        vowMessage: 'Always protecting what matters.',
        marriedAt: DateTime(2026, 12, 2),
      );
      final maleRoundTrip = CharacterOath.fromJson(maleOath.toJson())!;
      expect(maleRoundTrip.characterGender, 'Male');
      expect(maleRoundTrip.certificateStyle, OathCertificateStyle.groomRoyal);

      final legacyOath = CharacterOath.fromJson({
        'characterId': 1002,
        'characterName': 'Legacy Char',
        'ringStyle': 'sakura_blossom',
        'vowMessage': 'Legacy vow',
        'marriedAt': DateTime(2026, 12, 2).toIso8601String(),
      })!;
      expect(legacyOath.certificateStyle, OathCertificateStyle.belovedCelestial);
    });

    test('OathController persists marry, update, setPrimary & dissolve', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final controller = OathController(storage);

      expect(controller.state.oaths, isEmpty);
      expect(controller.state.primaryOath, isNull);

      final yuuna = CharacterOath(
        characterId: 88842,
        characterName: 'Yuuki Yuuna',
        ringStyle: OathRingStyle.sakuraBlossom,
        vowMessage: 'Forever Hero Club',
        marriedAt: DateTime(2026, 12, 2),
      );
      final mimori = CharacterOath(
        characterId: 88843,
        characterName: 'Tougou Mimori',
        ringStyle: OathRingStyle.twilightCrystal,
        vowMessage: 'Side by side',
        marriedAt: DateTime(2026, 12, 2),
      );

      await controller.marry(yuuna);
      await controller.marry(mimori);
      await controller.setPrimary(88843);
      final longVow = 'Shinju blessing ${'x' * 160}';
      await controller.updateOath(
        88842,
        certificateStyle: OathCertificateStyle.brideFloral,
        ringStyle: OathRingStyle.shinjuGold,
        vowMessage: longVow,
        partnerNickname: 'Hero',
      );

      final reloaded = OathController(LocalStorageService(prefs));
      expect(reloaded.state.oaths.length, 2);
      expect(reloaded.state.primaryCharacterId, 88843);
      final updatedYuuna = reloaded.state.oathFor(88842)!;
      expect(updatedYuuna.certificateStyle, OathCertificateStyle.brideFloral);
      expect(updatedYuuna.ringStyle, OathRingStyle.shinjuGold);
      expect(updatedYuuna.vowMessage.length, CharacterOath.maxVowLength);
      expect(updatedYuuna.partnerNickname, 'Hero');

      await reloaded.dissolveOath(88843);
      expect(reloaded.state.oaths.length, 1);
      expect(reloaded.state.primaryCharacterId, 88842);
    });

    testWidgets('CharacterDetailScreen seals an Oath and opens Sacred Certificate on 360dp',
        (tester) async {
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
            characterStaffRepositoryProvider.overrideWithValue(_FakeOathCharacterRepo()),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const CharacterDetailScreen(characterId: 88842),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Yuuki Yuuna'), findsWidgets);
      expect(find.text('Mankai Oath'), findsOneWidget);

      await tester.tap(find.text('Mankai Oath'));
      await tester.pumpAndSettle();

      expect(find.text('MANKAI PROMISE CEREMONY'), findsOneWidget);
      expect(find.byType(OathCeremonySheet), findsOneWidget);

      await tester.tap(find.text('Shinju Gold'));
      await tester.pump();

      await tester.ensureVisible(find.text('Seal Oath'));
      await tester.tap(find.text('Seal Oath'));
      await tester.pumpAndSettle();

      // Automatically navigates to Sacred Certificate Screen
      expect(find.byType(OathCertificateScreen), findsOneWidget);
      expect(find.text('Certificate of Marriage'), findsOneWidget);
      expect(find.text('PARTNER'), findsOneWidget);
      expect(find.text('BRIDE'), findsOneWidget);
      expect(find.text('Save PNG'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);

      // Navigate back and verify CharacterDetailScreen reflects Married state
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Married • Day 1'), findsOneWidget);
    });

    testWidgets('OathCertificateScreen renders certificate and handles Dissolve on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = OathController(LocalStorageService(prefs));
      await controller.marry(
        CharacterOath(
          characterId: 88842,
          characterName: 'Yuuki Yuuna',
          characterNativeName: '結城友奈',
          primaryMediaTitle: 'Yuuki Yuuna wa Yuusha de Aru',
          ringStyle: OathRingStyle.sakuraBlossom,
          vowMessage: 'You’re likely to succeed if you try!',
          marriedAt: DateTime.now(),
          partnerNickname: 'Tomi',
        ),
      );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticAuthController(repo);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const OathCertificateScreen(initialCharacterId: 88842),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(RepaintBoundary), findsWidgets);
      expect(find.text('Certificate of Marriage'), findsOneWidget);
      expect(find.text('PARTNER'), findsOneWidget);
      expect(find.text('BELOVED'), findsOneWidget);
      expect(find.text('Tomi'), findsOneWidget);
      expect(find.text('Yuuki Yuuna'), findsOneWidget);
      expect(find.text('“You’re likely to succeed if you try!”'), findsOneWidget);
      expect(find.text('Save PNG'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);

      await tester.tap(find.text('End Oath'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'End Oath'));
      await tester.pumpAndSettle();

      expect(find.text('No Mankai Oath Sealed Yet'), findsOneWidget);
    });

    testWidgets('ProfileScreen displays Mankai Oath card on own profile and hides on foreign profile',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = OathController(LocalStorageService(prefs));
      await controller.marry(
        CharacterOath(
          characterId: 88842,
          characterName: 'Yuuki Yuuna',
          ringStyle: OathRingStyle.sakuraBlossom,
          vowMessage: 'Forever Hero Club',
          marriedAt: DateTime.now(),
        ),
      );

      final fakeProfileRepo = _FakeProfileMediaTestRepository();
      final fakeMediaRepo = _FakeShelfAnimeRepository();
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
              return _StaticAuthController(repo);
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
      expect(find.text('Married to Yuuki Yuuna'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            animeListControllerProvider.overrideWith((ref) => animeController),
            mangaListControllerProvider.overrideWith((ref) => mangaController),
            authControllerProvider.overrideWith((ref) {
              final repo = ref.watch(authRepositoryProvider);
              return _StaticAuthController(repo);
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
      expect(find.text('Married to Yuuki Yuuna'), findsNothing);
      expect(find.text('Mankai Oath'), findsNothing);
    });

    testWidgets('MankaiOathCertificateCard renders all 3 styles cleanly with 140-char vow',
        (tester) async {
      const fullVow =
          'No matter how many seasons turn or storms gather above the Shinju trees, my promise to walk beside you in full bloom will shine forevermore.';
      expect(fullVow.length, CharacterOath.maxVowLength);

      for (final style in OathCertificateStyle.values) {
        final oath = CharacterOath(
          characterId: 88636,
          characterName: 'Sample Character',
          characterNativeName: 'テスト',
          primaryMediaTitle: 'Mankai Series',
          certificateStyle: style,
          ringStyle: style.defaultRingStyle,
          vowMessage: fullVow,
          marriedAt: DateTime(2026, 12, 2),
          partnerNickname: 'PdBear',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Scaffold(
              body: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: MankaiOathCertificateCard(
                    oath: oath,
                    userAvatarUrl: null,
                    fallbackUserName: 'PdBear',
                    completedMediaEstimate: 3,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text(style.roleTag), findsOneWidget);
        expect(find.text('“$fullVow”'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('Anime Release Countdown (Paket Lengkap) Tests', () {
    test('DateUtil compact, detailed, resolve & local datetime helpers', () {
      expect(DateUtil.formatCompactCountdown(null), 'Aired');
      expect(DateUtil.formatCompactCountdown(0), 'Aired');
      expect(DateUtil.formatCompactCountdown(-5), 'Aired');
      expect(DateUtil.formatCompactCountdown(42), '42s');
      expect(DateUtil.formatCompactCountdown(900), '15m');
      expect(DateUtil.formatCompactCountdown(5 * 3600 + 18 * 60), '5h 18m');
      expect(DateUtil.formatCompactCountdown(3 * 86400 + 4 * 3600), '3d 4h');
      expect(DateUtil.formatCompactCountdown(7 * 86400 + 2 * 3600), '7d 2h');
      expect(DateUtil.formatCompactCountdown(10 * 86400 + 2 * 3600), '10d');

      expect(DateUtil.formatDetailedCountdown(0), 'Aired');
      expect(DateUtil.formatDetailedCountdown(45), '45s');
      expect(DateUtil.formatDetailedCountdown(5 * 60 + 9), '5m 09s');
      expect(DateUtil.formatDetailedCountdown(2 * 3600 + 4 * 60 + 5), '2h 04m 05s');
      expect(DateUtil.formatDetailedCountdown(2 * 86400 + 3 * 3600 + 7 * 60 + 8), '2d 3h 7m 08s');
      expect(
        DateUtil.formatDetailedCountdown(2 * 3600 + 4 * 60 + 5, includeSeconds: false),
        '2h 4m',
      );

      final refNow = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);
      expect(
        DateUtil.resolveAiringAtEpochSec(airingAt: 1700005000, timeUntilAiring: 99, referenceNow: refNow),
        1700005000,
      );
      expect(
        DateUtil.resolveAiringAtEpochSec(airingAt: null, timeUntilAiring: 120, referenceNow: refNow),
        1700000120,
      );
      expect(
        DateUtil.secondsUntilAiring(airingAt: 1700001200, timeUntilAiring: 50, now: refNow),
        1200,
      );
      expect(
        DateUtil.secondsUntilAiring(airingAt: null, timeUntilAiring: 50, now: refNow),
        50,
      );
      expect(DateUtil.formatAiringLocalDateTime(null), '');
      expect(DateUtil.formatAiringLocalDateTime(1700000000), isNotEmpty);
    });

    test('MediaListScreen.nextAiringSortKey orders soonest episodes first', () {
      const now = 1700000000;
      expect(MediaListScreen.nextAiringSortKey(null, nowEpochSec: now), 0);
      expect(
        MediaListScreen.nextAiringSortKey({
          'nextAiringEpisode': {'airingAt': now - 10, 'timeUntilAiring': -10},
        }, nowEpochSec: now),
        0,
      );
      expect(
        MediaListScreen.nextAiringSortKey({
          'nextAiringEpisode': {'airingAt': now + 3600, 'episode': 4},
        }, nowEpochSec: now),
        now + 3600,
      );
      expect(
        MediaListScreen.nextAiringSortKey({
          'nextAiringEpisode': {'timeUntilAiring': 7200, 'episode': 5},
        }, nowEpochSec: now),
        now + 7200,
      );
    });

    test('GraphQL queries select nextAiringEpisode with airingAt', () {
      expect(MediaDetailRepository.mediaQuery, contains('nextAiringEpisode'));
      expect(MediaDetailRepository.mediaQuery, contains('airingAt'));
      expect(SeasonalRepository.seasonalMediaQuery, contains('nextAiringEpisode'));
      expect(SeasonalRepository.seasonalMediaQuery, contains('airingAt'));
      expect(SearchRepository.searchMediaQuery, contains('nextAiringEpisode'));
      expect(SearchRepository.searchMediaQuery, contains('airingAt'));
    });

    testWidgets('AiringCountdownBanner renders live countdown, schedule & triggers callback', (tester) async {
      bool tapped = false;
      final futureEpoch = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3665;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: AiringCountdownBanner(
              episode: 7,
              airingAt: futureEpoch,
              timeUntilAiring: 3665,
              onOpenSchedule: () => tapped = true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Episode 7 airing in'), findsOneWidget);
      expect(find.textContaining('1h 01m'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);

      await tester.tap(find.text('Schedule'));
      await tester.pump();
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AiringCountdownPill hides for manga and renders for airing anime', (tester) async {
      final futureEpoch = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 2 * 86400 + 3 * 3600;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                AiringCountdownPill.fromMedia({
                  'type': 'ANIME',
                  'nextAiringEpisode': {
                    'episode': 8,
                    'airingAt': futureEpoch,
                    'timeUntilAiring': 2 * 86400 + 3 * 3600,
                  },
                }),
                AiringCountdownPill.fromMedia({
                  'type': 'MANGA',
                  'chapters': 42,
                  'nextAiringEpisode': {
                    'episode': 8,
                    'airingAt': futureEpoch,
                    'timeUntilAiring': 3600,
                  },
                }),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Ep 8 • 2d'), findsOneWidget);
      expect(find.byType(AiringCountdownPill), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaCard renders airing pill across list, compact, and grid modes at 360px width without overflow', (tester) async {
      final futureEpoch = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 5 * 3600 + 20 * 60;
      final animeMedia = {
        'id': 20800,
        'type': 'ANIME',
        'format': 'TV',
        'status': 'RELEASING',
        'episodes': 12,
        'averageScore': 84,
        'seasonYear': 2026,
        'genres': ['Action', 'Drama'],
        'title': {'userPreferred': 'Yuuki Yuuna wa Yuusha de Aru'},
        'coverImage': {'large': null},
        'nextAiringEpisode': {
          'episode': 6,
          'airingAt': futureEpoch,
          'timeUntilAiring': 5 * 3600 + 20 * 60,
        },
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    MediaCard(media: animeMedia, mode: MediaCardMode.list),
                    const SizedBox(height: 8),
                    MediaCard(
                      media: animeMedia,
                      mode: MediaCardMode.list,
                      userProgress: 5,
                      userScore: 90,
                      listStatus: 'CURRENT',
                    ),
                    const SizedBox(height: 8),
                    MediaCard(
                      media: animeMedia,
                      mode: MediaCardMode.compact,
                      userProgress: 5,
                      userScore: 90,
                      listStatus: 'CURRENT',
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 170,
                      height: 250,
                      child: MediaCard(
                        media: animeMedia,
                        mode: MediaCardMode.grid,
                        inListBadge: 'CURRENT',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Ep 6 • 5h'), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProgressShelfCard renders trailingBadge countdown cleanly alongside Watching badge', (tester) async {
      final futureEpoch = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3 * 3600 + 15 * 60;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SizedBox(
              height: 136,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ProgressShelfCard(
                    mediaId: 20800,
                    title: 'Yuuki Yuuna wa Yuusha de Aru',
                    coverUrl: null,
                    badgeText: 'Watching',
                    badgeColor: AppColors.statusWatching,
                    trailingBadge: AiringCountdownPill(
                      episode: 5,
                      airingAt: futureEpoch,
                      timeUntilAiring: 3 * 3600 + 15 * 60,
                      compact: true,
                    ),
                    subtitleText: 'Episode 4 of 12',
                    progress: 4,
                    total: 12,
                    accentColor: AppColors.brandBlue,
                    heroScope: 'test',
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Watching'), findsOneWidget);
      expect(find.textContaining('Ep 5 • 3h'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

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
              return _StaticAuthController(ref.watch(authRepositoryProvider));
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
              return _StaticAuthController(ref.watch(authRepositoryProvider));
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
              return _StaticAuthController(ref.watch(authRepositoryProvider));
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
              return _StaticAuthController(ref.watch(authRepositoryProvider));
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

class _FakeOathCharacterRepo extends CharacterStaffRepository {
  _FakeOathCharacterRepo() : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchCharacter(int id) async {
    return {
      'id': id,
      'siteUrl': 'https://anilist.co/character/$id',
      'name': {
        'userPreferred': 'Yuuki Yuuna',
        'full': 'Yuuki Yuuna',
        'native': '結城友奈',
      },
      'image': {'large': null, 'medium': null},
      'dateOfBirth': {'year': null, 'month': 3, 'day': 21},
      'gender': 'Female',
      'description': 'A bright Hero Club member.',
      'isFavourite': false,
      'media': {
        'edges': [
          {
            'characterRole': 'MAIN',
            'voiceActors': const [],
            'node': {
              'id': 20800,
              'title': {'userPreferred': 'Yuuki Yuuna wa Yuusha de Aru'},
              'format': 'TV',
              'coverImage': {'medium': null},
            },
          },
        ],
      },
    };
  }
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
