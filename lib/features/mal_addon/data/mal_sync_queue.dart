import 'dart:convert';

/// Persistent task representing a deferred MAL sync update/delete.
class MalSyncTask {
  final String action; // 'upsert' or 'delete'
  final String mediaType; // 'ANIME' or 'MANGA'
  final int malId;
  final String? title;
  final Map<String, dynamic> fields;
  final int enqueuedAtEpochSec;
  final String? lastError;

  const MalSyncTask({
    required this.action,
    required this.mediaType,
    required this.malId,
    this.title,
    this.fields = const {},
    required this.enqueuedAtEpochSec,
    this.lastError,
  });

  String get uniqueKey => '${mediaType.toUpperCase()}:$malId';
  bool get isManga => mediaType.toUpperCase() == 'MANGA';
  bool get isDelete => action == 'delete';

  MalSyncTask copyWith({
    String? action,
    String? title,
    Map<String, dynamic>? fields,
    int? enqueuedAtEpochSec,
    String? lastError,
  }) {
    return MalSyncTask(
      action: action ?? this.action,
      mediaType: mediaType,
      malId: malId,
      title: title ?? this.title,
      fields: fields ?? this.fields,
      enqueuedAtEpochSec: enqueuedAtEpochSec ?? this.enqueuedAtEpochSec,
      lastError: lastError ?? this.lastError,
    );
  }

  Map<String, dynamic> toJson() => {
        'action': action,
        'mediaType': mediaType,
        'malId': malId,
        if (title != null) 'title': title,
        'fields': fields,
        'enqueuedAtEpochSec': enqueuedAtEpochSec,
        if (lastError != null) 'lastError': lastError,
      };

  static MalSyncTask? fromJson(Map<String, dynamic> json) {
    final malId = (json['malId'] as num?)?.toInt();
    final action = json['action'] as String?;
    final mediaType = json['mediaType'] as String?;
    if (malId == null || malId <= 0 || action == null || mediaType == null) {
      return null;
    }
    final rawFields = json['fields'];
    final fields = rawFields is Map
        ? Map<String, dynamic>.from(rawFields)
        : const <String, dynamic>{};

    return MalSyncTask(
      action: action,
      mediaType: mediaType.toUpperCase(),
      malId: malId,
      title: json['title'] as String?,
      fields: fields,
      enqueuedAtEpochSec:
          (json['enqueuedAtEpochSec'] as num?)?.toInt() ?? 0,
      lastError: json['lastError'] as String?,
    );
  }
}

/// Serialization and deduplication helpers for [MalSyncTask] queues.
class MalSyncQueueStore {
  MalSyncQueueStore._();

  static List<MalSyncTask> decode(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      final out = <MalSyncTask>[];
      for (final item in decoded) {
        if (item is Map) {
          final parsed = MalSyncTask.fromJson(Map<String, dynamic>.from(item));
          if (parsed != null) out.add(parsed);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static String encode(List<MalSyncTask> tasks) {
    return jsonEncode([for (final t in tasks) t.toJson()]);
  }

  /// Inserts or replaces an existing task matching `(mediaType, malId)` so rapid
  /// `+1` increments collapse cleanly into one up-to-date pending task.
  static List<MalSyncTask> upsertTask(
    List<MalSyncTask> current,
    MalSyncTask incoming,
  ) {
    final key = incoming.uniqueKey;
    final next = [
      for (final t in current)
        if (t.uniqueKey != key) t,
      incoming,
    ];
    return next;
  }

  static List<MalSyncTask> removeTask(
    List<MalSyncTask> current, {
    required String mediaType,
    required int malId,
  }) {
    final key = '${mediaType.toUpperCase()}:$malId';
    return [
      for (final t in current)
        if (t.uniqueKey != key) t,
    ];
  }
}
