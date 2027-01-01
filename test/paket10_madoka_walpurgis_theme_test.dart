import 'dart:io';

import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/constants/madoka_assets.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/theme/theme_provider.dart';
import 'package:anilist_app/features/home/presentation/widgets/madoka_stage_banner.dart';
import 'package:anilist_app/features/settings/data/local_backup_service.dart';
import 'package:anilist_app/features/settings/presentation/widgets/theme_selector_cards.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_anilist_markdown.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_models.dart';
import 'package:anilist_app/features/wrapped/data/wrapped_theme_profile.dart';
import 'package:anilist_app/features/wrapped/presentation/widgets/wrapped_bento_poster.dart';
import 'package:anilist_app/shared/widgets/mankai_motifs.dart';
import 'package:anilist_app/shared/widgets/sakura_petals_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _makePrefs([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

WrappedSummary _sampleSummary({
  String matchedHeroId = 'sonoko',
  String personaTitle = 'Mankai Loyalty Keeper',
  String personaQuote =
      'Always loyal to rewatching favorite titles until every scene is memorized!',
  String sociabilityLabel = 'Hero Club Idol',
  String purificationLabel = 'Pure Blossom 🌸',
}) {
  return WrappedSummary(
    year: 2026,
    availableYears: const [2026, 2025],
    userName: 'PdBear',
    avatarUrl: null,
    bannerUrl: null,
    scoreFormat: 'POINT_100',
    animeCompleted: 12,
    animeCompletedDelta: 2,
    episodesWatched: 142,
    episodesDelta: 12,
    animeDropped: 1,
    animePaused: 2,
    animeMeanScore: 84.5,
    hoursWatched: 56.8,
    daysWatched: 2.4,
    animeRewatches: 2,
    mangaCompleted: 4,
    mangaCompletedDelta: 1,
    chaptersRead: 88,
    chaptersDelta: 14,
    volumesRead: 9,
    mangaDropped: 0,
    mangaPaused: 1,
    mangaMeanScore: 82.0,
    mangaRereads: 1,
    udonBowlsEquivalent: 113,
    udonFlightsEquivalent: 4,
    fastestBingeLabel: 'Madoka Magica (1d)',
    backlogSurvivorLabel: 'Rebellion (30d)',
    oldestTitleLabel: '2011',
    newestTitleLabel: '2026',
    daysActive: 48,
    totalDaysInPeriod: 365,
    mostActiveDayLabel: 'May 14',
    statusPostsCount: 6,
    messagesReceivedCount: 4,
    listActivityCount: 52,
    biggestFanName: 'Homura',
    biggestFanLikes: 7,
    sociabilityLabel: sociabilityLabel,
    purificationLabel: purificationLabel,
    topAnime: const [],
    topManga: const [],
    monthlyActivityCurrent: List<int>.filled(12, 5),
    monthlyActivityPrev: List<int>.filled(12, 3),
    peakMonthLabel: 'May',
    peakMonthCount: 34,
    quietMonthLabel: 'Feb',
    quietMonthCount: 4,
    radarAxes: const [
      'Psychological',
      'Mahou Shoujo',
      'Drama',
      'Comedy',
      'Fantasy',
      'Sci-Fi',
      'Romance',
      'Slice of Life',
      'Thriller',
      'Adventure',
      'Music',
      'Sports',
    ],
    genreRadarCurrent: const [90, 75, 60, 45, 30, 50, 20, 15, 65, 40, 10, 5],
    genreRadarPrev: const [50, 50, 40, 30, 20, 20, 15, 10, 30, 20, 5, 0],
    formatBreakdown: const [
      WrappedFormatSlice(label: 'TV', count: 10, percent: 83.3),
      WrappedFormatSlice(label: 'MOVIE', count: 2, percent: 16.7),
    ],
    topTags: const [],
    topStudios: const ['Shaft', 'Aniplex'],
    scoreHistogram: const [0, 0, 0, 0, 0, 1, 2, 4, 3, 2],
    releaseDecades: const {'2010s': 5, '2020s': 7},
    heroRank: 'S',
    personaTitle: personaTitle,
    personaQuote: personaQuote,
    matchedHeroId: matchedHeroId,
    rpgStats: const [
      WrappedRpgStat(label: 'Binge Power', value: 82),
      WrappedRpgStat(label: 'Udon Stamina', value: 78),
    ],
  );
}

void main() {
  group('MadokaAssets integrity', () {
    test('has exact 27 clean V3 assets (9 hero + 9 avatars + 9 portrait ambient), includes Wasu, zero orphans',
        () {
      expect(MadokaAssets.franchiseMediaId, 133007);
      expect(MadokaAssets.characters.length, 9);
      expect(MadokaAssets.characters.first.id, 'homura');
      expect(MadokaAssets.characters.map((c) => c.id).toSet().length, 9);
      expect(MadokaAssets.characters.map((c) => c.characterId).toSet().length, 9);
      expect(
        MadokaAssets.characters.map((c) => c.heroBackdropAsset).toSet().length,
        9,
      );
      expect(
        MadokaAssets.characters.map((c) => c.avatarAsset).toSet().length,
        9,
      );
      expect(
        MadokaAssets.characters.map((c) => c.ambientWallpaperAsset).toSet().length,
        9,
      );
      expect(MadokaAssets.characters.any((c) => c.id == 'wasu'), isTrue);

      final expectedFiles = <String>{
        for (final character in MadokaAssets.characters) ...[
          character.heroBackdropAsset,
          character.avatarAsset,
          character.ambientWallpaperAsset,
        ],
      };
      for (final path in expectedFiles) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing asset: $path');
        expect(
          file.lengthSync(),
          greaterThan(5000),
          reason: 'Asset too small: $path',
        );
      }

      final diskFiles = Directory('assets/images/madoka')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.replaceAll('\\', '/'))
          .toSet();
      expect(diskFiles, equals(expectedFiles));
    });

    test('byId falls back to Homura, handles aliases, and matchWrappedCharacter maps deterministically',
        () {
      expect(MadokaAssets.byId(null).id, 'homura');
      expect(MadokaAssets.byId('').id, 'homura');
      expect(MadokaAssets.byId('unknown_char').id, 'homura');
      expect(MadokaAssets.byId('kyouko').id, 'kyoko');
      expect(MadokaAssets.byId('choka').id, 'chouka');
      expect(MadokaAssets.byId('seluma').id, 'selema');
      expect(MadokaAssets.byId('wazu').id, 'wasu');
      expect(MadokaAssets.byId('walpurgis').id, 'wasu');
      expect(MadokaAssets.byId('MADOKA').characterId, 37832);
      expect(MadokaAssets.byId('selema').characterId, 402765);
      expect(MadokaAssets.byId('wasu').characterId, 42361);

      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Psychological']).id,
        'homura',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Horror']).id,
        'wasu',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Thriller']).id,
        'wasu',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Mahou Shoujo']).id,
        'madoka',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Music']).id,
        'sayaka',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Action']).id,
        'kyoko',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Slice of Life']).id,
        'mami',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Comedy']).id,
        'nagisa',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Mystery']).id,
        'chouka',
      );
      expect(
        MadokaAssets.matchWrappedCharacter(topGenres: ['Romance']).id,
        'selema',
      );
    });
  });

  group('Theme state, palette tokens, contrast & backup', () {
    test('madokaTheme exposes Kaiten Eclipse Noir tokens & safe onPrimary contrast',
        () {
      final homura = MadokaAssets.byId('homura');
      final mami = MadokaAssets.byId('mami');
      final chouka = MadokaAssets.byId('chouka');

      final homuraTheme = AppTheme.madokaTheme(homura);
      final palette = homuraTheme.extension<AppThemePalette>()!;
      expect(palette.isMadoka, isTrue);
      expect(palette.isYuYuYu, isFalse);
      expect(palette.isPrincessPrincipal, isFalse);
      expect(palette.isAnimeTheme, isTrue);
      expect(palette.secondaryAccent, MadokaAssets.baroqueGold);
      expect(palette.background, MadokaAssets.kaitenBg);
      expect(palette.card, MadokaAssets.kaitenCard);
      expect(
        homuraTheme.colorScheme.onPrimary,
        AppColors.foregroundOn(homura.accentColor),
      );

      final mamiTheme = AppTheme.madokaTheme(mami);
      expect(mamiTheme.colorScheme.onPrimary, Colors.black);
      expect(
        AppTheme.madokaTheme(chouka).colorScheme.onPrimary,
        Colors.black,
      );
      final wasu = MadokaAssets.byId('wasu');
      final wasuTheme = AppTheme.madokaTheme(wasu);
      expect(
        wasuTheme.colorScheme.onPrimary,
        AppColors.foregroundOn(wasu.accentColor),
      );
      final wasuProfile = WrappedThemeProfile.fromMadoka(wasu);
      expect(wasuProfile.switcherSheetTitle, '9 Walpurgis Cast Themes');
      expect(
        wasuProfile.personaButtonLabel,
        'Switch Theme (9 Walpurgis Characters)',
      );
      expect(
        AppTheme.getTheme(AppThemeMode.madoka, null, null, mami),
        same(mamiTheme),
      );
    });

    test('ThemeModeNotifier and MadokaCharacterNotifier persist selections',
        () async {
      final prefs = await _makePrefs();
      final storage = LocalStorageService(prefs);

      final modeNotifier = ThemeModeNotifier(storage);
      modeNotifier.setThemeMode(AppThemeMode.madoka);
      expect(modeNotifier.state, AppThemeMode.madoka);
      expect(ThemeModeNotifier(storage).state, AppThemeMode.madoka);

      final charNotifier = MadokaCharacterNotifier(storage);
      expect(charNotifier.state.id, 'homura');
      charNotifier.setCharacter(MadokaAssets.byId('madoka'));
      expect(MadokaCharacterNotifier(storage).state.id, 'madoka');
    });

    test('MankaiBackupPreferences preserves madoka & handles legacy backups',
        () {
      const original = MankaiBackupPreferences(
        themeMode: 'madoka',
        madokaCharacterId: 'sayaka',
        yuyuyuAmbientWallpaper: true,
        yuyuyuSubtlePetals: false,
      );
      final restored = MankaiBackupPreferences.fromJson(original.toJson());
      expect(restored.themeMode, 'madoka');
      expect(restored.madokaCharacterId, 'sayaka');
      expect(restored.yuyuyuAmbientWallpaper, isTrue);
      expect(restored.yuyuyuSubtlePetals, isFalse);

      final legacy = MankaiBackupPreferences.fromJson({
        'themeMode': 'dark',
        'yuyuyuHeroineId': 'fuu',
      });
      expect(legacy.themeMode, 'dark');
      expect(legacy.madokaCharacterId, 'homura');
    });

    test('WrappedThemeProfile.fromMadoka and Markdown emit Walpurgis Wrapped without cross-theme leaks',
        () {
      final homura = MadokaAssets.byId('homura');
      final profile = WrappedThemeProfile.fromMadoka(homura);
      expect(profile.isMadoka, isTrue);
      expect(profile.isPriPri, isFalse);
      expect(profile.usesCircularAvatar, isTrue);
      expect(profile.titlePrefix, 'Walpurgis Wrapped');
      expect(profile.secondaryAccent, MadokaAssets.baroqueGold);

      final compactMd = WrappedAniListMarkdownBuilder.build(
        summary: _sampleSummary(),
        hero: YuYuYuAssets.heroines.first,
        themeProfile: profile,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.compact,
      );
      expect(compactMd, contains('WALPURGIS WRAPPED 2026'));
      expect(compactMd, contains('Homura Akemi'));
      expect(compactMd, contains('💎'));
      expect(compactMd, contains('Tea & Cake'));
      expect(compactMd, contains('Walpurgis Loyalty Keeper'));
      expect(compactMd, isNot(contains('Mankai Loyalty Keeper')));
      expect(compactMd, isNot(contains('Albion')));
      expect(compactMd, isNot(contains('Udon')));

      final bentoMd = WrappedAniListMarkdownBuilder.build(
        summary: _sampleSummary(),
        hero: YuYuYuAssets.heroines.first,
        themeProfile: profile,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );
      expect(bentoMd, contains(profile.greeting));
      expect(bentoMd, contains('Mitakihara Star'));
      expect(bentoMd, contains('Clear Soul Gem 💎'));
      expect(bentoMd, contains('Walpurgis × AniList Wrapped'));
      expect(bentoMd, isNot(contains('Pure Blossom')));
      expect(bentoMd, isNot(contains('Hero Club Idol')));
      expect(bentoMd, isNot(contains('White Pigeon')));
    });

    test('WrappedThemeProfile adapts all 22 persona archetypes, sociability, Soul Clarity & RPG stats with zero leaks',
        () {
      final madoka = WrappedThemeProfile.fromMadoka(MadokaAssets.byId('madoka'));
      const forbidden = [
        'mankai',
        'shinju',
        'sakura',
        'hero club',
        'shrine',
        'bofuu',
        'jukai',
        'udon',
        'albion',
        'white pigeon',
        'gaslamp',
        'tea-room',
        'black lizard',
      ];

      for (final heroine in YuYuYuAssets.heroines) {
        final s = _sampleSummary(matchedHeroId: heroine.id);
        final title = madoka.resolvePersonaTitle(s);
        final quote = madoka.resolvePersonaQuote(s);
        expect(title, isNotEmpty, reason: 'Empty title for ${heroine.id}');
        expect(quote, isNotEmpty, reason: 'Empty quote for ${heroine.id}');
        final combined = '$title $quote'.toLowerCase();
        for (final term in forbidden) {
          expect(
            combined.contains(term),
            isFalse,
            reason: 'Leaked "$term" in ${heroine.id}: $combined',
          );
        }
      }

      expect(
        madoka.resolveSociabilityLabel(
          _sampleSummary(sociabilityLabel: 'Hero Club Idol'),
        ),
        'Mitakihara Star',
      );
      expect(
        madoka.resolvePurificationLabel(
          _sampleSummary(purificationLabel: 'Wild Jukai 🔥'),
        ),
        'Labyrinth Witch 🔥',
      );
      expect(madoka.resolveRpgStatLabel('Udon Stamina'), 'Soul Stamina');
      expect(madoka.resolveRpgStatLabel('Binge Power'), 'Binge Power');
    });
  });

  group('Madoka Walpurgis widgets (360x800)', () {
    testWidgets('MadokaStageBanner renders Homura default, toggles note, switches to Madoka, and shows inline status',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final prefs = await _makePrefs({
        LocalStorageService.keyAppTheme: AppThemeMode.madoka.name,
      });
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final character = ref.watch(madokaCharacterProvider);
              return MaterialApp(
                theme: AppTheme.madokaTheme(character),
                home: const Scaffold(
                  body: SingleChildScrollView(child: MadokaStageBanner()),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Homura Akemi'), findsOneWidget);
      expect(find.text('ACT I • WALPURGIS'), findsOneWidget);
      expect(find.byKey(const ValueKey('madoka_inline_note')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('madoka_character_art_tap')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('madoka_inline_note')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('madoka_switch_madoka')));
      await tester.pumpAndSettle();
      expect(container.read(madokaCharacterProvider).id, 'madoka');
      expect(find.text('ACT II • PROMISE'), findsOneWidget);
      expect(find.byKey(const ValueKey('madoka_inline_note')), findsNothing);

      container
          .read(yuyuyuInlineStatusProvider.notifier)
          .showProgressSaved(isManga: false, newProgress: 7);
      await tester.pump();
      expect(find.text('✓ Ep 7 saved inline'), findsOneWidget);
      container.read(yuyuyuInlineStatusProvider.notifier).clear();
    });

    testWidgets('MadokaThemeCard activates Madoka mode on tap', (tester) async {
      final prefs = await _makePrefs({
        LocalStorageService.keyAppTheme: AppThemeMode.dark.name,
      });
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 328,
                  child: MadokaThemeCard(
                    selected: false,
                    character: MadokaAssets.byId('sayaka'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Madoka☆Magica'), findsOneWidget);
      expect(find.text('Sayaka • Blade of Justice'), findsOneWidget);
      expect(find.text('Apply'), findsOneWidget);
      await tester.tap(find.text('Madoka☆Magica'));
      await tester.pumpAndSettle();
      expect(container.read(themeModeProvider), AppThemeMode.madoka);
    });

    testWidgets('MankaiAmbientScaffoldBody renders MadokaAmbientWallpaper via shared AnimeHeroBackdropWallpaper at 0.20 opacity',
        (tester) async {
      final prefs = await _makePrefs({
        LocalStorageService.keyAppTheme: AppThemeMode.madoka.name,
        LocalStorageService.keyMadokaCharacter: 'kyoko',
        LocalStorageService.keyYuyuyuAmbientWallpaper: false,
      });
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.madokaTheme(MadokaAssets.byId('kyoko')),
            home: const Scaffold(
              body: MankaiAmbientScaffoldBody(child: Text('Body')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MadokaAmbientWallpaper), findsNothing);

      container
          .read(yuyuyuVisualSettingsProvider.notifier)
          .setAmbientWallpaper(true);
      await tester.pumpAndSettle();
      expect(find.byType(MadokaAmbientWallpaper), findsOneWidget);
      expect(find.byType(AnimeHeroBackdropWallpaper), findsOneWidget);

      for (final character in MadokaAssets.characters) {
        container
            .read(madokaCharacterProvider.notifier)
            .setCharacter(character);
        await tester.pumpAndSettle();
        final soloBackdrop = tester.widget<MankaiBackdropImage>(
          find.descendant(
            of: find.byType(MadokaAmbientWallpaper),
            matching: find.byType(MankaiBackdropImage),
          ),
        );
        expect(soloBackdrop.assetPath, character.ambientWallpaperAsset);
        expect(soloBackdrop.opacity, 0.20);
        expect(soloBackdrop.cacheWidth, 1080);
      }
    });

    testWidgets('WrappedBentoPoster renders Walpurgis Wrapped Portrait & Widescreen cleanly',
        (tester) async {
      final profile = WrappedThemeProfile.fromMadoka(MadokaAssets.byId('homura'));
      final summary = _sampleSummary();

      for (final wide in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.madokaTheme(MadokaAssets.byId('homura')),
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: WrappedBentoPoster(
                    summary: summary,
                    hero: YuYuYuAssets.heroines.first,
                    themeProfile: profile,
                    isWidescreen: wide,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'wide=$wide');
        expect(find.textContaining('Walpurgis Wrapped 2026'), findsOneWidget);
        expect(find.text('Walpurgis Loyalty Keeper'), findsOneWidget);
        expect(find.text('Clear Soul Gem 💎'), findsOneWidget);
        expect(find.text('Stage Rank'), findsOneWidget);
        expect(find.text('Tea & Cake'), findsOneWidget);
        expect(find.textContaining('Walpurgis × AniList Wrapped'), findsOneWidget);
        expect(find.textContaining('Homura Akemi'), findsOneWidget);
        expect(find.text('Mankai Loyalty Keeper'), findsNothing);
        expect(find.textContaining('Albion'), findsNothing);
      }
    });

    testWidgets('MankaiSectionHeader shows MadokaSoulGemGlyph in Madoka mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.madokaTheme(MadokaAssets.byId('nagisa')),
          home: const Scaffold(
            body: MankaiSectionHeader(
              title: 'Anime In Progress',
              dotColor: Colors.purple,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MadokaSoulGemGlyph), findsOneWidget);
      expect(find.byType(MankaiBlossomGlyph), findsNothing);
      expect(find.byType(PriPriGearCrestGlyph), findsNothing);
    });

    testWidgets('SakuraPetalsOverlay supports all 4 MadokaParticleStyle shapes cleanly',
        (tester) async {
      for (final style in MadokaParticleStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SakuraPetalsOverlay(
                petalColor: MadokaAssets.baroqueGold,
                madokaParticleStyle: style,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull, reason: 'Failed for $style');
      }
    });
  });
}
