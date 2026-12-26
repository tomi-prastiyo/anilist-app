import 'dart:io';

import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/constants/pripri_assets.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/theme/theme_provider.dart';
import 'package:anilist_app/features/home/presentation/widgets/pripri_dossier_banner.dart';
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
  String personaQuote = 'Always loyal to rewatching favorite titles until every scene is memorized!',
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
    fastestBingeLabel: 'Princess Principal (1d)',
    backlogSurvivorLabel: 'Crown Handler (30d)',
    oldestTitleLabel: '2017',
    newestTitleLabel: '2026',
    daysActive: 48,
    totalDaysInPeriod: 365,
    mostActiveDayLabel: 'May 14',
    statusPostsCount: 6,
    messagesReceivedCount: 4,
    listActivityCount: 52,
    biggestFanName: 'Ange',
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
      'Mystery',
      'Action',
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
    topStudios: const ['Actas', '3Hz'],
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
  group('PriPriAssets integrity', () {
    test('has exact 10 clean assets (5 hero backdrops + 5 avatars) with zero orphans', () {
      expect(PriPriAssets.agents.length, 5);
      expect(PriPriAssets.agents.map((a) => a.id).toSet().length, 5);
      expect(PriPriAssets.agents.map((a) => a.characterId).toSet().length, 5);
      expect(PriPriAssets.agents.map((a) => a.heroBackdropAsset).toSet().length, 5);
      expect(PriPriAssets.agents.map((a) => a.avatarAsset).toSet().length, 5);

      final expectedFiles = <String>{
        for (final agent in PriPriAssets.agents) ...[
          agent.heroBackdropAsset,
          agent.avatarAsset,
        ],
      };
      for (final path in expectedFiles) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing asset: $path');
        expect(file.lengthSync(), greaterThan(5000), reason: 'Asset too small: $path');
      }

      final diskFiles = Directory('assets/images/pripri')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.replaceAll('\\', '/'))
          .toSet();
      expect(diskFiles, equals(expectedFiles));
    });

    test('byId falls back cleanly to Ange and matchWrappedAgent maps genres deterministically', () {
      expect(PriPriAssets.byId(null).id, 'ange');
      expect(PriPriAssets.byId('').id, 'ange');
      expect(PriPriAssets.byId('unknown_agent').id, 'ange');
      expect(PriPriAssets.byId('DOROTHY').id, 'dorothy');
      expect(PriPriAssets.byId('chise').characterId, 122802);

      expect(PriPriAssets.matchWrappedAgent(topGenres: ['Mystery']).id, 'ange');
      expect(PriPriAssets.matchWrappedAgent(topGenres: ['Drama']).id, 'princess');
      expect(PriPriAssets.matchWrappedAgent(topGenres: ['Comedy']).id, 'dorothy');
      expect(PriPriAssets.matchWrappedAgent(topGenres: ['Music']).id, 'beatrice');
      expect(PriPriAssets.matchWrappedAgent(topGenres: ['Action']).id, 'chise');
    });
  });

  group('Theme state, palette tokens & contrast', () {
    test('princessPrincipalTheme exposes Albion Nocturne tokens & safe onPrimary contrast', () {
      final ange = PriPriAssets.byId('ange');
      final dorothy = PriPriAssets.byId('dorothy');

      final angeTheme = AppTheme.princessPrincipalTheme(ange);
      final angePalette = angeTheme.extension<AppThemePalette>()!;
      expect(angePalette.isPrincessPrincipal, isTrue);
      expect(angePalette.isYuYuYu, isFalse);
      expect(angePalette.isAnimeTheme, isTrue);
      expect(angePalette.secondaryAccent, PriPriAssets.antiqueBrass);
      expect(angePalette.background, PriPriAssets.albionBg);
      expect(angePalette.card, PriPriAssets.albionCard);
      expect(angeTheme.colorScheme.onPrimary, Colors.black);

      final dorothyTheme = AppTheme.princessPrincipalTheme(dorothy);
      expect(dorothyTheme.colorScheme.onPrimary, Colors.white);
      expect(
        AppTheme.getTheme(AppThemeMode.princessPrincipal, null, dorothy),
        same(dorothyTheme),
      );
    });

    test('ThemeModeNotifier and PriPriAgentNotifier persist selections', () async {
      final prefs = await _makePrefs();
      final storage = LocalStorageService(prefs);

      final modeNotifier = ThemeModeNotifier(storage);
      modeNotifier.setThemeMode(AppThemeMode.princessPrincipal);
      expect(modeNotifier.state, AppThemeMode.princessPrincipal);
      expect(ThemeModeNotifier(storage).state, AppThemeMode.princessPrincipal);

      final agentNotifier = PriPriAgentNotifier(storage);
      expect(agentNotifier.state.id, 'ange');
      agentNotifier.setAgent(PriPriAssets.byId('beatrice'));
      expect(PriPriAgentNotifier(storage).state.id, 'beatrice');
    });

    test('MankaiBackupPreferences preserves camelCase princessPrincipal & handles legacy backups', () {
      const original = MankaiBackupPreferences(
        themeMode: 'princessPrincipal',
        pripriAgentId: 'dorothy',
        yuyuyuAmbientWallpaper: true,
        yuyuyuSubtlePetals: false,
      );
      final restored = MankaiBackupPreferences.fromJson(original.toJson());
      expect(restored.themeMode, 'princessPrincipal');
      expect(restored.pripriAgentId, 'dorothy');
      expect(restored.yuyuyuAmbientWallpaper, isTrue);
      expect(restored.yuyuyuSubtlePetals, isFalse);

      final lowerInput = MankaiBackupPreferences.fromJson({
        'themeMode': 'princessprincipal',
      });
      expect(lowerInput.themeMode, 'princessPrincipal');
      expect(lowerInput.pripriAgentId, 'ange');

      final legacy = MankaiBackupPreferences.fromJson({
        'themeMode': 'dark',
        'yuyuyuHeroineId': 'fuu',
      });
      expect(legacy.themeMode, 'dark');
      expect(legacy.pripriAgentId, 'ange');
    });

    test('WrappedThemeProfile.fromPriPri and Markdown builder emit Albion Wrapped branding', () {
      final agent = PriPriAssets.byId('princess');
      final profile = WrappedThemeProfile.fromPriPri(agent);
      expect(profile.isPriPri, isTrue);
      expect(profile.titlePrefix, 'Albion Wrapped');
      expect(profile.secondaryAccent, PriPriAssets.antiqueBrass);
      expect(profile.onAccent, Colors.black);

      final compactMd = WrappedAniListMarkdownBuilder.build(
        summary: _sampleSummary(),
        hero: YuYuYuAssets.heroines.first,
        themeProfile: profile,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.compact,
      );
      expect(compactMd, contains('ALBION WRAPPED 2026'));
      expect(compactMd, contains('Princess'));
      expect(compactMd, contains('⚙️'));
      expect(compactMd, contains('Tea'));
      expect(compactMd, contains('Albion Loyalty Keeper'));
      expect(compactMd, isNot(contains('Mankai Loyalty Keeper')));
      expect(compactMd, isNot(contains('Udon')));
      expect(compactMd, isNot(contains('Yuuki Yuuna')));

      final bentoMd = WrappedAniListMarkdownBuilder.build(
        summary: _sampleSummary(),
        hero: YuYuYuAssets.heroines.first,
        themeProfile: profile,
        titleLanguage: 'ROMAJI',
        preset: WrappedPostPreset.bento,
      );
      expect(bentoMd, contains(profile.greeting));
      expect(bentoMd, contains(profile.name));
      expect(bentoMd, contains('Albion Loyalty Keeper'));
      expect(bentoMd, contains('Albion Luminary'));
      expect(bentoMd, contains('Top Secret Clean ⚙️'));
      expect(bentoMd, contains('Albion × AniList Wrapped'));
      expect(bentoMd, isNot(contains('Mankai Loyalty Keeper')));
      expect(bentoMd, isNot(contains('Pure Blossom')));
      expect(bentoMd, isNot(contains('Udon')));
      expect(bentoMd, isNot(contains('Yuuki Yuuna')));
    });

    test('WrappedThemeProfile adapts all 22 persona archetypes, sociability, clearance & RPG stats cleanly', () {
      final pripri = WrappedThemeProfile.fromPriPri(PriPriAssets.byId('princess'));
      final yuyuyu = WrappedThemeProfile.fromYuYuYu(YuYuYuAssets.heroines.first);
      const forbidden = [
        'mankai',
        'shinju',
        'sakura',
        'hero club',
        'shrine',
        'bofuu',
        'jukai',
        'udon',
      ];

      for (final heroine in YuYuYuAssets.heroines) {
        final s = _sampleSummary(matchedHeroId: heroine.id);
        final title = pripri.resolvePersonaTitle(s);
        final quote = pripri.resolvePersonaQuote(s);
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
        expect(yuyuyu.resolvePersonaTitle(s), s.personaTitle);
        expect(yuyuyu.resolvePersonaQuote(s), s.personaQuote);
      }

      const sociabilityMap = {
        'Hero Club Idol': 'Albion Luminary',
        'Club Regular': 'Team Regular',
        'Warm Ally': 'Trusted Ally',
        'Quiet Strategist': 'Quiet Strategist',
      };
      for (final entry in sociabilityMap.entries) {
        final s = _sampleSummary(sociabilityLabel: entry.key);
        expect(pripri.resolveSociabilityLabel(s), entry.value);
        expect(yuyuyu.resolveSociabilityLabel(s), entry.key);
      }

      const clearanceMap = {
        'Pure Blossom 🌸': 'Top Secret Clean ⚙️',
        'Innocent ✨': 'Clear Record ✨',
        'Cheeky Hero 👀': 'Under Surveillance 👀',
        'Wild Jukai 🔥': 'Classified Red 🔥',
      };
      for (final entry in clearanceMap.entries) {
        final s = _sampleSummary(purificationLabel: entry.key);
        expect(pripri.resolvePurificationLabel(s), entry.value);
        expect(yuyuyu.resolvePurificationLabel(s), entry.key);
      }

      expect(pripri.resolveRpgStatLabel('Udon Stamina'), 'Tea Stamina');
      expect(pripri.resolveRpgStatLabel('Binge Power'), 'Binge Power');
      expect(yuyuyu.resolveRpgStatLabel('Udon Stamina'), 'Udon Stamina');
    });
  });

  group('Princess Principal widgets (360x800)', () {
    testWidgets('PriPriDossierBanner renders hero backdrop, toggles inline note, switches agents, and shows inline status',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final prefs = await _makePrefs({
        LocalStorageService.keyAppTheme: AppThemeMode.princessPrincipal.name,
        LocalStorageService.keyPripriAgent: 'ange',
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
              final agent = ref.watch(pripriAgentProvider);
              return MaterialApp(
                theme: AppTheme.princessPrincipalTheme(agent),
                home: const Scaffold(
                  body: SingleChildScrollView(child: PriPriDossierBanner()),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ange le Carré'), findsOneWidget);
      expect(find.text('CASE FILE • NO. 01'), findsOneWidget);
      expect(find.byKey(const ValueKey('pripri_inline_note')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('pripri_agent_art_tap')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pripri_inline_note')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('pripri_switch_princess')));
      await tester.pumpAndSettle();
      expect(container.read(pripriAgentProvider).id, 'princess');
      expect(find.text('CASE FILE • NO. 02'), findsOneWidget);
      expect(find.byKey(const ValueKey('pripri_inline_note')), findsNothing);

      container
          .read(yuyuyuInlineStatusProvider.notifier)
          .showProgressSaved(isManga: false, newProgress: 4);
      await tester.pump();
      expect(find.text('✓ Ep 4 saved inline'), findsOneWidget);
      container.read(yuyuyuInlineStatusProvider.notifier).clear();
    });

    testWidgets('PriPriThemeCard activates Princess Principal mode on tap', (tester) async {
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
                  child: PriPriThemeCard(
                    selected: false,
                    agent: PriPriAssets.byId('chise'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Princess Principal'), findsOneWidget);
      expect(find.text('Apply'), findsOneWidget);
      await tester.tap(find.text('Princess Principal'));
      await tester.pumpAndSettle();
      expect(container.read(themeModeProvider), AppThemeMode.princessPrincipal);
    });

    testWidgets('MankaiAmbientScaffoldBody renders PriPriAmbientWallpaper with hero backdrop at 0.20 opacity',
        (tester) async {
      final prefs = await _makePrefs({
        LocalStorageService.keyAppTheme: AppThemeMode.princessPrincipal.name,
        LocalStorageService.keyPripriAgent: 'beatrice',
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
            theme: AppTheme.princessPrincipalTheme(PriPriAssets.byId('beatrice')),
            home: const Scaffold(
              body: MankaiAmbientScaffoldBody(child: Text('Body')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PriPriAmbientWallpaper), findsNothing);

      container
          .read(yuyuyuVisualSettingsProvider.notifier)
          .setAmbientWallpaper(true);
      await tester.pumpAndSettle();
      expect(find.byType(PriPriAmbientWallpaper), findsOneWidget);

      final backdrop = tester.widget<MankaiBackdropImage>(
        find.descendant(
          of: find.byType(PriPriAmbientWallpaper),
          matching: find.byType(MankaiBackdropImage),
        ),
      );
      expect(backdrop.assetPath, PriPriAssets.byId('beatrice').heroBackdropAsset);
      expect(backdrop.opacity, MankaiAmbientWallpaper.ambientOpacity);
      expect(backdrop.opacity, 0.20);
    });

    testWidgets('WrappedBentoPoster renders Albion Wrapped Portrait & Widescreen cleanly',
        (tester) async {
      final profile = WrappedThemeProfile.fromPriPri(PriPriAssets.byId('ange'));
      final summary = _sampleSummary();

      for (final wide in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.princessPrincipalTheme(PriPriAssets.byId('ange')),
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
        expect(find.textContaining('Albion Wrapped 2026'), findsOneWidget);
        expect(find.text('Albion Loyalty Keeper'), findsOneWidget);
        expect(find.text('Top Secret Clean ⚙️'), findsOneWidget);
        expect(find.text('Agent Rank'), findsOneWidget);
        expect(find.text('Black Tea'), findsOneWidget);
        expect(find.textContaining('Albion × AniList Wrapped'), findsOneWidget);
        expect(find.textContaining('Ange le Carré'), findsOneWidget);
        expect(find.text('Mankai Loyalty Keeper'), findsNothing);
        expect(find.textContaining('Pure Blossom'), findsNothing);
        expect(find.textContaining('Yuuki Yuuna'), findsNothing);
      }
    });

    testWidgets('MankaiSectionHeader shows PriPriGearCrestGlyph in Princess Principal mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.princessPrincipalTheme(PriPriAssets.byId('dorothy')),
          home: const Scaffold(
            body: MankaiSectionHeader(
              title: 'Anime In Progress',
              dotColor: Colors.blue,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PriPriGearCrestGlyph), findsOneWidget);
      expect(find.byType(MankaiBlossomGlyph), findsNothing);
    });

    testWidgets('SakuraPetalsOverlay supports all 4 PriPriParticleStyle shapes cleanly',
        (tester) async {
      for (final style in PriPriParticleStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SakuraPetalsOverlay(
                petalColor: PriPriAssets.antiqueBrass,
                pripriParticleStyle: style,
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
