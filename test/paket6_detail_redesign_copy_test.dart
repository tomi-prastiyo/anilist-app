import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilist_app/core/network/api_client.dart';
import 'package:anilist_app/core/storage/local_storage_service.dart';
import 'package:anilist_app/core/storage/secure_storage_service.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/core/utils/clipboard_util.dart';
import 'package:anilist_app/core/utils/text_util.dart';
import 'package:anilist_app/features/auth/data/auth_repository.dart';
import 'package:anilist_app/features/auth/presentation/auth_controller.dart';
import 'package:anilist_app/features/character_staff/data/character_staff_repository.dart';
import 'package:anilist_app/features/character_staff/presentation/character_detail_screen.dart';
import 'package:anilist_app/features/character_staff/presentation/staff_detail_screen.dart';
import 'package:anilist_app/features/media_detail/data/media_detail_repository.dart';
import 'package:anilist_app/features/media_detail/presentation/media_detail_screen.dart';
import 'package:anilist_app/features/media_detail/presentation/widgets/media_overview_sections.dart';
import 'package:anilist_app/features/media_detail/presentation/widgets/media_stats_and_tags_section.dart';

import 'helpers/fake_repositories.dart';

class _FakeMediaDetailRepo extends MediaDetailRepository {
  final Map<String, dynamic> media;

  _FakeMediaDetailRepo(this.media) : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchMediaDetail(int mediaId) async => media;

  @override
  Future<List<Map<String, dynamic>>> fetchFollowingMediaList(int mediaId) async =>
      const [];

  @override
  Future<Map<String, List<Map<String, dynamic>>>> fetchMediaThemes({
    required int anilistId,
    int? malId,
    required String queryTitle,
  }) async =>
      const {'openings': [], 'endings': [], 'insertSongs': []};
}

class _FakeCharStaffRepo extends CharacterStaffRepository {
  _FakeCharStaffRepo() : super(ApiClient(SecureStorageService()));

  @override
  Future<Map<String, dynamic>> fetchCharacter(int id) async => {
        'id': id,
        'siteUrl': 'https://anilist.co/character/$id',
        'name': {'userPreferred': 'Yuuki Yuuna', 'native': '結城友奈'},
        'image': {'large': null},
        'description': 'A bright second-year student in the Sanshu Hero Club.',
        'isFavourite': false,
        'media': {'edges': const []},
      };

  @override
  Future<Map<String, dynamic>> fetchStaff(int id) async => {
        'id': id,
        'siteUrl': 'https://anilist.co/staff/$id',
        'name': {'userPreferred': 'Haruka Terui', 'native': '照井春佳'},
        'image': {'large': null},
        'primaryOccupations': ['Voice Actor'],
        'description': 'Japanese voice actress known for Yuuki Yuuna.',
        'isFavourite': false,
        'characterMedia': {'edges': const []},
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final copiedTexts = <String>[];

  setUp(() {
    copiedTexts.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map?;
        final text = args?['text'] as String?;
        if (text != null) copiedTexts.add(text);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('Paket 6 — Detail Redesign & Universal Easy Copy-Paste', () {
    test('TextUtil.truncateWords and formatCompactCount handle edge cases safely', () {
      expect(TextUtil.truncateWords('Short text', maxChars: 20), 'Short text');

      final truncated = TextUtil.truncateWords(
        'Alpha beta gamma delta epsilon zeta eta theta iota',
        maxChars: 24,
      );
      expect(truncated.endsWith('…'), isTrue);
      expect(truncated.contains('epsil'), isFalse);

      // Emoji / multi-code-unit characters must not split mid-grapheme.
      final emojiText = '${'🌸' * 12} end';
      final emojiTruncated = TextUtil.truncateWords(emojiText, maxChars: 6);
      expect(emojiTruncated.startsWith('🌸' * 6), isTrue);

      expect(TextUtil.formatCompactCount(null), '-');
      expect(TextUtil.formatCompactCount(0), '-');
      expect(TextUtil.formatCompactCount(950), '950');
      expect(TextUtil.formatCompactCount(142500), '142.5K');
      expect(TextUtil.formatCompactCount(1200000), '1.2M');
    });

    testWidgets('ClipboardUtil.copy writes to clipboard and shows SnackBar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    ClipboardUtil.copy(context, '  Yuuki Yuuna  ', label: 'title'),
                child: const Text('Copy Now'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Copy Now'));
      await tester.pumpAndSettle();

      expect(copiedTexts, ['Yuuki Yuuna']);
      expect(find.text('Copied title to clipboard'), findsOneWidget);
    });

    testWidgets('MediaKeyStatsStrip renders Score, Mean, Popular, Favs, and Rank on 360dp',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: MediaKeyStatsStrip(
                media: {
                  'averageScore': 82,
                  'meanScore': 80,
                  'popularity': 142500,
                  'favourites': 5400,
                  'rankings': [
                    {'rank': 12, 'type': 'RATED', 'allTime': true},
                  ],
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('82%'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('142.5K'), findsOneWidget);
      expect(find.text('5.4K'), findsOneWidget);
      expect(find.text('#12'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaKeyStatsStrip hides duplicate Mean when equal to averageScore',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: MediaKeyStatsStrip(
                media: {
                  'averageScore': 71,
                  'meanScore': 71,
                  'popularity': 28200,
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('71%'), findsOneWidget);
      expect(find.text('Score'), findsOneWidget);
      expect(find.text('Mean'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaGenresTagsSection hides spoilers, expands tags, and opens Tag sheet on 360dp',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final tags = [
        for (var i = 1; i <= 12; i++)
          {
            'name': 'Tag $i',
            'rank': 90 - i,
            'isMediaSpoiler': false,
            'description': 'Description for tag $i.',
          },
        {
          'name': 'Secret Plot Twist',
          'rank': 85,
          'isMediaSpoiler': true,
          'description': 'Major late-series reveal.',
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: MediaGenresTagsSection(
                genres: const ['Action', 'Drama'],
                tags: tags,
                isAnime: true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Action'), findsOneWidget);
      expect(find.text('Drama'), findsOneWidget);
      expect(find.text('Tag 1'), findsOneWidget);
      expect(find.text('Tag 12'), findsNothing);
      expect(find.text('Secret Plot Twist'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('media_all_tags_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Tag 12'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('media_spoiler_tags_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Secret Plot Twist'), findsOneWidget);

      await tester.tap(find.text('Tag 1'));
      await tester.pumpAndSettle();
      expect(find.text('Description for tag 1.'), findsOneWidget);
      expect(find.text('Copy Tag'), findsOneWidget);
      expect(find.text('Find Similar'), findsOneWidget);

      await tester.tap(find.text('Copy Tag'));
      await tester.pumpAndSettle();
      expect(copiedTexts, ['Tag 1']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MediaTitlesCard copies Romaji, English, Native, and Synonyms on 1 tap',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: MediaTitlesCard(
                romaji: 'Yuuki Yuuna wa Yuusha de Aru',
                english: 'Yuki Yuna is a Hero',
                native: '結城友奈は勇者である',
                synonyms: ['YuYuYu'],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Yuuki Yuuna wa Yuusha de Aru'));
      await tester.pump();
      await tester.tap(find.text('Yuki Yuna is a Hero'));
      await tester.pump();
      await tester.tap(find.text('結城友奈は勇者である'));
      await tester.pump();
      await tester.tap(find.text('YuYuYu'));
      await tester.pump();

      expect(copiedTexts, [
        'Yuuki Yuuna wa Yuusha de Aru',
        'Yuki Yuna is a Hero',
        '結城友奈は勇者である',
        'YuYuYu',
      ]);
    });

    testWidgets('MediaDetailScreen renders SelectionArea, stats, notes, synopsis copy, genres & tags on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeMediaDetailRepo({
        'id': 20800,
        'type': 'ANIME',
        'format': 'TV',
        'status': 'FINISHED',
        'episodes': 12,
        'averageScore': 78,
        'meanScore': 77,
        'popularity': 98200,
        'favourites': 2300,
        'title': {
          'romaji': 'Yuuki Yuuna wa Yuusha de Aru',
          'english': 'Yuki Yuna is a Hero',
          'native': '結城友奈は勇者である',
        },
        'synonyms': ['YuYuYu'],
        'description': 'Yuna Yuki is a second-year middle school student living an ordinary life.',
        'genres': ['Action', 'Drama', 'Mahou Shoujo'],
        'tags': [
          {
            'name': 'Cute Girls Doing Cute Things',
            'rank': 80,
            'isMediaSpoiler': false,
            'description': 'Focuses on daily lives of cute female characters.',
          },
          {
            'name': 'Tragedy',
            'rank': 85,
            'isMediaSpoiler': true,
            'description': 'Heavy emotional consequences.',
          },
        ],
        'rankings': [
          {'rank': 55, 'type': 'RATED', 'context': 'highest rated', 'year': 2014},
        ],
        'studios': {
          'edges': [
            {
              'isMain': true,
              'node': {'id': 418, 'name': 'Studio Gokumi'},
            },
          ],
        },
        'mediaListEntry': {
          'id': 1,
          'status': 'COMPLETED',
          'progress': 12,
          'notes': 'All-time comfort hero club series.',
        },
      });

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            mediaDetailRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              (ref) => StaticAuthController(ref.watch(authRepositoryProvider)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MediaDetailScreen(mediaId: 20800),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SelectionArea), findsOneWidget);
      expect(find.text('98.2K'), findsOneWidget);
      expect(find.text('2.3K'), findsOneWidget);
      expect(find.text('Personal Notes'), findsOneWidget);
      expect(find.text('All-time comfort hero club series.'), findsOneWidget);
      expect(find.text('Mahou Shoujo'), findsOneWidget);
      expect(find.text('Show Spoilers (1)'), findsOneWidget);
      expect(find.text('Tragedy'), findsNothing);

      await tester.tap(find.byTooltip('Copy synopsis'));
      await tester.pumpAndSettle();
      expect(copiedTexts.single, contains('Yuna Yuki is a second-year'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('CharacterDetailScreen and StaffDetailScreen support SelectionArea and copyable names/bios on 360dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeCharStaffRepo();

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            characterStaffRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              (ref) => StaticGuestController(ref.watch(authRepositoryProvider)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CharacterDetailScreen(characterId: 88842),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SelectionArea), findsOneWidget);
      await tester.tap(find.text('結城友奈'));
      await tester.pump();
      expect(copiedTexts.last, '結城友奈');
      await tester.tap(find.byTooltip('Copy character bio'));
      await tester.pump();
      expect(copiedTexts.last, contains('Sanshu Hero Club'));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            characterStaffRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              (ref) => StaticGuestController(ref.watch(authRepositoryProvider)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StaffDetailScreen(staffId: 112233),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SelectionArea), findsOneWidget);
      await tester.tap(find.text('照井春佳'));
      await tester.pump();
      expect(copiedTexts.last, '照井春佳');
      await tester.tap(find.byTooltip('Copy staff bio'));
      await tester.pump();
      expect(copiedTexts.last, contains('voice actress'));
      expect(tester.takeException(), isNull);
    });
  });
}
