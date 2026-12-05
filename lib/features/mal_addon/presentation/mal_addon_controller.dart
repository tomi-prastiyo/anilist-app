import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/mal_api_client.dart';
import '../data/mal_sync_mapper.dart';
import '../data/mal_sync_queue.dart';

final malAddonControllerProvider =
    StateNotifierProvider<MalAddonController, MalAddonState>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final secureStorage = ref.watch(secureStorageServiceProvider);
  final apiClient = ref.watch(malApiClientProvider);
  return MalAddonController(storage, secureStorage, apiClient);
});

@immutable
class MalAddonState {
  final bool enabled;
  final bool autoSyncEnabled;
  final bool syncScoresEnabled;
  final bool isConnected;
  final bool isAuthenticating;
  final bool isSyncingQueue;
  final String? username;
  final String? avatarUrl;
  final int? lastSyncAtEpochSec;
  final String? lastSyncSummary;
  final List<MalSyncTask> pendingQueue;

  const MalAddonState({
    this.enabled = false,
    this.autoSyncEnabled = true,
    this.syncScoresEnabled = true,
    this.isConnected = false,
    this.isAuthenticating = false,
    this.isSyncingQueue = false,
    this.username,
    this.avatarUrl,
    this.lastSyncAtEpochSec,
    this.lastSyncSummary,
    this.pendingQueue = const [],
  });

  MalAddonState copyWith({
    bool? enabled,
    bool? autoSyncEnabled,
    bool? syncScoresEnabled,
    bool? isConnected,
    bool? isAuthenticating,
    bool? isSyncingQueue,
    String? username,
    bool clearUsername = false,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    int? lastSyncAtEpochSec,
    bool clearLastSyncAt = false,
    String? lastSyncSummary,
    bool clearLastSyncSummary = false,
    List<MalSyncTask>? pendingQueue,
  }) {
    return MalAddonState(
      enabled: enabled ?? this.enabled,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      syncScoresEnabled: syncScoresEnabled ?? this.syncScoresEnabled,
      isConnected: isConnected ?? this.isConnected,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      isSyncingQueue: isSyncingQueue ?? this.isSyncingQueue,
      username: clearUsername ? null : (username ?? this.username),
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      lastSyncAtEpochSec: clearLastSyncAt
          ? null
          : (lastSyncAtEpochSec ?? this.lastSyncAtEpochSec),
      lastSyncSummary: clearLastSyncSummary
          ? null
          : (lastSyncSummary ?? this.lastSyncSummary),
      pendingQueue: pendingQueue ?? this.pendingQueue,
    );
  }

  /// Short status pill label rendered inside `SettingsScreen`.
  String get settingsBadgeText {
    if (!enabled) return 'Off';
    if (!isConnected) return 'Connect';
    if (pendingQueue.isNotEmpty) return '${pendingQueue.length} pending';
    return username != null && username!.isNotEmpty ? '@$username' : 'Active';
  }
}

/// Manages opt-in MyAnimeList add-on state, OAuth2 PKCE tokens, and
/// non-blocking `AniList -> MAL` mirror updates + offline retry queue.
class MalAddonController extends StateNotifier<MalAddonState> {
  final LocalStorageService _storage;
  final SecureStorageService _secureStorage;
  final MalApiClient _apiClient;

  MalAddonController(
    this._storage,
    this._secureStorage,
    this._apiClient, {
    bool hydrateToken = true,
  }) : super(_loadInitial(_storage)) {
    if (hydrateToken) {
      Future.microtask(_verifySecureToken);
    }
  }

  static MalAddonState _loadInitial(LocalStorageService storage) {
    final enabled = storage.getBool(
      LocalStorageService.keyMalAddonEnabled,
      defaultValue: false,
    );
    final autoSync = storage.getBool(
      LocalStorageService.keyMalAutoSync,
      defaultValue: true,
    );
    final syncScores = storage.getBool(
      LocalStorageService.keyMalSyncScores,
      defaultValue: true,
    );
    final username = storage.getString(LocalStorageService.keyMalUsername);
    final avatarUrl = storage.getString(LocalStorageService.keyMalAvatarUrl);
    final lastSyncAt = storage.getInt(LocalStorageService.keyMalLastSyncAt);
    final lastSummary =
        storage.getString(LocalStorageService.keyMalLastSyncSummary);
    final queue = MalSyncQueueStore.decode(
      storage.getString(LocalStorageService.keyMalPendingQueue),
    );

    return MalAddonState(
      enabled: enabled,
      autoSyncEnabled: autoSync,
      syncScoresEnabled: syncScores,
      isConnected: username != null && username.isNotEmpty,
      username: username,
      avatarUrl: avatarUrl,
      lastSyncAtEpochSec: lastSyncAt,
      lastSyncSummary: lastSummary,
      pendingQueue: queue,
    );
  }

  Future<void> _verifySecureToken() async {
    try {
      final token = await _secureStorage.getMalAccessToken();
      final hasToken = token != null && token.isNotEmpty;
      if (!mounted) return;
      if (state.isConnected != hasToken && !hasToken) {
        await _storage.remove(LocalStorageService.keyMalUsername);
        await _storage.remove(LocalStorageService.keyMalAvatarUrl);
        if (!mounted) return;
        state = state.copyWith(
          isConnected: false,
          clearUsername: true,
          clearAvatarUrl: true,
        );
      } else if (hasToken && !state.isConnected) {
        state = state.copyWith(isConnected: true);
      }
    } catch (_) {
      // Ignore secure storage init errors in unit/widget tests
    }
  }

  Future<void> setEnabled(bool value) async {
    await _storage.setBool(LocalStorageService.keyMalAddonEnabled, value);
    state = state.copyWith(enabled: value);
  }

  Future<void> setAutoSyncEnabled(bool value) async {
    await _storage.setBool(LocalStorageService.keyMalAutoSync, value);
    state = state.copyWith(autoSyncEnabled: value);
  }

  Future<void> setSyncScoresEnabled(bool value) async {
    await _storage.setBool(LocalStorageService.keyMalSyncScores, value);
    state = state.copyWith(syncScoresEnabled: value);
  }

  /// Exchanges an OAuth2 authorization code (`plain` PKCE) for MAL tokens and
  /// loads the authenticated MAL user profile. Returns `null` on success or an
  /// error message string on failure.
  Future<String?> completeOAuthLogin({
    required String code,
    required String codeVerifier,
  }) async {
    state = state.copyWith(isAuthenticating: true);
    try {
      await _apiClient.exchangeCodeForTokens(
        code: code,
        codeVerifier: codeVerifier,
      );
      final user = await _apiClient.fetchCurrentUser();
      await _storage.setBool(LocalStorageService.keyMalAddonEnabled, true);
      await _storage.setString(LocalStorageService.keyMalUsername, user.name);
      if (user.picture != null) {
        await _storage.setString(
          LocalStorageService.keyMalAvatarUrl,
          user.picture!,
        );
      } else {
        await _storage.remove(LocalStorageService.keyMalAvatarUrl);
      }
      const summary = 'Connected to MyAnimeList';
      await _storage.setString(
        LocalStorageService.keyMalLastSyncSummary,
        summary,
      );
      state = state.copyWith(
        enabled: true,
        isConnected: true,
        isAuthenticating: false,
        username: user.name,
        avatarUrl: user.picture,
        clearAvatarUrl: user.picture == null,
        lastSyncSummary: summary,
      );
      return null;
    } catch (e) {
      await _secureStorage.clearMalTokens();
      state = state.copyWith(isAuthenticating: false);
      return '$e';
    }
  }

  Future<void> disconnect() async {
    await _secureStorage.clearMalTokens();
    await _storage.remove(LocalStorageService.keyMalUsername);
    await _storage.remove(LocalStorageService.keyMalAvatarUrl);
    await _storage.remove(LocalStorageService.keyMalLastSyncAt);
    await _storage.remove(LocalStorageService.keyMalLastSyncSummary);
    await _storage.remove(LocalStorageService.keyMalPendingQueue);
    state = state.copyWith(
      isConnected: false,
      clearUsername: true,
      clearAvatarUrl: true,
      clearLastSyncAt: true,
      clearLastSyncSummary: true,
      pendingQueue: const [],
    );
  }

  Future<void> _persistQueue(List<MalSyncTask> queue) async {
    await _storage.setString(
      LocalStorageService.keyMalPendingQueue,
      MalSyncQueueStore.encode(queue),
    );
  }

  Future<void> _recordSyncSuccess(
    String mediaType,
    int malId,
    String summary,
  ) async {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final nextQueue = MalSyncQueueStore.removeTask(
      state.pendingQueue,
      mediaType: mediaType,
      malId: malId,
    );
    await _persistQueue(nextQueue);
    await _storage.setInt(LocalStorageService.keyMalLastSyncAt, nowSec);
    await _storage.setString(
      LocalStorageService.keyMalLastSyncSummary,
      summary,
    );
    if (!mounted) return;
    state = state.copyWith(
      lastSyncAtEpochSec: nowSec,
      lastSyncSummary: summary,
      pendingQueue: nextQueue,
    );
  }

  Future<void> _enqueueTask(MalSyncTask task) async {
    final nextQueue = MalSyncQueueStore.upsertTask(state.pendingQueue, task);
    final summary =
        'Queued ${task.title ?? '#${task.malId}'} (${nextQueue.length} pending)';
    await _persistQueue(nextQueue);
    await _storage.setString(
      LocalStorageService.keyMalLastSyncSummary,
      summary,
    );
    if (!mounted) return;
    state = state.copyWith(
      pendingQueue: nextQueue,
      lastSyncSummary: summary,
    );
  }

  /// Mirrors an AniList entry save to MyAnimeList without blocking or throwing.
  Future<void> mirrorEntrySaved({
    required String mediaType,
    required int? malId,
    String? title,
    String? status,
    int? progress,
    int? progressVolumes,
    double? rawScore,
    String scoreFormat = 'POINT_100',
    int? repeat,
    Map<String, dynamic>? startedAt,
    Map<String, dynamic>? completedAt,
    String? notes,
  }) async {
    if (!state.enabled || !state.isConnected || !state.autoSyncEnabled) return;

    final upperType = mediaType.toUpperCase();
    final isManga = upperType == 'MANGA';
    final displayTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : '${isManga ? 'Manga' : 'Anime'} #${malId ?? '?'}';

    if (malId == null || malId <= 0) {
      final skippedSummary = 'Skipped "$displayTitle" (not on MAL)';
      await _storage.setString(
        LocalStorageService.keyMalLastSyncSummary,
        skippedSummary,
      );
      if (mounted) {
        state = state.copyWith(lastSyncSummary: skippedSummary);
      }
      return;
    }

    final int? malScore = state.syncScoresEnabled && rawScore != null
        ? MalSyncMapper.convertAniListScoreToMal(
            rawScore,
            scoreFormat: scoreFormat,
          )
        : null;

    final fields = MalSyncMapper.buildMalPatchBody(
      isManga: isManga,
      status: status,
      progress: progress,
      progressVolumes: progressVolumes,
      malScore: malScore,
      repeat: repeat,
      startedAt: startedAt,
      completedAt: completedAt,
      notes: notes,
    );
    if (fields.isEmpty) return;

    try {
      await _apiClient.updateMediaListStatus(
        isManga: isManga,
        malId: malId,
        fields: fields,
      );
      await _recordSyncSuccess(
        upperType,
        malId,
        'Synced "$displayTitle" to MAL',
      );
    } catch (e) {
      await _enqueueTask(
        MalSyncTask(
          action: 'upsert',
          mediaType: upperType,
          malId: malId,
          title: displayTitle,
          fields: fields,
          enqueuedAtEpochSec: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          lastError: '$e',
        ),
      );
    }
  }

  /// Mirrors an AniList entry deletion to MyAnimeList without blocking or throwing.
  Future<void> mirrorEntryDeleted({
    required String mediaType,
    required int? malId,
    String? title,
  }) async {
    if (!state.enabled || !state.isConnected || !state.autoSyncEnabled) return;

    final upperType = mediaType.toUpperCase();
    final isManga = upperType == 'MANGA';
    final displayTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : '${isManga ? 'Manga' : 'Anime'} #${malId ?? '?'}';

    if (malId == null || malId <= 0) return;

    try {
      await _apiClient.deleteMediaListStatus(isManga: isManga, malId: malId);
      await _recordSyncSuccess(
        upperType,
        malId,
        'Removed "$displayTitle" on MAL',
      );
    } catch (e) {
      await _enqueueTask(
        MalSyncTask(
          action: 'delete',
          mediaType: upperType,
          malId: malId,
          title: displayTitle,
          enqueuedAtEpochSec: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          lastError: '$e',
        ),
      );
    }
  }

  /// Retries all queued MAL updates sequentially with gentle spacing.
  Future<({int synced, int failed})> retryPendingQueue({
    Duration spacing = const Duration(milliseconds: 350),
  }) async {
    if (!state.enabled ||
        !state.isConnected ||
        state.isSyncingQueue ||
        state.pendingQueue.isEmpty) {
      return (synced: 0, failed: 0);
    }

    state = state.copyWith(isSyncingQueue: true);
    var remaining = List<MalSyncTask>.from(state.pendingQueue);
    int synced = 0;
    int failed = 0;

    for (var i = 0; i < state.pendingQueue.length; i++) {
      final task = state.pendingQueue[i];
      if (i > 0 && spacing > Duration.zero) {
        await Future.delayed(spacing);
      }
      try {
        if (task.isDelete) {
          await _apiClient.deleteMediaListStatus(
            isManga: task.isManga,
            malId: task.malId,
          );
        } else {
          await _apiClient.updateMediaListStatus(
            isManga: task.isManga,
            malId: task.malId,
            fields: task.fields,
          );
        }
        remaining = MalSyncQueueStore.removeTask(
          remaining,
          mediaType: task.mediaType,
          malId: task.malId,
        );
        synced++;
      } catch (e) {
        failed++;
        remaining = MalSyncQueueStore.upsertTask(
          remaining,
          task.copyWith(lastError: '$e'),
        );
      }
    }

    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final summary = failed == 0
        ? 'Flushed $synced queued update${synced == 1 ? '' : 's'} to MAL'
        : 'Synced $synced, $failed still pending on MAL';
    await _persistQueue(remaining);
    if (synced > 0) {
      await _storage.setInt(LocalStorageService.keyMalLastSyncAt, nowSec);
    }
    await _storage.setString(
      LocalStorageService.keyMalLastSyncSummary,
      summary,
    );

    if (mounted) {
      state = state.copyWith(
        isSyncingQueue: false,
        pendingQueue: remaining,
        lastSyncAtEpochSec: synced > 0 ? nowSec : state.lastSyncAtEpochSec,
        lastSyncSummary: summary,
      );
    }
    return (synced: synced, failed: failed);
  }

  Future<void> clearPendingQueue() async {
    await _storage.remove(LocalStorageService.keyMalPendingQueue);
    const summary = 'Pending MAL sync queue cleared';
    await _storage.setString(
      LocalStorageService.keyMalLastSyncSummary,
      summary,
    );
    state = state.copyWith(
      pendingQueue: const [],
      lastSyncSummary: summary,
    );
  }
}
