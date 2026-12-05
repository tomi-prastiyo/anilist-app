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

  /// Maps a MyAnimeList status string (+ repeating flag) back to AniList MediaListStatus.
  static String mapMalStatusToAniList(
    String? malStatus, {
    bool isRepeating = false,
  }) {
    if (isRepeating) return 'REPEATING';
    switch (malStatus?.trim().toLowerCase()) {
      case 'watching':
      case 'reading':
        return 'CURRENT';
      case 'completed':
        return 'COMPLETED';
      case 'on_hold':
        return 'PAUSED';
      case 'dropped':
        return 'DROPPED';
      case 'plan_to_watch':
      case 'plan_to_read':
      default:
        return 'PLANNING';
    }
  }

  /// Converts a MAL integer score (`0–10`) into the matching AniList raw score
  /// for the user's [scoreFormat].
  static double convertMalScoreToAniList(
    int? malScore, {
    required String scoreFormat,
  }) {
    if (malScore == null || malScore <= 0) return 0.0;
    final clamped = malScore.clamp(1, 10);
    switch (scoreFormat.toUpperCase()) {
      case 'POINT_100':
        return (clamped * 10).toDouble();
      case 'POINT_10':
      case 'POINT_10_DECIMAL':
        return clamped.toDouble();
      case 'POINT_5':
        return (clamped / 2.0).round().clamp(1, 5).toDouble();
      case 'POINT_3':
        if (clamped <= 3) return 1.0;
        if (clamped <= 6) return 2.0;
        return 3.0;
      default:
        return (clamped * 10).toDouble();
    }
  }

  /// Parses a MAL ISO-ish date (`YYYY-MM-DD`, `YYYY-MM`, or `YYYY`) into an
  /// AniList FuzzyDate map (`year`, optional `month`, optional `day`).
  static Map<String, int>? parseMalDateToFuzzy(String? isoDate) {
    if (isoDate == null) return null;
    final trimmed = isoDate.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split('-');
    final year = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    if (year == null || year <= 0) return null;

    final out = <String, int>{'year': year};
    if (parts.length >= 2) {
      final month = int.tryParse(parts[1]);
      if (month != null && month >= 1 && month <= 12) {
        out['month'] = month;
      }
    }
    if (parts.length >= 3 && out.containsKey('month')) {
      final day = int.tryParse(parts[2]);
      if (day != null && day >= 1 && day <= 31) {
        out['day'] = day;
      }
    }
    return out;
  }

  /// Human-friendly label for MAL status strings.
  static String formatMalStatusLabel(
    String? malStatus, {
    required bool isManga,
    bool isRepeating = false,
  }) {
    if (isRepeating) return isManga ? 'Rereading' : 'Rewatching';
    switch (malStatus?.trim().toLowerCase()) {
      case 'watching':
        return 'Watching';
      case 'reading':
        return 'Reading';
      case 'completed':
        return 'Completed';
      case 'on_hold':
        return 'On Hold';
      case 'dropped':
        return 'Dropped';
      case 'plan_to_watch':
        return 'Plan to Watch';
      case 'plan_to_read':
        return 'Plan to Read';
      default:
        return malStatus?.trim().isNotEmpty == true ? malStatus!.trim() : 'Not in List';
    }
  }
}
