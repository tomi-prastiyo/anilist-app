import 'package:flutter/foundation.dart';

import 'mal_models.dart';
import 'mal_sync_mapper.dart';

enum MalDiffKind {
  conflict,
  anilistOnly,
  malOnlyImportable,
  malOnlyExclusive,
}

@immutable
class MalSyncDiffItem {
  final MalDiffKind kind;
  final int malId;
  final bool isManga;
  final String title;
  final String? coverUrl;
  final int? anilistMediaId;
  final Map<String, dynamic>? anilistEntry;
  final MalListEntry? malEntry;
  final Map<String, dynamic>? resolvedAniListMedia;
  final List<String> diffReasons;

  const MalSyncDiffItem({
    required this.kind,
    required this.malId,
    required this.isManga,
    required this.title,
    this.coverUrl,
    this.anilistMediaId,
    this.anilistEntry,
    this.malEntry,
    this.resolvedAniListMedia,
    this.diffReasons = const [],
  });
}

@immutable
class MalSyncDiffReport {
  final List<MalSyncDiffItem> conflicts;
  final List<MalSyncDiffItem> anilistOnly;
  final List<MalSyncDiffItem> malOnlyImportable;
  final List<MalSyncDiffItem> malOnlyExclusive;
  final int inSyncCount;
  final int skippedNoMalIdCount;

  const MalSyncDiffReport({
    this.conflicts = const [],
    this.anilistOnly = const [],
    this.malOnlyImportable = const [],
    this.malOnlyExclusive = const [],
    this.inSyncCount = 0,
    this.skippedNoMalIdCount = 0,
  });

  int get totalDifferences =>
      conflicts.length +
      anilistOnly.length +
      malOnlyImportable.length +
      malOnlyExclusive.length;
}

/// Computes a deterministic diff between AniList (primary) and MyAnimeList.
class MalSyncDiffEngine {
  MalSyncDiffEngine._();

  static String _pickAniListTitle(Map<String, dynamic>? media) {
    final titleMap = media?['title'] is Map ? media!['title'] as Map : null;
    for (final key in const ['userPreferred', 'romaji', 'english', 'native']) {
      final v = (titleMap?[key] as String?)?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return 'Unknown Title';
  }

  static String? _pickAniListCover(Map<String, dynamic>? media) {
    final cover = media?['coverImage'] is Map ? media!['coverImage'] as Map : null;
    for (final key in const ['large', 'medium', 'extraLarge']) {
      final v = (cover?[key] as String?)?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  static String _formatAniStatusLabel(String? status, {required bool isManga}) {
    switch (status?.trim().toUpperCase()) {
      case 'CURRENT':
        return isManga ? 'Reading' : 'Watching';
      case 'REPEATING':
        return isManga ? 'Rereading' : 'Rewatching';
      case 'COMPLETED':
        return 'Completed';
      case 'PAUSED':
        return 'On Hold';
      case 'DROPPED':
        return 'Dropped';
      case 'PLANNING':
        return isManga ? 'Plan to Read' : 'Plan to Watch';
      default:
        return status ?? '-';
    }
  }

  /// Builds a [MalSyncDiffReport] comparing AniList [anilistGroups] with
  /// [malEntries]. Custom AniList list duplicates are merged by `media.id`
  /// (preferring standard non-custom list entries).
  static MalSyncDiffReport compute({
    required List<Map<String, dynamic>> anilistGroups,
    required List<MalListEntry> malEntries,
    required bool isManga,
    String scoreFormat = 'POINT_100',
    bool compareScores = true,
    bool compareProgress = true,
    Map<int, Map<String, dynamic>> resolvedAniListByMalId = const {},
  }) {
    final dedupAniByMediaId = <int, ({Map<String, dynamic> entry, bool isCustom})>{};

    for (final group in anilistGroups) {
      final isCustom = group['isCustomList'] == true;
      final groupStatus = group['status'] as String?;
      final entries = (group['entries'] as List?) ?? const [];
      for (final raw in entries) {
        if (raw is! Map) continue;
        final entry = Map<String, dynamic>.from(raw);
        if ((entry['status'] as String?) == null && groupStatus != null) {
          entry['status'] = groupStatus;
        }
        final media = entry['media'] is Map ? entry['media'] as Map : null;
        final mediaId = (media?['id'] as num?)?.toInt();
        if (mediaId == null || mediaId <= 0) continue;

        final existing = dedupAniByMediaId[mediaId];
        if (existing == null || (existing.isCustom && !isCustom)) {
          dedupAniByMediaId[mediaId] = (entry: entry, isCustom: isCustom);
        }
      }
    }

    int skippedNoMalId = 0;
    final aniByMalId = <int, Map<String, dynamic>>{};

    for (final record in dedupAniByMediaId.values) {
      final media = record.entry['media'] is Map
          ? Map<String, dynamic>.from(record.entry['media'] as Map)
          : null;
      final idMal = (media?['idMal'] as num?)?.toInt();
      if (idMal == null || idMal <= 0) {
        skippedNoMalId++;
        continue;
      }
      aniByMalId.putIfAbsent(idMal, () => record.entry);
    }

    final malById = <int, MalListEntry>{};
    for (final item in malEntries) {
      if (item.malId > 0) {
        malById[item.malId] = item;
      }
    }

    final conflicts = <MalSyncDiffItem>[];
    final anilistOnly = <MalSyncDiffItem>[];
    final malOnlyImportable = <MalSyncDiffItem>[];
    final malOnlyExclusive = <MalSyncDiffItem>[];
    int inSyncCount = 0;

    for (final aniEntry in aniByMalId.entries) {
      final malId = aniEntry.key;
      final raw = aniEntry.value;
      final media = raw['media'] is Map
          ? Map<String, dynamic>.from(raw['media'] as Map)
          : const <String, dynamic>{};
      final aniMediaId = (media['id'] as num?)?.toInt();
      final title = _pickAniListTitle(media);
      final coverUrl = _pickAniListCover(media);
      final malEntry = malById[malId];

      if (malEntry == null) {
        anilistOnly.add(
          MalSyncDiffItem(
            kind: MalDiffKind.anilistOnly,
            malId: malId,
            isManga: isManga,
            title: title,
            coverUrl: coverUrl,
            anilistMediaId: aniMediaId,
            anilistEntry: raw,
          ),
        );
        continue;
      }

      final reasons = <String>[];

      final aniStatusRaw = (raw['status'] as String?)?.trim().toUpperCase() ?? 'PLANNING';
      final malCanonicalStatus = MalSyncMapper.mapMalStatusToAniList(
        malEntry.listStatus,
        isRepeating: malEntry.isRepeating,
      );
      if (aniStatusRaw != malCanonicalStatus) {
        reasons.add(
          'Status: ${_formatAniStatusLabel(aniStatusRaw, isManga: isManga)} vs '
          '${MalSyncMapper.formatMalStatusLabel(malEntry.listStatus, isManga: isManga, isRepeating: malEntry.isRepeating)}',
        );
      }

      final bothCompleted =
          aniStatusRaw == 'COMPLETED' && malCanonicalStatus == 'COMPLETED';
      if (compareProgress && !bothCompleted) {
        final aniProg = (raw['progress'] as num?)?.toInt() ?? 0;
        if (aniProg != malEntry.progress) {
          final unit = isManga ? 'Ch' : 'Ep';
          reasons.add('$unit: $aniProg vs ${malEntry.progress}');
        }

        if (isManga) {
          final aniVols = (raw['progressVolumes'] as num?)?.toInt() ?? 0;
          if (aniVols != malEntry.progressVolumes) {
            reasons.add('Vol: $aniVols vs ${malEntry.progressVolumes}');
          }
        }
      }

      if (compareScores) {
        final aniRawScore = (raw['score'] as num?)?.toDouble() ?? 0.0;
        final aniScoreAsMal = MalSyncMapper.convertAniListScoreToMal(
          aniRawScore,
          scoreFormat: scoreFormat,
        );
        if (aniScoreAsMal != malEntry.score) {
          reasons.add('Score: $aniScoreAsMal vs ${malEntry.score}');
        }
      }

      if (reasons.isEmpty) {
        inSyncCount++;
      } else {
        conflicts.add(
          MalSyncDiffItem(
            kind: MalDiffKind.conflict,
            malId: malId,
            isManga: isManga,
            title: title,
            coverUrl: coverUrl ?? malEntry.pictureUrl,
            anilistMediaId: aniMediaId,
            anilistEntry: raw,
            malEntry: malEntry,
            diffReasons: reasons,
          ),
        );
      }
    }

    for (final malEntry in malEntries) {
      if (malEntry.malId <= 0 || aniByMalId.containsKey(malEntry.malId)) {
        continue;
      }
      final resolved = resolvedAniListByMalId[malEntry.malId];
      if (resolved != null) {
        final resolvedId = (resolved['id'] as num?)?.toInt();
        malOnlyImportable.add(
          MalSyncDiffItem(
            kind: MalDiffKind.malOnlyImportable,
            malId: malEntry.malId,
            isManga: isManga,
            title: malEntry.title,
            coverUrl: malEntry.pictureUrl ?? _pickAniListCover(resolved),
            anilistMediaId: resolvedId,
            malEntry: malEntry,
            resolvedAniListMedia: resolved,
          ),
        );
      } else {
        malOnlyExclusive.add(
          MalSyncDiffItem(
            kind: MalDiffKind.malOnlyExclusive,
            malId: malEntry.malId,
            isManga: isManga,
            title: malEntry.title,
            coverUrl: malEntry.pictureUrl,
            malEntry: malEntry,
          ),
        );
      }
    }

    return MalSyncDiffReport(
      conflicts: conflicts,
      anilistOnly: anilistOnly,
      malOnlyImportable: malOnlyImportable,
      malOnlyExclusive: malOnlyExclusive,
      inSyncCount: inSyncCount,
      skippedNoMalIdCount: skippedNoMalId,
    );
  }
}
