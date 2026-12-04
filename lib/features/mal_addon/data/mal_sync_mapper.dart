/// Maps AniList media list statuses, scores, and dates into MyAnimeList API v2 format.
class MalSyncMapper {
  MalSyncMapper._();

  static String mapAniListStatusToMal(
    String? status, {
    required bool isManga,
  }) {
    switch (status?.trim().toUpperCase()) {
      case 'CURRENT':
      case 'REPEATING':
        return isManga ? 'reading' : 'watching';
      case 'COMPLETED':
        return 'completed';
      case 'PAUSED':
        return 'on_hold';
      case 'DROPPED':
        return 'dropped';
      case 'PLANNING':
      default:
        return isManga ? 'plan_to_read' : 'plan_to_watch';
    }
  }

  static bool isRepeatingStatus(String? status) =>
      status?.trim().toUpperCase() == 'REPEATING';

  /// Converts an AniList score (according to [scoreFormat]) to MAL's 0–10 integer scale.
  static int convertAniListScoreToMal(
    double? score, {
    required String scoreFormat,
  }) {
    if (score == null || score <= 0) return 0;
    switch (scoreFormat.toUpperCase()) {
      case 'POINT_10_DECIMAL':
      case 'POINT_10':
        if (score > 10) return (score / 10.0).round().clamp(1, 10);
        return score.round().clamp(1, 10);
      case 'POINT_5':
        if (score > 5) return (score / 10.0).round().clamp(1, 10);
        return (score * 2.0).round().clamp(1, 10);
      case 'POINT_3':
        if (score > 3) return (score / 10.0).round().clamp(1, 10);
        if (score <= 1) return 3;
        if (score <= 2) return 6;
        return 9;
      case 'POINT_100':
      default:
        return (score / 10.0).round().clamp(1, 10);
    }
  }

  /// Formats an AniList `{year, month, day}` map into `YYYY-MM-DD` when complete.
  static String? formatFuzzyDateForMal(Map<String, dynamic>? fuzzy) {
    if (fuzzy == null) return null;
    final y = (fuzzy['year'] as num?)?.toInt();
    final m = (fuzzy['month'] as num?)?.toInt();
    final d = (fuzzy['day'] as num?)?.toInt();
    if (y == null || y <= 0 || m == null || m <= 0 || d == null || d <= 0) {
      return null;
    }
    final mm = m.clamp(1, 12).toString().padLeft(2, '0');
    final dd = d.clamp(1, 31).toString().padLeft(2, '0');
    return '$y-$mm-$dd';
  }

  /// Builds a form-urlencoded field map for MAL API v2 `PATCH /my_list_status`.
  static Map<String, dynamic> buildMalPatchBody({
    required bool isManga,
    String? status,
    int? progress,
    int? progressVolumes,
    int? malScore,
    int? repeat,
    Map<String, dynamic>? startedAt,
    Map<String, dynamic>? completedAt,
    String? notes,
  }) {
    final body = <String, dynamic>{};

    if (status != null && status.trim().isNotEmpty) {
      body['status'] = mapAniListStatusToMal(status, isManga: isManga);
      final repeating = isRepeatingStatus(status);
      body[isManga ? 'is_rereading' : 'is_rewatching'] = repeating;
    }

    if (malScore != null) {
      body['score'] = malScore.clamp(0, 10);
    }

    if (progress != null) {
      body[isManga ? 'num_chapters_read' : 'num_watched_episodes'] =
          progress < 0 ? 0 : progress;
    }

    if (isManga && progressVolumes != null) {
      body['num_volumes_read'] = progressVolumes < 0 ? 0 : progressVolumes;
    }

    if (repeat != null && repeat >= 0) {
      body[isManga ? 'num_times_reread' : 'num_times_rewatched'] = repeat;
    }

    final startStr = formatFuzzyDateForMal(startedAt);
    if (startStr != null) {
      body['start_date'] = startStr;
    }

    final finishStr = formatFuzzyDateForMal(completedAt);
    if (finishStr != null) {
      body['finish_date'] = finishStr;
    }

    if (notes != null) {
      body['comments'] = notes;
    }

    return body;
  }
}
