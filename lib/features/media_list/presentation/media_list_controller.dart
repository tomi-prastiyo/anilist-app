import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/media_progress_util.dart';
import '../../../core/utils/media_status_util.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../mal_addon/presentation/mal_addon_controller.dart';
import '../data/media_list_cache_service.dart';
import '../data/media_list_repository.dart';

class MediaListCacheMeta {
  final bool isOfflineStale;
  final int? cachedAtEpochSec;

  const MediaListCacheMeta({
    this.isOfflineStale = false,
    this.cachedAtEpochSec,
  });
}

final mediaListCacheMetaProvider =
    StateProvider.family<MediaListCacheMeta, String>(
  (ref, type) => const MediaListCacheMeta(),
);

void Function(Map<String, dynamic> payload) _buildMalMirrorHook(
  Ref ref, {
  required String mediaType,
  required String scoreFormat,
}) {
  return (payload) {
    try {
      final controller = ref.read(malAddonControllerProvider.notifier);
      unawaited(
        controller.mirrorEntrySaved(
          mediaType: mediaType,
          malId: payload['malId'] as int?,
          title: payload['title'] as String?,
          status: payload['status'] as String?,
          progress: payload['progress'] as int?,
          progressVolumes: payload['progressVolumes'] as int?,
          rawScore: (payload['score'] as num?)?.toDouble(),
          scoreFormat: scoreFormat,
          repeat: payload['repeat'] as int?,
          startedAt: payload['startedAt'] as Map<String, dynamic>?,
          completedAt: payload['completedAt'] as Map<String, dynamic>?,
        ),
      );
    } catch (_) {
      // Never block or fail AniList updates if MAL provider is unavailable.
    }
  };
}

final animeListControllerProvider =
    StateNotifierProvider<MediaListController, AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final repo = ref.watch(mediaListRepositoryProvider);
  final cacheService = ref.watch(mediaListCacheServiceProvider);
  final auth = ref.watch(authControllerProvider);
  final userId = auth is Authenticated ? auth.user.id : null;
  final scoreFormat =
      auth is Authenticated ? auth.user.scoreFormat : 'POINT_100';
  return MediaListController(
    repo,
    userId,
    'ANIME',
    cacheService: cacheService,
    onCacheMetaChanged: (meta) {
      ref.read(mediaListCacheMetaProvider('ANIME').notifier).state = meta;
    },
    onEntryMirrored: _buildMalMirrorHook(
      ref,
      mediaType: 'ANIME',
      scoreFormat: scoreFormat,
    ),
  );
});

final mangaListControllerProvider =
    StateNotifierProvider<MediaListController, AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final repo = ref.watch(mediaListRepositoryProvider);
  final cacheService = ref.watch(mediaListCacheServiceProvider);
  final auth = ref.watch(authControllerProvider);
  final userId = auth is Authenticated ? auth.user.id : null;
  final scoreFormat =
      auth is Authenticated ? auth.user.scoreFormat : 'POINT_100';
  return MediaListController(
    repo,
    userId,
    'MANGA',
    cacheService: cacheService,
    onCacheMetaChanged: (meta) {
      ref.read(mediaListCacheMetaProvider('MANGA').notifier).state = meta;
    },
    onEntryMirrored: _buildMalMirrorHook(
      ref,
      mediaType: 'MANGA',
      scoreFormat: scoreFormat,
    ),
  );
});

class MediaListController extends StateNotifier<AsyncValue<List<Map<String, dynamic>>>> {
  final MediaListRepository _repo;
  final int? _userId;
  final String _type;
  final MediaListCacheService? _cacheService;
  final void Function(MediaListCacheMeta meta)? _onCacheMetaChanged;
  final void Function(Map<String, dynamic> payload)? _onEntryMirrored;
  int _loadOpId = 0;
  int? _lastCachedAtEpochSec;

  MediaListController(
    this._repo,
    this._userId,
    this._type, {
    MediaListCacheService? cacheService,
    void Function(MediaListCacheMeta meta)? onCacheMetaChanged,
    void Function(Map<String, dynamic> payload)? onEntryMirrored,
  })  : _cacheService = cacheService,
        _onCacheMetaChanged = onCacheMetaChanged,
        _onEntryMirrored = onEntryMirrored,
        super(const AsyncValue.loading()) {
    loadLists();
  }

  void _emitCacheMeta(MediaListCacheMeta meta) {
    final cb = _onCacheMetaChanged;
    if (cb == null) return;
    Future.microtask(() {
      if (mounted) cb(meta);
    });
  }

  Future<void> loadLists() async {
    final userId = _userId;
    if (userId == null) {
      _lastCachedAtEpochSec = null;
      _emitCacheMeta(const MediaListCacheMeta());
      state = const AsyncValue.data([]);
      return;
    }

    final opId = ++_loadOpId;
    if (!state.hasValue && _cacheService != null) {
      final cached = await _cacheService.read(userId: userId, type: _type);
      if (opId != _loadOpId || !mounted) return;
      if (cached != null) {
        _lastCachedAtEpochSec = cached.cachedAtEpochSec;
        state = AsyncValue.data(cached.lists);
        _emitCacheMeta(
          MediaListCacheMeta(
            isOfflineStale: false,
            cachedAtEpochSec: cached.cachedAtEpochSec,
          ),
        );
      } else {
        state = const AsyncValue.loading();
      }
    } else if (!state.hasValue) {
      state = const AsyncValue.loading();
    }

    try {
      final lists = await _repo.fetchUserMediaLists(userId: userId, type: _type);
      if (opId != _loadOpId || !mounted) return;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      _lastCachedAtEpochSec = nowSec;
      state = AsyncValue.data(lists);
      _emitCacheMeta(
        MediaListCacheMeta(
          isOfflineStale: false,
          cachedAtEpochSec: nowSec,
        ),
      );
      final cache = _cacheService;
      if (cache != null) {
        unawaited(
          cache.write(
            userId: userId,
            type: _type,
            lists: lists,
            cachedAtEpochSec: nowSec,
          ),
        );
      }
    } catch (e, st) {
      if (opId != _loadOpId || !mounted) return;
      if (state.hasValue) {
        // Keep stale cached list visible when offline or server fails.
        _emitCacheMeta(
          MediaListCacheMeta(
            isOfflineStale: true,
            cachedAtEpochSec: _lastCachedAtEpochSec,
          ),
        );
        return;
      }
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> _updateEntryOptimistically({
    required int entryId,
    required Map<String, dynamic> Function(Map<String, dynamic> entry) transform,
    required Future<void> Function() request,
    String? moveToStatus,
  }) async {
    final previousState = state;
    if (state.hasValue) {
      Map<String, dynamic>? movedEntry;
      final updatedLists = <Map<String, dynamic>>[];

      for (final group in state.value!) {
        final entries = (group['entries'] as List?)?.cast<Map<String, dynamic>>();
        if (entries == null) {
          updatedLists.add(group);
          continue;
        }

        final groupStatus = (group['status'] as String?)?.toUpperCase();
        var groupModified = false;
        final updatedEntries = <Map<String, dynamic>>[];

        for (final entry in entries) {
          if (entry['id'] != entryId) {
            updatedEntries.add(entry);
            continue;
          }
          groupModified = true;
          final transformed = transform(Map<String, dynamic>.from(entry));
          if (moveToStatus != null && groupStatus != moveToStatus.toUpperCase()) {
            movedEntry = transformed;
          } else {
            updatedEntries.add(transformed);
          }
        }

        if (groupModified) {
          updatedLists.add({
            ...group,
            'entries': updatedEntries,
          });
        } else {
          updatedLists.add(group);
        }
      }

      if (movedEntry != null && moveToStatus != null) {
        final targetUpper = moveToStatus.toUpperCase();
        var targetIndex = updatedLists.indexWhere(
          (g) => (g['status'] as String?)?.toUpperCase() == targetUpper,
        );
        if (targetIndex != -1) {
          final targetGroup = updatedLists[targetIndex];
          final existing = (targetGroup['entries'] as List?)?.cast<Map<String, dynamic>>() ?? [];
          updatedLists[targetIndex] = {
            ...targetGroup,
            'entries': [movedEntry, ...existing],
          };
        } else {
          updatedLists.add({
            'name': _defaultGroupName(targetUpper),
            'isCustomList': false,
            'status': targetUpper,
            'entries': [movedEntry],
          });
        }
      }

      state = AsyncValue.data(updatedLists);
    }

    try {
      await request();
      final cache = _cacheService;
      final userId = _userId;
      final currentLists = state.valueOrNull;
      if (cache != null && userId != null && currentLists != null) {
        final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        _lastCachedAtEpochSec = nowSec;
        unawaited(
          cache.write(
            userId: userId,
            type: _type,
            lists: currentLists,
            cachedAtEpochSec: nowSec,
          ),
        );
      }
    } catch (_) {
      state = previousState;
    }
  }

  String _defaultGroupName(String statusUpper) =>
      MediaStatusUtil.formatListStatusLabel(
        statusUpper,
        isManga: _type == 'MANGA',
      );

  Map<String, dynamic>? _findEntryById(int entryId) {
    final lists = state.valueOrNull;
    if (lists == null) return null;
    for (final group in lists) {
      final entries = (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final entry in entries) {
        if (entry['id'] == entryId) return entry;
      }
    }
    return null;
  }

  void _notifyMalMirror(
    Map<String, dynamic>? existing,
    Map<String, dynamic> fields,
  ) {
    final cb = _onEntryMirrored;
    if (cb == null) return;
    final media = existing?['media'] as Map<String, dynamic>?;
    final malId = (media?['idMal'] as num?)?.toInt();
    final title = (media?['title'] as Map?)?['userPreferred'] as String? ??
        (media?['title'] as Map?)?['romaji'] as String? ??
        (media?['title'] as Map?)?['english'] as String?;
    cb({
      'malId': malId,
      'title': title,
      ...fields,
    });
  }

  /// Increments progress by 1 with instant optimistic UI update.
  /// Handles start/finish date auto-fill, status promotion (`PLANNING -> CURRENT`),
  /// manga volume completion sync, and `REPEATING -> COMPLETED` repeat bumps.
  Future<void> incrementProgress({
    required int entryId,
    required int mediaId,
    required int currentProgress,
    int? maxEpisodesOrChapters,
    int? maxVolumes,
    String? currentStatus,
    int? currentRepeat,
  }) async {
    if (maxEpisodesOrChapters != null && currentProgress >= maxEpisodesOrChapters) return;

    final existing = _findEntryById(entryId);
    final prevStatus =
        (currentStatus ?? existing?['status'] as String?)?.toUpperCase() ?? 'CURRENT';
    final prevRepeat = currentRepeat ?? (existing?['repeat'] as int? ?? 0);
    final prevVolumes = existing?['progressVolumes'] as int? ?? 0;
    final resolvedMaxVolumes =
        maxVolumes ?? (existing?['media'] as Map<String, dynamic>?)?['volumes'] as int?;

    final res = MediaProgressUtil.resolveQuickIncrement(
      currentStatus: prevStatus,
      currentProgress: currentProgress,
      currentVolumes: prevVolumes,
      currentRepeat: prevRepeat,
      maxCount: maxEpisodesOrChapters,
      maxVolumes: resolvedMaxVolumes,
      existingStartedAt: existing?['startedAt'],
      existingCompletedAt: existing?['completedAt'],
      isManga: _type == 'MANGA',
    );
    final nowTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _updateEntryOptimistically(
      entryId: entryId,
      moveToStatus: res.statusChanged ? res.status : null,
      transform: (entry) {
        entry['progress'] = res.progress;
        entry['updatedAt'] = nowTimestamp;
        if (res.statusChanged) {
          entry['status'] = res.status;
        }
        if (res.repeatChanged) {
          entry['repeat'] = res.repeat;
        }
        if (res.volumesChanged) {
          entry['progressVolumes'] = res.progressVolumes;
        }
        if (res.startedAtChanged && res.startedAt != null) {
          entry['startedAt'] = res.startedAt;
        }
        if (res.completedAtChanged && res.completedAt != null) {
          entry['completedAt'] = res.completedAt;
        }
        return entry;
      },
      request: () async {
        await _repo.saveMediaListEntry(
          id: entryId,
          mediaId: mediaId,
          progress: res.progress,
          progressVolumes: res.volumesChanged ? res.progressVolumes : null,
          status: res.statusChanged ? res.status : null,
          repeat: res.repeatChanged ? res.repeat : null,
          startedAt: res.startedAtChanged ? res.startedAt : null,
          completedAt: res.completedAtChanged ? res.completedAt : null,
        );
        _notifyMalMirror(existing, {
          'progress': res.progress,
          if (res.volumesChanged) 'progressVolumes': res.progressVolumes,
          if (res.statusChanged) 'status': res.status,
          if (res.repeatChanged) 'repeat': res.repeat,
          if (res.startedAtChanged && res.startedAt != null)
            'startedAt': res.startedAt,
          if (res.completedAtChanged && res.completedAt != null)
            'completedAt': res.completedAt,
        });
      },
    );
  }

  /// Increments manga volume progress (`progressVolumes`) by 1 optimistically.
  Future<void> incrementVolume({
    required int entryId,
    required int mediaId,
    required int currentVolumes,
    int? maxVolumes,
  }) async {
    if (maxVolumes != null && currentVolumes >= maxVolumes) return;
    final existing = _findEntryById(entryId);
    final res = MediaProgressUtil.resolveQuickVolumeIncrement(
      currentStatus: existing?['status'] as String?,
      currentVolumes: currentVolumes,
      maxVolumes: maxVolumes,
      existingStartedAt: existing?['startedAt'],
    );
    if (res.progressVolumes == currentVolumes) return;

    final nowTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _updateEntryOptimistically(
      entryId: entryId,
      moveToStatus: res.statusChanged ? res.status : null,
      transform: (entry) {
        entry['progressVolumes'] = res.progressVolumes;
        entry['updatedAt'] = nowTimestamp;
        if (res.statusChanged) {
          entry['status'] = res.status;
        }
        if (res.startedAtChanged && res.startedAt != null) {
          entry['startedAt'] = res.startedAt;
        }
        return entry;
      },
      request: () async {
        await _repo.saveMediaListEntry(
          id: entryId,
          mediaId: mediaId,
          progressVolumes: res.progressVolumes,
          status: res.statusChanged ? res.status : null,
          startedAt: res.startedAtChanged ? res.startedAt : null,
        );
        _notifyMalMirror(existing, {
          'progressVolumes': res.progressVolumes,
          if (res.statusChanged) 'status': res.status,
          if (res.startedAtChanged && res.startedAt != null)
            'startedAt': res.startedAt,
        });
      },
    );
  }

  /// Updates personal score with instant optimistic UI update
  Future<void> updateScore({
    required int entryId,
    required int mediaId,
    required double score,
  }) async {
    final existing = _findEntryById(entryId);
    final nowTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _updateEntryOptimistically(
      entryId: entryId,
      transform: (entry) {
        entry['score'] = score;
        entry['updatedAt'] = nowTimestamp;
        return entry;
      },
      request: () async {
        await _repo.saveMediaListEntry(
          id: entryId,
          mediaId: mediaId,
          score: score,
        );
        _notifyMalMirror(existing, {'score': score});
      },
    );
  }
}
