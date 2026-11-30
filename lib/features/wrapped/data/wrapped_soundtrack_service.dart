import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media_detail/data/media_detail_repository.dart';
import 'wrapped_models.dart';

final wrappedSoundtrackServiceProvider = Provider<WrappedSoundtrackService>((ref) {
  return WrappedSoundtrackService();
});

class WrappedSoundtrackTrack {
  final String trackId;
  final int mediaId;
  final String animeTitle;
  final String? coverUrl;
  final String songName;
  final String artist;
  final String shortBadge;
  final bool isOpening;
  final bool fromNewAnime;
  final List<String> audioUrls;

  const WrappedSoundtrackTrack({
    required this.trackId,
    required this.mediaId,
    required this.animeTitle,
    this.coverUrl,
    required this.songName,
    required this.artist,
    required this.shortBadge,
    required this.isOpening,
    required this.fromNewAnime,
    required this.audioUrls,
  });
}

/// Builds a mini-playlist of AniSongDB theme songs (OP/ED) for Mankai Wrapped,
/// prioritizing newly released anime (`topNewAnime`) and falling back to `topAnime`.
class WrappedSoundtrackService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  final Map<int, List<Map<String, dynamic>>> _rawByAnilistId = {};

  /// Collects up to 10 deduplicated candidate anime entries in priority order.
  static List<(WrappedMediaEntry entry, bool isPrimaryNew)> _collectCandidates(
    WrappedSummary summary,
  ) {
    final bool isAllTime = summary.year == null;
    final firstList = isAllTime ? summary.topAnime : summary.topNewAnime;
    final secondList = isAllTime ? summary.topNewAnime : summary.topAnime;

    final List<(WrappedMediaEntry, bool)> result = [];
    final Set<int> seenIds = {};

    void addFrom(List<WrappedMediaEntry> source, bool isNewSource) {
      for (final entry in source) {
        if (result.length >= 10) return;
        if (seenIds.add(entry.mediaId)) {
          result.add((entry, isNewSource));
        }
      }
    }

    addFrom(firstList, !isAllTime);
    addFrom(secondList, isAllTime);
    return result;
  }

  /// Fetches and builds up to [maxTracks] playable tracks for [summary].
  /// Never throws — returns an empty list when offline or unavailable.
  Future<List<WrappedSoundtrackTrack>> fetchPlaylist(
    WrappedSummary summary, {
    required String titleLanguage,
    int maxTracks = 5,
  }) async {
    final candidates = _collectCandidates(summary);
    if (candidates.isEmpty) return const [];

    final missingIds = <int>[
      for (final (entry, _) in candidates)
        if (!_rawByAnilistId.containsKey(entry.mediaId)) entry.mediaId,
    ];

    if (missingIds.isNotEmpty) {
      try {
        final res = await _dio.post(
          'https://anisongdb.com/api/anilist_ids_request',
          data: {
            'anilist_ids': missingIds,
            'opening_filter': true,
            'ending_filter': true,
            'insert_filter': false,
            'ignore_duplicate': true,
          },
        );
        if (res.data is List) {
          for (final id in missingIds) {
            _rawByAnilistId.putIfAbsent(id, () => []);
          }
          for (final raw in res.data as List) {
            if (raw is! Map) continue;
            final item = Map<String, dynamic>.from(raw);
            final linked = item['linked_ids'];
            final anilistId = linked is Map ? (linked['anilist'] as num?)?.toInt() : null;
            if (anilistId != null) {
              _rawByAnilistId.putIfAbsent(anilistId, () => []).add(item);
            }
          }
        }
      } catch (_) {
        // Fall through and build from any already-cached IDs
      }
    }

    final List<Map<String, dynamic>> combinedRaw = [];
    for (final (entry, _) in candidates) {
      final cached = _rawByAnilistId[entry.mediaId];
      if (cached != null && cached.isNotEmpty) {
        combinedRaw.addAll(cached);
      }
    }
    if (combinedRaw.isEmpty) return const [];

    return buildPlaylistFromRaw(
      summary: summary,
      rawItems: combinedRaw,
      titleLanguage: titleLanguage,
      maxTracks: maxTracks,
    );
  }

  /// Pure playlist builder exposed for deterministic testing.
  @visibleForTesting
  static List<WrappedSoundtrackTrack> buildPlaylistFromRaw({
    required WrappedSummary summary,
    required List<dynamic> rawItems,
    String titleLanguage = 'ROMAJI',
    int maxTracks = 5,
  }) {
    if (maxTracks <= 0 || rawItems.isEmpty) return const [];

    final Map<int, List<Map<String, dynamic>>> byAnilistId = {};
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final linked = item['linked_ids'];
      final anilistId = linked is Map ? (linked['anilist'] as num?)?.toInt() : null;
      if (anilistId != null) {
        byAnilistId.putIfAbsent(anilistId, () => []).add(item);
      }
    }

    final bool isAllTime = summary.year == null;
    final List<WrappedMediaEntry> primarySource =
        isAllTime ? summary.topAnime : summary.topNewAnime;
    final Set<int> primaryIds = {for (final e in primarySource) e.mediaId};
    final List<WrappedMediaEntry> fallbackSource = [
      for (final e in (isAllTime ? summary.topNewAnime : summary.topAnime))
        if (!primaryIds.contains(e.mediaId)) e,
    ];
    final Set<int> newAnimeIds = {for (final e in summary.topNewAnime) e.mediaId};

    final Map<int, ({List<WrappedSoundtrackTrack> ops, List<WrappedSoundtrackTrack> eds})>
        parsedPool = {};

    void prepareEntry(WrappedMediaEntry entry) {
      if (parsedPool.containsKey(entry.mediaId)) return;
      final items = byAnilistId[entry.mediaId];
      if (items == null || items.isEmpty) {
        parsedPool[entry.mediaId] = (ops: const [], eds: const []);
        return;
      }
      final parsed = MediaDetailRepository.parseAndSortThemes(
        items,
        requireAnilistId: entry.mediaId,
      );
      final animeTitle = entry.preferredTitle(titleLanguage);
      final isNew = newAnimeIds.contains(entry.mediaId);

      WrappedSoundtrackTrack? toTrack(Map<String, dynamic> song, bool isOpening) {
        final urls = (song['audioUrls'] as List?)
                ?.whereType<String>()
                .where((u) => u.isNotEmpty)
                .toList() ??
            const <String>[];
        if (urls.isEmpty) return null;
        final badge = song['shortBadge'] as String? ?? (isOpening ? 'OP' : 'ED');
        final name = song['name'] as String? ?? 'Unknown Title';
        final artist = song['artist'] as String? ?? 'Unknown Artist';
        return WrappedSoundtrackTrack(
          trackId: 'wrapped:${entry.mediaId}:$badge:$name',
          mediaId: entry.mediaId,
          animeTitle: animeTitle,
          coverUrl: entry.coverUrl,
          songName: name,
          artist: artist,
          shortBadge: badge,
          isOpening: isOpening,
          fromNewAnime: isNew,
          audioUrls: urls,
        );
      }

      final ops = <WrappedSoundtrackTrack>[
        for (final s in parsed['openings'] ?? const <Map<String, dynamic>>[])
          ?toTrack(s, true),
      ];
      final eds = <WrappedSoundtrackTrack>[
        for (final s in parsed['endings'] ?? const <Map<String, dynamic>>[])
          ?toTrack(s, false),
      ];
      parsedPool[entry.mediaId] = (ops: ops, eds: eds);
    }

    for (final entry in primarySource) {
      prepareEntry(entry);
    }
    for (final entry in fallbackSource) {
      prepareEntry(entry);
    }

    final List<WrappedSoundtrackTrack> playlist = [];
    final Set<int> pickedAnimeIds = {};
    final Set<String> pickedTrackIds = {};

    void tryAdd(WrappedSoundtrackTrack track, {required bool onePerAnime}) {
      if (playlist.length >= maxTracks) return;
      if (onePerAnime && pickedAnimeIds.contains(track.mediaId)) return;
      if (!pickedTrackIds.add(track.trackId)) return;
      pickedAnimeIds.add(track.mediaId);
      playlist.add(track);
    }

    void pickFirstFrom(
      List<WrappedMediaEntry> source, {
      required bool openings,
    }) {
      for (final entry in source) {
        if (playlist.length >= maxTracks) return;
        final bucket = parsedPool[entry.mediaId];
        if (bucket == null) continue;
        final songs = openings ? bucket.ops : bucket.eds;
        if (songs.isNotEmpty) {
          tryAdd(songs.first, onePerAnime: true);
        }
      }
    }

    // Pass 1: maximize anime diversity (1 primary theme per anime)
    pickFirstFrom(primarySource, openings: true);
    pickFirstFrom(primarySource, openings: false);
    pickFirstFrom(fallbackSource, openings: true);
    pickFirstFrom(fallbackSource, openings: false);

    // Pass 2: top up remaining slots with extra OPs then EDs if fewer than maxTracks
    void fillExtraFrom(List<WrappedMediaEntry> source, {required bool openings}) {
      for (final entry in source) {
        if (playlist.length >= maxTracks) return;
        final bucket = parsedPool[entry.mediaId];
        if (bucket == null) continue;
        final songs = openings ? bucket.ops : bucket.eds;
        for (final track in songs) {
          if (playlist.length >= maxTracks) return;
          tryAdd(track, onePerAnime: false);
        }
      }
    }

    fillExtraFrom(primarySource, openings: true);
    fillExtraFrom(primarySource, openings: false);
    fillExtraFrom(fallbackSource, openings: true);
    fillExtraFrom(fallbackSource, openings: false);

    return playlist;
  }
}
