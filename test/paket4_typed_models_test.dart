import 'package:flutter_test/flutter_test.dart';
import 'package:anilist_app/core/models/media_models.dart';
import 'package:anilist_app/shared/widgets/airing_countdown.dart';

void main() {
  group('Core Typed Media Models', () {
    test('MediaTitle parses JSON, round-trips, and resolves preferred language with fallbacks', () {
      final full = MediaTitle.fromJson({
        'romaji': 'Yuuki Yuuna wa Yuusha de Aru',
        'english': 'Yuki Yuna is a Hero',
        'native': '結城友奈は勇者である',
        'userPreferred': 'Yuki Yuna',
      });
      expect(full.preferred('ROMAJI'), 'Yuuki Yuuna wa Yuusha de Aru');
      expect(full.preferred('english'), 'Yuki Yuna is a Hero');
      expect(full.preferred('NATIVE'), '結城友奈は勇者である');
      expect(MediaTitle.fromJson(full.toJson()), full);

      final blankFallback = MediaTitle.fromJson({
        'romaji': '   ',
        'english': '',
        'userPreferred': 'Preferred Fallback',
      });
      expect(blankFallback.preferred('ROMAJI'), 'Preferred Fallback');
      expect(blankFallback.preferred('ENGLISH'), 'Preferred Fallback');
      expect(blankFallback.preferred('NATIVE'), 'Preferred Fallback');

      expect(MediaTitle.fromJson(null).preferred('ROMAJI'), 'Unknown');
      expect(const MediaTitle().preferred('ENGLISH'), 'Unknown');
    });

    test('MediaCoverImage respects bestUrl precedence and round-trips', () {
      final full = MediaCoverImage.fromJson({
        'extraLarge': 'https://img/xl.jpg',
        'large': 'https://img/lg.jpg',
        'medium': 'https://img/md.jpg',
        'color': '#FF6699',
      });
      expect(full.bestUrl, 'https://img/xl.jpg');
      expect(MediaCoverImage.tryFromJson(full.toJson()), full);

      expect(
        MediaCoverImage.tryFromJson({'extraLarge': '', 'large': 'https://img/lg.jpg'})?.bestUrl,
        'https://img/lg.jpg',
      );
      expect(
        MediaCoverImage.tryFromJson({'medium': 'https://img/md.jpg'})?.bestUrl,
        'https://img/md.jpg',
      );
      expect(MediaCoverImage.tryFromJson({}), isNull);
      expect(MediaCoverImage.tryFromJson(null), isNull);
    });

    test('NextAiringEpisode validates fields, round-trips, and resolves airingAt fallback', () {
      final explicit = NextAiringEpisode.tryFromJson({
        'episode': 7.0,
        'airingAt': 1700003600.0,
        'timeUntilAiring': 3600,
      });
      expect(explicit, isNotNull);
      expect(explicit!.episode, 7);
      expect(explicit.airingAt, 1700003600);
      expect(explicit.resolvedAiringAt(now: DateTime.fromMillisecondsSinceEpoch(0)), 1700003600);
      expect(NextAiringEpisode.tryFromJson(explicit.toJson()), explicit);

      final relativeOnly = NextAiringEpisode.tryFromJson({
        'episode': 3,
        'timeUntilAiring': 1800,
      });
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);
      expect(relativeOnly!.resolvedAiringAt(now: now), 1700001800);

      expect(NextAiringEpisode.tryFromJson(null), isNull);
      expect(NextAiringEpisode.tryFromJson({}), isNull);
      expect(NextAiringEpisode.tryFromJson({'episode': 0, 'airingAt': 100}), isNull);
      expect(NextAiringEpisode.tryFromJson({'episode': 4}), isNull);
    });

    test('FuzzyDate handles populated and partial dates cleanly', () {
      final full = FuzzyDate.tryFromJson({'year': 2026, 'month': 4.0, 'day': 1});
      expect(full, isNotNull);
      expect(full!.isPopulated, isTrue);
      expect(FuzzyDate.tryFromJson(full.toJson()), full);

      final partial = FuzzyDate.tryFromJson({'year': 2024});
      expect(partial!.isPopulated, isTrue);
      expect(partial.month, isNull);

      expect(FuzzyDate.tryFromJson({'year': null, 'month': null}), isNull);
      expect(FuzzyDate.tryFromJson(null), isNull);
    });

    test('MediaSummary handles full payload, partial payload, double coercion, and copyWith', () {
      final raw = {
        'id': 20800.0,
        'idMal': 25519,
        'type': 'ANIME',
        'status': 'RELEASING',
        'format': 'TV',
        'title': {
          'romaji': 'Yuuki Yuuna wa Yuusha de Aru',
          'english': 'Yuki Yuna is a Hero',
        },
        'coverImage': {'extraLarge': 'https://img/yuyuyu.jpg'},
        'bannerImage': 'https://img/banner.jpg',
        'episodes': 12.0,
        'averageScore': 78,
        'season': 'FALL',
        'seasonYear': 2014,
        'isAdult': false,
        'startDate': {'year': 2014, 'month': 10, 'day': 17},
        'nextAiringEpisode': {'episode': 8, 'airingAt': 1700005000},
      };

      final parsed = MediaSummary.fromJson(raw);
      expect(parsed.id, 20800);
      expect(parsed.idMal, 25519);
      expect(parsed.episodes, 12);
      expect(parsed.title.preferred('ENGLISH'), 'Yuki Yuna is a Hero');
      expect(parsed.coverImage?.bestUrl, 'https://img/yuyuyu.jpg');
      expect(parsed.nextAiringEpisode?.episode, 8);
      expect(MediaSummary.fromJson(parsed.toJson()), parsed);

      final updated = parsed.copyWith(episodes: 24, status: 'FINISHED');
      expect(updated.episodes, 24);
      expect(updated.status, 'FINISHED');
      expect(updated.id, parsed.id);

      final minimal = MediaSummary.fromJson({'id': 99});
      expect(minimal.id, 99);
      expect(minimal.title.preferred('ROMAJI'), 'Unknown');
      expect(minimal.coverImage, isNull);
      expect(minimal.nextAiringEpisode, isNull);
      expect(minimal.isAdult, isFalse);
      expect(MediaSummary.fromJson(null).id, 0);
    });

    test('MediaListEntryModel resolves effectiveStatus, copyWith, and round-trip JSON', () {
      final entry = MediaListEntryModel.fromJson(
        {
          'id': 501,
          'progress': 6.0,
          'progressVolumes': 1,
          'score': 9,
          'repeat': 2,
          'updatedAt': 1700000100,
          'startedAt': {'year': 2026, 'month': 1},
          'media': {
            'id': 20800,
            'type': 'ANIME',
            'episodes': 12,
            'title': {'romaji': 'Yuuki Yuuna'},
          },
        },
        groupStatus: 'repeating',
      );

      expect(entry.id, 501);
      expect(entry.mediaId, 20800);
      expect(entry.progress, 6);
      expect(entry.score, 9.0);
      expect(entry.repeat, 2);
      expect(entry.effectiveStatus, 'REPEATING');
      expect(MediaListEntryModel.fromJson(entry.toJson()), entry);

      final explicitStatus = entry.copyWith(status: 'COMPLETED', progress: 12);
      expect(explicitStatus.effectiveStatus, 'COMPLETED');
      expect(explicitStatus.progress, 12);

      final fallbackStatus = MediaListEntryModel.fromJson({
        'id': 1,
        'media': {'id': 2},
      });
      expect(fallbackStatus.effectiveStatus, 'CURRENT');
    });

    test('AiringCountdownData.fromMedia keeps manga guard and parses anime nextAiringEpisode', () {
      expect(
        AiringCountdownData.fromMedia({
          'id': 10,
          'type': 'MANGA',
          'nextAiringEpisode': {'episode': 2, 'airingAt': 1700005000},
        }),
        isNull,
      );
      expect(
        AiringCountdownData.fromMedia({
          'id': 11,
          'type': 'ANIME',
          'chapters': 45,
          'nextAiringEpisode': {'episode': 2, 'airingAt': 1700005000},
        }),
        isNull,
      );
      expect(
        AiringCountdownData.fromMedia({
          'id': 12,
          'type': 'ANIME',
          'nextAiringEpisode': {'episode': 0, 'airingAt': 1700005000},
        }),
        isNull,
      );
      final anime = AiringCountdownData.fromMedia({
        'id': 13,
        'type': 'ANIME',
        'nextAiringEpisode': {'episode': 5, 'airingAt': 1700005000},
      });
      expect(anime, isNotNull);
      expect(anime!.episode, 5);
      expect(anime.airingAt, 1700005000);
    });
  });
}
