import 'package:intl/intl.dart';

class DateUtil {
  DateUtil._();

  /// Formats a FuzzyDate object {year, month, day} to human readable string
  static String formatFuzzyDate(Map<String, dynamic>? dateMap) {
    if (dateMap == null) return '?';
    final year = dateMap['year'] as int?;
    final month = dateMap['month'] as int?;
    final day = dateMap['day'] as int?;

    if (year == null) return '?';
    if (month == null) return '$year';
    if (day == null) return DateFormat('MMM yyyy').format(DateTime(year, month));
    return DateFormat('MMM d, yyyy').format(DateTime(year, month, day));
  }

  /// Calculates human-readable countdown string from seconds remaining until episode air
  static String formatCountdown(int? seconds) {
    if (seconds == null || seconds <= 0) return 'Aired';
    final duration = Duration(seconds: seconds);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    if (days > 0) {
      return '${days}d ${hours}h';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Resolves a concrete epoch-second target for airing, falling back to
  /// [referenceNow] + [timeUntilAiring] when `airingAt` is absent.
  static int? resolveAiringAtEpochSec({
    int? airingAt,
    int? timeUntilAiring,
    DateTime? referenceNow,
  }) {
    if (airingAt != null && airingAt > 0) return airingAt;
    if (timeUntilAiring != null) {
      final nowSec = (referenceNow ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
      return nowSec + timeUntilAiring;
    }
    return null;
  }

  /// Computes remaining seconds until airing from [airingAt], or falls back to
  /// [timeUntilAiring] if `airingAt` is missing.
  static int? secondsUntilAiring({
    int? airingAt,
    int? timeUntilAiring,
    DateTime? now,
  }) {
    if (airingAt != null && airingAt > 0) {
      final nowSec = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
      return airingAt - nowSec;
    }
    return timeUntilAiring;
  }

  /// Compact countdown string tailored for card pills (shortens > 7d to `'Xd'`).
  static String formatCompactCountdown(int? seconds) {
    if (seconds == null || seconds <= 0) return 'Aired';
    if (seconds < 60) return '${seconds}s';

    final duration = Duration(seconds: seconds);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    if (days > 7) {
      return '${days}d';
    } else if (days > 0) {
      return '${days}d ${hours}h';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Detailed countdown string with optional live seconds for hero banners.
  static String formatDetailedCountdown(int? seconds, {bool includeSeconds = true}) {
    if (seconds == null || seconds <= 0) return 'Aired';

    final duration = Duration(seconds: seconds);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final secs = duration.inSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');

    if (days > 0) {
      return includeSeconds
          ? '${days}d ${hours}h ${minutes}m ${ss}s'
          : '${days}d ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return includeSeconds ? '${hours}h ${mm}m ${ss}s' : '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return includeSeconds ? '${minutes}m ${ss}s' : '${minutes}m';
    } else {
      return '${secs}s';
    }
  }

  /// Formats an epoch-second airing timestamp into local day/date/time.
  static String formatAiringLocalDateTime(int? airingAtEpochSec) {
    if (airingAtEpochSec == null || airingAtEpochSec <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(airingAtEpochSec * 1000);
    return DateFormat('EEE, MMM d • h:mm a').format(dt);
  }

  /// Converts epoch timestamp in seconds to formatted date time
  static String formatTimestamp(int? seconds) {
    if (seconds == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    return DateFormat('MMM d, yyyy • h:mm a').format(dt);
  }

  /// Relative time ago (e.g., "5m ago", "2h ago", "3d ago")
  static String timeAgo(int? seconds) {
    if (seconds == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    final diff = DateTime.now().difference(dt);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }
}
