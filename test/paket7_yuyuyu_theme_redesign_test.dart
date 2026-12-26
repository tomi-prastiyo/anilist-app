import 'dart:io';

import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/theme/theme_provider.dart';
import 'package:anilist_app/features/home/presentation/widgets/yuyuyu_hero_banner.dart';
import 'package:anilist_app/features/settings/data/local_backup_service.dart';
import 'package:anilist_app/features/settings/presentation/widgets/theme_selector_cards.dart';
import 'package:anilist_app/shared/cards/media_card.dart';
import 'package:anilist_app/shared/widgets/mankai_motifs.dart';
import 'package:anilist_app/shared/widgets/sakura_petals_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Paket 7 — YuYuYu Assets & Visual Settings (Hero Form Only)', () {
    test('all 22 heroines map 22 unique offline Hero Form WebP backdrops with zero unused files',
        () {
      expect(YuYuYuAssets.heroines.length, 22);

      final mappedPaths = <String>{};
      for (final h in YuYuYuAssets.heroines) {
        expect(h.heroArtAsset, endsWith('.webp'));
        expect(h.fairyQuirk.trim(), isNotEmpty);
        expect(File(h.heroArtAsset).existsSync(), isTrue,
            reason: 'Missing Hero Form asset for ${h.id}: ${h.heroArtAsset}');
        mappedPaths.add(h.heroArtAsset);

        final backdrop = YuYuYuAssets.backdropFor(h);
        expect(backdrop.assetPath, h.heroArtAsset);
        expect(File(backdrop.assetPath).existsSync(), isTrue);
      }

      expect(mappedPaths.length, 22);

      final diskPaths = Directory('assets/images/yuyuyu/backdrops')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.replaceAll('\\', '/'))
          .toSet();
      expect(diskPaths, equals(mappedPaths));

      const removedFiles = [
        'assets/images/yuyuyu/backdrops/bd_mimori_itsuki.webp',
        'assets/images/yuyuyu/backdrops/kv_washio.webp',
        'assets/images/yuyuyu/backdrops/kv_nowayu.webp',
        'assets/images/yuyuyu/backdrops/kv_kumeyu.webp',
        'assets/images/yuyuyu/backdrops/kv_daimankai.webp',
      ];
      for (final removed in removedFiles) {
        expect(File(removed).existsSync(), isFalse,
            reason: 'Obsolete backdrop should be deleted: $removed');
      }
    });

    test('YuYuYuVisualSettingsNotifier loads minimalist defaults and persists updates',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final initial = container.read(yuyuyuVisualSettingsProvider);
      expect(initial.ambientWallpaper, isFalse);
      expect(initial.subtlePetals, isTrue);

      final notifier = container.read(yuyuyuVisualSettingsProvider.notifier);
      notifier.setAmbientWallpaper(true);
      notifier.setSubtlePetals(false);

      final reloaded = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(reloaded.dispose);
      final persisted = reloaded.read(yuyuyuVisualSettingsProvider);
      expect(persisted.ambientWallpaper, isTrue);
      expect(persisted.subtlePetals, isFalse);
    });

    test('MankaiBackupPreferences round-trips visual settings and ignores legacy keys',
        () {
      const prefs = MankaiBackupPreferences(
        themeMode: 'yuyuyu',
        yuyuyuHeroineId: 'mimori',
        yuyuyuAmbientWallpaper: true,
        yuyuyuSubtlePetals: false,
      );
      final decoded = MankaiBackupPreferences.fromJson(prefs.toJson());
      expect(decoded.yuyuyuAmbientWallpaper, isTrue);
      expect(decoded.yuyuyuSubtlePetals, isFalse);
      expect(prefs.toJson().containsKey('yuyuyuChibiPeek'), isFalse);

      // Legacy backup with obsolete yuyuyuArtMode / yuyuyuChibiPeek falls back safely.
      final legacy = MankaiBackupPreferences.fromJson({
        'themeMode': 'yuyuyu',
        'yuyuyuHeroineId': 'fuu',
        'yuyuyuArtMode': 'setouchiCozy',
        'yuyuyuChibiPeek': true,
      });
      expect(legacy.yuyuyuAmbientWallpaper, isFalse);
      expect(legacy.yuyuyuSubtlePetals, isTrue);
    });
  });

  group('Paket 7 — Hero Terminal, Wallpaper Layer, Petals & Settings Panel', () {
    testWidgets(
      'YuYuYuHeroBanner toggles inline chibi/fairy notes and displays silent +1 status without SnackBar',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        tester.view.physicalSize = const Size(1080, 2412);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const Scaffold(body: YuYuYuHeroBanner()),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        final yuuna = YuYuYuAssets.heroines.first;

        // Tap chibi sprite -> opens inline note inside card, zero SnackBar.
        await tester.tap(find.byKey(const ValueKey('hero_chibi_tap')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byKey(const ValueKey('hero_inline_note')), findsOneWidget);
        expect(find.text('${yuuna.shortName}: ${yuuna.cuteGreeting}'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);

        // Tap fairy sprite -> switches inline note to fairy quirk.
        await tester.tap(find.byKey(const ValueKey('hero_fairy_tap')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(yuuna.fairyQuirk), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);

        // Trigger silent inline +1 status and verify auto-clear after 3s.
        container
            .read(yuyuyuInlineStatusProvider.notifier)
            .showProgressSaved(isManga: false, newProgress: 9);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('✓ Ep 9 saved inline'), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('✓ Ep 9 saved inline'), findsNothing);
      },
    );

    testWidgets('MankaiAmbientScaffoldBody places wallpaper behind child only when enabled',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(
              body: MankaiAmbientScaffoldBody(
                child: Text('Foreground Content'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MankaiAmbientWallpaper), findsNothing);
      expect(find.text('Foreground Content'), findsOneWidget);

      container.read(yuyuyuVisualSettingsProvider.notifier).setAmbientWallpaper(true);
      await tester.pump();

      expect(find.byType(MankaiAmbientWallpaper), findsOneWidget);
      final stack = tester.widget<Stack>(
        find.descendant(
          of: find.byType(MankaiAmbientScaffoldBody),
          matching: find.byType(Stack),
        ).first,
      );
      // Wallpaper must be the first child (strictly behind foreground content).
      expect(stack.children.first, isA<Positioned>());
      expect(stack.children.last, isA<Text>());

      // Soft Full-Color mode: tuned opacity (0.20) without monochrome ColorFiltered.
      final backdropImage = tester.widget<MankaiBackdropImage>(
        find.descendant(
          of: find.byType(MankaiAmbientWallpaper),
          matching: find.byType(MankaiBackdropImage),
        ),
      );
      expect(backdropImage.opacity, MankaiAmbientWallpaper.ambientOpacity);
      expect(backdropImage.opacity, 0.20);
      expect(
        find.descendant(
          of: find.byType(MankaiAmbientWallpaper),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
    });

    testWidgets('SakuraPetalsOverlay renders every YuYuYuParticleStyle cleanly', (tester) async {
      for (final style in YuYuYuParticleStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SakuraPetalsOverlay(
                petalColor: YuYuYuAssets.heroines.first.accentColor,
                particleStyle: style,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull, reason: 'Failed for style $style');
      }
    });

    testWidgets('YuYuYuVisualSettingsPanel shows only 2 clean switches without Chibi Corner Peek',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: YuYuYuVisualSettingsPanel(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byType(SwitchListTile), findsNWidgets(2));
      expect(find.text('Chibi Corner Peek'), findsNothing);
      expect(find.byKey(const ValueKey('yuyuyu_toggle_peek')), findsNothing);
      expect(find.text('Hero Form'), findsNothing);
      expect(find.text('Chapter KV'), findsNothing);
      expect(find.text('Setouchi Cozy'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('yuyuyu_toggle_petals')));
      await tester.tap(find.byKey(const ValueKey('yuyuyu_toggle_wallpaper')));
      await tester.pump();

      final updated = container.read(yuyuyuVisualSettingsProvider);
      expect(updated.subtlePetals, isFalse);
      expect(updated.ambientWallpaper, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Compact MediaCard and YuYuYuThemeCard render cleanly on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final yuuna = YuYuYuAssets.heroines.first;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.yuyuyuTheme(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    MediaCard(
                      mode: MediaCardMode.compact,
                      media: const {
                        'id': 235,
                        'type': 'ANIME',
                        'format': 'TV',
                        'title': {'romaji': 'Meitantei Conan'},
                        'episodes': null,
                        'coverImage': {},
                        'nextAiringEpisode': {
                          'episode': 1225,
                          'timeUntilAiring': 273600,
                        },
                      },
                      userProgress: 1224,
                      userScore: 8.0,
                      scoreFormat: 'POINT_10_DECIMAL',
                      onIncrementProgress: () {},
                    ),
                    const SizedBox(height: 12),
                    YuYuYuThemeCard(selected: true, heroine: yuuna),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Ep 1224/?'), findsOneWidget);
      expect(find.textContaining('Prog:'), findsNothing);
      expect(find.text('YuYuYu Mankai'), findsOneWidget);
      expect(find.text('Yuuna Yuuki • Sakura'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
