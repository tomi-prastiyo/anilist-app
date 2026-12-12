import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/features/activity/presentation/activity_screen.dart';
import 'package:anilist_app/features/mal_addon/data/mal_api_client.dart';
import 'package:anilist_app/features/mal_addon/data/mal_models.dart';
import 'package:anilist_app/features/mal_addon/presentation/mal_media_detail_screen.dart';
import 'package:anilist_app/features/mal_addon/presentation/widgets/mal_entry_editor_sheet.dart';
import 'package:anilist_app/shared/feedback/error_view.dart';
import 'package:anilist_app/shared/widgets/progress_shelf_card.dart';

class _FailingMalApiClient extends MalApiClient {
  _FailingMalApiClient() : super(SecureStorageService());

  @override
  Future<MalMediaDetail> fetchMediaDetail({
    required bool isManga,
    required int malId,
  }) async {
    throw Exception('Simulated network outage');
  }
}

void main() {
  group('Wave 3 Twin-Feature Consistency Tests', () {
    testWidgets(
      'MalEntryEditorBottomSheet matches AniList Editor sticky Save, Title Case labels, Max pill & tappable Repeat',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const entry = MalListEntry(
          malId: 101,
          isManga: false,
          title: 'Yuuki Yuuna wa Yuusha de Aru',
          listStatus: 'watching',
          progress: 3,
          totalEpisodes: 12,
          score: 0,
          repeat: 1,
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.yuyuyuTheme(),
              home: const Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: MalEntryEditorBottomSheet(entry: entry),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Status'), findsOneWidget);
        expect(find.text('Score (0–10)'), findsOneWidget);
        expect(find.text('No Score'), findsOneWidget);
        expect(find.text('Max'), findsOneWidget);
        expect(find.text('3 / 12'), findsOneWidget);

        await tester.tap(find.text('Max'));
        await tester.pumpAndSettle();
        expect(find.text('12 / 12'), findsOneWidget);

        // Tap Repeat numeric value (1) -> opens numeric input dialog
        await tester.scrollUntilVisible(
          find.text('Times Rewatched'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('1'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
      },
    );

    testWidgets('MalMediaDetailScreen renders shared ErrorView on failure', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            malApiClientProvider.overrideWithValue(_FailingMalApiClient()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MalMediaDetailScreen(malId: 55315, isManga: false),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets('ProgressShelfCard uses uniform 300px width with or without volume increment', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                SizedBox(
                  height: 136,
                  child: ProgressShelfCard(
                    mediaId: 1,
                    title: 'Manga No Vol',
                    coverUrl: null,
                    badgeText: 'Reading',
                    badgeColor: AppColors.statusRepeating,
                    subtitleText: 'Ch 4/12 • Vol 0/?',
                    progress: 4,
                    total: 12,
                    accentColor: AppColors.statusRepeating,
                    heroScope: 'test_1',
                    isManga: true,
                    onTap: () {},
                    onIncrement: () {},
                  ),
                ),
                SizedBox(
                  height: 136,
                  child: ProgressShelfCard(
                    mediaId: 2,
                    title: 'Manga With Vol',
                    coverUrl: null,
                    badgeText: 'Reading',
                    badgeColor: AppColors.statusRepeating,
                    subtitleText: 'Ch 4/12 • Vol 1/3',
                    progress: 4,
                    total: 12,
                    accentColor: AppColors.statusRepeating,
                    heroScope: 'test_2',
                    isManga: true,
                    onTap: () {},
                    onIncrement: () {},
                    onIncrementVolume: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final cards = tester.widgetList<ProgressShelfCard>(find.byType(ProgressShelfCard)).toList();
      final sizeNoVol = tester.getSize(find.byWidget(cards[0]));
      final sizeWithVol = tester.getSize(find.byWidget(cards[1]));
      expect(sizeNoVol.width, 300);
      expect(sizeWithVol.width, 300);
    });

    testWidgets('ActivityScreen does not crash and never uses legacy Friends Only label', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ActivityScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Friends Only'), findsNothing);
    });
  });
}
