import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

String _encodeCacheEnvelope(Map<String, dynamic> payload) => jsonEncode(payload);

Map<String, dynamic>? _decodeCacheEnvelope(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is Map<String, dynamic>) return decoded;
  if (decoded is Map) return Map<String, dynamic>.from(decoded);
  return null;
}

class CachedMediaListSnapshot {
  final List<Map<String, dynamic>> lists;
  final int cachedAtEpochSec;

  const CachedMediaListSnapshot({
    required this.lists,
    required this.cachedAtEpochSec,
  });
}

final mediaListCacheServiceProvider = Provider<MediaListCacheService>((ref) {
  return MediaListCacheService();
});

/// Persistent offline JSON cache for per-user Anime and Manga collections.
/// Uses atomic `.tmp` writes and offloads JSON encode/decode via [Isolate.run].
class MediaListCacheService {
  static const String cacheSubdirName = 'mankai_list_cache';
  static const int schemaVersion = 1;

  final Future<Directory> Function() _baseDirectoryProvider;
  final Map<String, Future<void>> _pendingWrites = {};

  MediaListCacheService({
    Future<Directory> Function()? baseDirectoryProvider,
  }) : _baseDirectoryProvider =
            baseDirectoryProvider ?? getApplicationSupportDirectory;

  String _cacheKey(int userId, String type) =>
      '${userId}_${type.trim().toUpperCase()}';

  /// Waits for all in-flight serialized cache writes to finish.
  @visibleForTesting
  Future<void> flushPendingWrites() async {
    while (_pendingWrites.isNotEmpty) {
      await Future.wait(_pendingWrites.values.toList());
    }
  }

  Future<Directory> _cacheDir() async {
    final base = await _baseDirectoryProvider();
    return Directory('${base.path}${Platform.pathSeparator}$cacheSubdirName');
  }

  Future<File> _cacheFile({required int userId, required String type}) async {
    final dir = await _cacheDir();
    final safeType = type.trim().toUpperCase();
    return File(
      '${dir.path}${Platform.pathSeparator}media_list_${userId}_$safeType.json',
    );
  }

  /// Reads the cached snapshot for [userId] and [type], returning `null` if absent
  /// or corrupted (corrupt files are removed automatically).
  Future<CachedMediaListSnapshot?> read({
    required int userId,
    required String type,
  }) async {
    File? file;
    try {
      final pending = _pendingWrites[_cacheKey(userId, type)];
      if (pending != null) {
        await pending.catchError((_) {});
      }
      file = await _cacheFile(userId: userId, type: type);
      if (!await file.exists()) return null;

      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        await _safeDelete(file);
        return null;
      }

      final envelope = await Isolate.run(() => _decodeCacheEnvelope(raw));
      if (envelope == null) {
        await _safeDelete(file);
        return null;
      }

      final version = envelope['schemaVersion'];
      final cachedUserId = envelope['userId'];
      final cachedType = (envelope['type'] as String?)?.toUpperCase();
      final cachedAt = (envelope['cachedAtEpochSec'] as num?)?.toInt();
      final rawLists = envelope['lists'];

      if (version != schemaVersion ||
          cachedUserId != userId ||
          cachedType != type.trim().toUpperCase() ||
          cachedAt == null ||
          rawLists is! List) {
        await _safeDelete(file);
        return null;
      }

      final normalizedLists = <Map<String, dynamic>>[];
      for (final group in rawLists) {
        if (group is! Map) continue;
        final groupMap = group is Map<String, dynamic>
            ? group
            : Map<String, dynamic>.from(group);
        final rawEntries = groupMap['entries'];
        if (rawEntries is List) {
          groupMap['entries'] = [
            for (final entry in rawEntries)
              if (entry is Map)
                (entry is Map<String, dynamic>
                    ? entry
                    : Map<String, dynamic>.from(entry)),
          ];
        }
        normalizedLists.add(groupMap);
      }

      return CachedMediaListSnapshot(
        lists: normalizedLists,
        cachedAtEpochSec: cachedAt,
      );
    } on FormatException {
      if (file != null) await _safeDelete(file);
      return null;
    } on MissingPluginException {
      return null;
    } on FileSystemException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Writes [lists] atomically via a temporary file and background [Isolate.run].
  /// Serializes concurrent writes per user/type so `.tmp` renames never collide.
  Future<void> write({
    required int userId,
    required String type,
    required List<Map<String, dynamic>> lists,
    int? cachedAtEpochSec,
  }) {
    final key = _cacheKey(userId, type);
    final previous = _pendingWrites[key] ?? Future<void>.value();
    late final Future<void> current;
    current = previous
        .catchError((_) {})
        .then(
          (_) => _writeInternal(
            userId: userId,
            type: type,
            lists: lists,
            cachedAtEpochSec: cachedAtEpochSec,
          ),
        )
        .whenComplete(() {
          if (identical(_pendingWrites[key], current)) {
            _pendingWrites.remove(key);
          }
        });
    _pendingWrites[key] = current;
    return current;
  }

  Future<void> _writeInternal({
    required int userId,
    required String type,
    required List<Map<String, dynamic>> lists,
    int? cachedAtEpochSec,
  }) async {
    try {
      final dir = await _cacheDir();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final targetFile = await _cacheFile(userId: userId, type: type);
      final tempFile = File('${targetFile.path}.tmp');
      final envelope = <String, dynamic>{
        'schemaVersion': schemaVersion,
        'userId': userId,
        'type': type.trim().toUpperCase(),
        'cachedAtEpochSec':
            cachedAtEpochSec ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000),
        'lists': lists,
      };

      final encoded = await Isolate.run(() => _encodeCacheEnvelope(envelope));
      await tempFile.writeAsString(encoded, flush: true);

      if (Platform.isWindows && await targetFile.exists()) {
        await targetFile.delete();
      }
      await tempFile.rename(targetFile.path);
    } on MissingPluginException {
      // No-op in unit tests without path_provider mock.
    } on FileSystemException {
      // Ignore transient disk write failures so UI remains responsive.
    } catch (_) {
      // Never propagate cache failures to the user.
    }
  }

  /// Returns total bytes occupied by cached Anime/Manga list snapshots.
  Future<int> getCacheSizeBytes() async {
    try {
      final dir = await _cacheDir();
      if (!await dir.exists()) return 0;
      var total = 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } on MissingPluginException {
      return 0;
    } on FileSystemException {
      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Deletes all cached Anime/Manga list files (e.g., on logout or clear cache).
  Future<void> clearAll() async {
    try {
      await flushPendingWrites();
      final dir = await _cacheDir();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } on MissingPluginException {
      // No-op in unit tests.
    } on FileSystemException {
      // Ignore cleanup failures.
    } catch (_) {}
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
