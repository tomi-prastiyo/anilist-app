import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../../settings/data/local_backup_service.dart';
import '../domain/oath_model.dart';

final oathControllerProvider = StateNotifierProvider<OathController, OathState>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return OathController(storage);
});

/// Summarizes unique completed entries, repeat counts, and total completions
/// across the signed-in user's standard Anime & Manga lists.
final oathAniListSummaryProvider =
    Provider<({int uniqueCompleted, int totalRepeats, int effectiveTotal})>(
        (ref) {
  final animeGroups = ref.watch(animeListControllerProvider).valueOrNull;
  final mangaGroups = ref.watch(mangaListControllerProvider).valueOrNull;
  return OathState.summarizeAniListCompletions(animeGroups, mangaGroups);
});

/// Total effective completions (unique COMPLETED/REPEATING + repeats) from
/// the user's AniList collections.
final oathCompletedMediaCountProvider = Provider<int>((ref) {
  return ref.watch(oathAniListSummaryProvider).effectiveTotal;
});

/// Whether either the user's Anime or Manga list is still loading.
final oathCompletedMediaLoadingProvider = Provider<bool>((ref) {
  final animeLoading = ref.watch(animeListControllerProvider).isLoading;
  final mangaLoading = ref.watch(mangaListControllerProvider).isLoading;
  return animeLoading || mangaLoading;
});

/// Persists and manages local Mankai Character Oaths.
class OathController extends StateNotifier<OathState> {
  final LocalStorageService _storage;

  OathController(this._storage) : super(_loadInitial(_storage));

  static OathState _loadInitial(LocalStorageService storage) {
    final savedPrimary = storage.getInt(LocalStorageService.keyOathPrimaryId);
    final raw = storage.getString(LocalStorageService.keyCharacterOaths);
    final parsed = <CharacterOath>[];

    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final oath = CharacterOath.fromJson(Map<String, dynamic>.from(item));
              if (oath != null) {
                parsed.add(oath);
              }
            }
          }
        }
      } catch (_) {
        // Ignore corrupt stored JSON gracefully
      }
    }

    int? validPrimary;
    if (parsed.isNotEmpty) {
      if (savedPrimary != null && parsed.any((o) => o.characterId == savedPrimary)) {
        validPrimary = savedPrimary;
      } else {
        validPrimary = parsed.first.characterId;
      }
    }

    return OathState(
      oaths: parsed,
      primaryCharacterId: validPrimary,
    );
  }

  Future<void> _persist(OathState next) async {
    state = next;
    final payload = jsonEncode(next.oaths.map((o) => o.toJson()).toList());
    await _storage.setString(LocalStorageService.keyCharacterOaths, payload);
    if (next.primaryCharacterId != null) {
      await _storage.setInt(
        LocalStorageService.keyOathPrimaryId,
        next.primaryCharacterId!,
      );
    } else {
      await _storage.remove(LocalStorageService.keyOathPrimaryId);
    }
  }

  Future<void> marry(CharacterOath oath, {bool makePrimary = false}) async {
    final cleanVow = CharacterOath.sanitizeVow(oath.vowMessage);
    final sanitizedOath = oath.copyWith(
      vowMessage: cleanVow.isNotEmpty ? cleanVow : 'In full bloom, forever yours.',
    );
    final nextList = List<CharacterOath>.from(state.oaths);
    final idx =
        nextList.indexWhere((o) => o.characterId == sanitizedOath.characterId);
    if (idx >= 0) {
      nextList[idx] = sanitizedOath;
    } else {
      nextList.insert(0, sanitizedOath);
    }
    final nextPrimary =
        (makePrimary || state.primaryCharacterId == null || nextList.length == 1)
            ? sanitizedOath.characterId
            : state.primaryCharacterId;
    await _persist(
      state.copyWith(oaths: nextList, primaryCharacterId: nextPrimary),
    );
  }

  Future<void> updateOath(
    int characterId, {
    OathCertificateStyle? certificateStyle,
    OathRingStyle? ringStyle,
    String? vowMessage,
    String? partnerNickname,
  }) async {
    final idx = state.oaths.indexWhere((o) => o.characterId == characterId);
    if (idx < 0) return;

    final nextList = List<CharacterOath>.from(state.oaths);
    final current = nextList[idx];
    final cleanVow = vowMessage == null ? '' : CharacterOath.sanitizeVow(vowMessage);
    nextList[idx] = current.copyWith(
      certificateStyle: certificateStyle,
      ringStyle: ringStyle,
      vowMessage: cleanVow.isNotEmpty ? cleanVow : null,
      partnerNickname: partnerNickname?.trim(),
    );
    await _persist(state.copyWith(oaths: nextList));
  }

  Future<void> setPrimary(int characterId) async {
    if (!state.isMarriedTo(characterId)) return;
    await _persist(state.copyWith(primaryCharacterId: characterId));
  }

  Future<void> dissolveOath(int characterId) async {
    final nextList =
        state.oaths.where((o) => o.characterId != characterId).toList();
    int? nextPrimary = state.primaryCharacterId;
    if (nextPrimary == characterId) {
      nextPrimary = nextList.isNotEmpty ? nextList.first.characterId : null;
    }
    await _persist(
      OathState(
        oaths: nextList,
        primaryCharacterId: nextPrimary,
      ),
    );
  }

  /// Restores Oaths from a local backup in either Merge or Replace mode.
  Future<({int totalCount, int addedCount})> restoreOaths({
    required List<CharacterOath> oaths,
    int? primaryCharacterId,
    required bool replaceExisting,
  }) async {
    final result = LocalBackupService.mergeOaths(
      existing: state.oaths,
      existingPrimaryId: state.primaryCharacterId,
      incoming: oaths,
      incomingPrimaryId: primaryCharacterId,
      replaceExisting: replaceExisting,
    );
    await _persist(
      OathState(
        oaths: result.oaths,
        primaryCharacterId: result.primaryCharacterId,
      ),
    );
    return (totalCount: result.oaths.length, addedCount: result.addedCount);
  }
}
