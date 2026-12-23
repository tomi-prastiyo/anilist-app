import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/utils/date_util.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/character_staff/data/character_staff_repository.dart';
import 'package:anilist_app/features/character_staff/presentation/character_detail_screen.dart';
import 'package:anilist_app/features/media_detail/data/media_detail_repository.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_controller.dart';
import 'package:anilist_app/features/media_list/presentation/media_list_screen.dart';
import 'package:anilist_app/features/oath/domain/oath_model.dart';
import 'package:anilist_app/features/oath/presentation/oath_certificate_screen.dart';
import 'package:anilist_app/features/oath/presentation/oath_provider.dart';
import 'package:anilist_app/features/oath/presentation/widgets/mankai_oath_certificate_card.dart';
import 'package:anilist_app/features/oath/presentation/widgets/oath_ceremony_sheet.dart';
import 'package:anilist_app/features/profile/data/profile_repository.dart';
import 'package:anilist_app/features/profile/presentation/profile_screen.dart';
import 'package:anilist_app/features/search/data/search_repository.dart';
import 'package:anilist_app/features/seasonal/data/seasonal_repository.dart';
import 'package:anilist_app/shared/cards/media_card.dart';
import 'package:anilist_app/shared/widgets/airing_countdown.dart';
import 'package:anilist_app/shared/widgets/progress_shelf_card.dart';

import 'helpers/fake_repositories.dart';
void main() {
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
              return StaticAuthController(repo);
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
              return StaticAuthController(repo);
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

      final fakeProfileRepo = FakeProfileMediaTestRepository();
      final fakeMediaRepo = FakeShelfAnimeRepository();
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
              return StaticAuthController(repo);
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
              return StaticAuthController(repo);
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
