import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final mediaListRepositoryProvider = Provider<MediaListRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MediaListRepository(apiClient);
});

class MediaListRepository {
  final ApiClient _apiClient;

  MediaListRepository(this._apiClient);

  static const int defaultPerChunk = 500;
  static const int maxChunks = 20;

  static const String mediaListCollectionQuery = r'''
    query MediaListCollectionQuery($userId: Int, $type: MediaType, $chunk: Int, $perChunk: Int) {
      MediaListCollection(userId: $userId, type: $type, chunk: $chunk, perChunk: $perChunk) {
        hasNextChunk
        lists {
          name
          isCustomList
          status
          entries {
            id
            status
            score
            progress
            progressVolumes
            repeat
            notes
            private
            customLists
            startedAt {
              year
              month
              day
            }
            completedAt {
              year
              month
              day
            }
            updatedAt
            media {
              id
              idMal
              title {
                romaji
                english
                native
                userPreferred
              }
              type
              format
              status
              episodes
              chapters
              volumes
              season
              seasonYear
              startDate {
                year
                month
                day
              }
              averageScore
              bannerImage
              coverImage {
                extraLarge
                large
                medium
              }
              nextAiringEpisode {
                airingAt
                episode
                timeUntilAiring
              }
            }
          }
        }
      }
    }
  ''';

  static const String saveMediaListEntryMutation = r'''
    mutation SaveMediaListEntry(
      $id: Int,
      $mediaId: Int,
      $status: MediaListStatus,
      $score: Float,
      $progress: Int,
      $progressVolumes: Int,
      $repeat: Int,
      $notes: String,
      $isPrivate: Boolean,
      $customLists: [String],
      $startedAt: FuzzyDateInput,
      $completedAt: FuzzyDateInput
    ) {
      SaveMediaListEntry(
        id: $id,
        mediaId: $mediaId,
        status: $status,
        score: $score,
        progress: $progress,
        progressVolumes: $progressVolumes,
        repeat: $repeat,
        notes: $notes,
        private: $isPrivate,
        customLists: $customLists,
        startedAt: $startedAt,
        completedAt: $completedAt
      ) {
        id
        status
        score
        progress
        progressVolumes
        repeat
        notes
        private
        customLists
        startedAt {
          year
          month
          day
        }
        completedAt {
          year
          month
          day
        }
        updatedAt
      }
    }
  ''';

  static const String deleteMediaListEntryMutation = r'''
    mutation DeleteMediaListEntry($id: Int) {
      DeleteMediaListEntry(id: $id) {
        deleted
      }
    }
  ''';

  static const String resolveMediaByMalIdsQuery = r'''
    query ResolveMediaByMalIds($malIds: [Int], $type: MediaType) {
      Page(page: 1, perPage: 50) {
        media(idMal_in: $malIds, type: $type) {
          id
          idMal
          title {
            romaji
            english
            userPreferred
          }
          coverImage {
            large
            medium
          }
          episodes
          chapters
          volumes
        }
      }
    }
  ''';

  /// Merges list groups returned across multiple `MediaListCollection` chunks,
  /// combining groups that share `(name, status, isCustomList)` and deduplicating entries.
  static List<Map<String, dynamic>> mergeMediaListChunks(
    List<List<Map<String, dynamic>>> chunkedLists,
  ) {
    final mergedByKey = <String, Map<String, dynamic>>{};
    final seenEntryKeysByGroup = <String, Set<Object>>{};

    for (final chunk in chunkedLists) {
      for (final group in chunk) {
        final name = group['name'] as String? ?? '';
        final status = (group['status'] as String?)?.toUpperCase() ?? '';
        final isCustom = group['isCustomList'] == true;
        final groupKey = '$name|$status|$isCustom';

        final existingGroup = mergedByKey.putIfAbsent(
          groupKey,
          () => {
            ...group,
            'entries': <Map<String, dynamic>>[],
          },
        );
        final seenEntryKeys =
            seenEntryKeysByGroup.putIfAbsent(groupKey, () => <Object>{});
        final targetEntries = existingGroup['entries'] as List<Map<String, dynamic>>;

        final rawEntries = (group['entries'] as List?) ?? const [];
        for (final raw in rawEntries) {
          if (raw is! Map) continue;
          final entry = raw is Map<String, dynamic>
              ? raw
              : Map<String, dynamic>.from(raw);
          final entryId = entry['id'];
          final mediaId = entry['media'] is Map ? (entry['media'] as Map)['id'] : null;
          final dedupKey = entryId ?? mediaId;
          if (dedupKey != null && !seenEntryKeys.add(dedupKey)) continue;
          targetEntries.add(entry);
        }
      }
    }

    return mergedByKey.values.toList();
  }

  Future<List<Map<String, dynamic>>> fetchUserMediaLists({
    required int userId,
    required String type, // ANIME or MANGA
  }) async {
    final chunkedLists = <List<Map<String, dynamic>>>[];

    for (var chunk = 1; chunk <= maxChunks; chunk++) {
      final response = await _apiClient.postGraphQL(
        query: mediaListCollectionQuery,
        variables: {
          'userId': userId,
          'type': type,
          'chunk': chunk,
          'perChunk': defaultPerChunk,
        },
      );

      final collection = response['MediaListCollection'] as Map<String, dynamic>?;
      final rawLists = (collection?['lists'] as List?) ?? const [];
      final lists = rawLists
          .whereType<Map>()
          .map((g) => g is Map<String, dynamic> ? g : Map<String, dynamic>.from(g))
          .toList();

      var chunkEntryCount = 0;
      for (final group in lists) {
        final entries = group['entries'];
        if (entries is List) {
          chunkEntryCount += entries.length;
        }
      }

      if (lists.isNotEmpty) {
        chunkedLists.add(lists);
      }

      final hasNextChunk = collection?['hasNextChunk'] == true;
      if (!hasNextChunk || chunkEntryCount == 0) {
        break;
      }
    }

    return mergeMediaListChunks(chunkedLists);
  }

  /// Returns unique, ordered custom list names from raw `MediaListCollection.lists`.
  static List<String> extractCustomListNames(List<Map<String, dynamic>> lists) {
    final names = <String>[];
    final seen = <String>{};
    for (final group in lists) {
      if (group['isCustomList'] != true) continue;
      final name = (group['name'] as String?)?.trim();
      if (name == null || name.isEmpty) continue;
      if (seen.add(name)) names.add(name);
    }
    return names;
  }

  /// Parses AniList's `MediaList.customLists` defensively across Map and List formats.
  static Set<String> parseEntryCustomLists(dynamic rawCustomLists) {
    final result = <String>{};
    if (rawCustomLists is Map) {
      rawCustomLists.forEach((key, value) {
        if (value == true && key is String && key.trim().isNotEmpty) {
          result.add(key.trim());
        }
      });
    } else if (rawCustomLists is List) {
      for (final item in rawCustomLists) {
        if (item is String && item.trim().isNotEmpty) {
          result.add(item.trim());
        } else if (item is Map && item['enabled'] == true) {
          final name = (item['name'] as String?)?.trim();
          if (name != null && name.isNotEmpty) result.add(name);
        }
      }
    }
    return result;
  }

  Future<Map<String, dynamic>> saveMediaListEntry({
    int? id,
    required int mediaId,
    String? status,
    double? score,
    int? progress,
    int? progressVolumes,
    int? repeat,
    String? notes,
    bool? isPrivate,
    List<String>? customLists,
    Map<String, int>? startedAt,
    Map<String, int>? completedAt,
    bool clearStartedAt = false,
    bool clearCompletedAt = false,
  }) async {
    final Map<String, dynamic> vars = {'mediaId': mediaId};
    if (id != null) vars['id'] = id;
    if (status != null) vars['status'] = status;
    if (score != null) vars['score'] = score;
    if (progress != null) vars['progress'] = progress;
    if (progressVolumes != null) vars['progressVolumes'] = progressVolumes;
    if (repeat != null) vars['repeat'] = repeat;
    if (notes != null) vars['notes'] = notes;
    if (isPrivate != null) vars['isPrivate'] = isPrivate;
    if (customLists != null) vars['customLists'] = customLists;
    if (clearStartedAt) {
      vars['startedAt'] = {'year': null, 'month': null, 'day': null};
    } else if (startedAt != null) {
      vars['startedAt'] = startedAt;
    }
    if (clearCompletedAt) {
      vars['completedAt'] = {'year': null, 'month': null, 'day': null};
    } else if (completedAt != null) {
      vars['completedAt'] = completedAt;
    }

    final response = await _apiClient.postGraphQL(
      query: saveMediaListEntryMutation,
      variables: vars,
    );

    return response['SaveMediaListEntry'] as Map<String, dynamic>? ?? {};
  }

  Future<bool> deleteMediaListEntry(int id) async {
    final response = await _apiClient.postGraphQL(
      query: deleteMediaListEntryMutation,
      variables: {'id': id},
    );
    return response['DeleteMediaListEntry']?['deleted'] == true;
  }

  /// Resolves AniList media metadata for a list of MAL IDs in batches of 50.
  /// Returns a map keyed by `idMal`.
  Future<Map<int, Map<String, dynamic>>> resolveMediaByMalIds({
    required List<int> malIds,
    required String type,
  }) async {
    final uniqueIds = malIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) return const {};

    final resolved = <int, Map<String, dynamic>>{};
    for (var i = 0; i < uniqueIds.length; i += 50) {
      final end = (i + 50) < uniqueIds.length ? i + 50 : uniqueIds.length;
      final batch = uniqueIds.sublist(i, end);
      final response = await _apiClient.postGraphQL(
        query: resolveMediaByMalIdsQuery,
        variables: {
          'malIds': batch,
          'type': type.toUpperCase(),
        },
      );
      final mediaList =
          (response['Page']?['media'] as List?)?.cast<Map<String, dynamic>>() ??
              const [];
      for (final m in mediaList) {
        final idMal = (m['idMal'] as num?)?.toInt();
        if (idMal != null && idMal > 0) {
          resolved[idMal] = m;
        }
      }
    }
    return resolved;
  }
}
