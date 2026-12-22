import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/api_constants.dart';
import '../constants/app_colors.dart';

/// Shared helpers for anime theme songs (AniSongDB / AnimeMusicQuiz CDN).
class ThemeSongUtil {
  ThemeSongUtil._();

  static final RegExp _numberRegex = RegExp(r'\d+');

  /// Extracts the numeric theme index (e.g. `"Opening 2"` -> `2`), or `999`.
  static int extractThemeNumber(String songType) {
    final match = _numberRegex.firstMatch(songType);
    return match != null ? (int.tryParse(match.group(0)!) ?? 999) : 999;
  }

  /// Builds a concise badge such as `"OP 1"`, `"ED 2"`, or `"IN"`.
  static String buildShortBadge(
    String songType, {
    required bool isOpening,
    required bool isEnding,
  }) {
    final match = _numberRegex.firstMatch(songType);
    final numStr = match != null ? ' ${match.group(0)}' : '';
    if (isOpening) return 'OP$numStr';
    if (isEnding) return 'ED$numStr';
    return 'IN$numStr';
  }

  /// Expands relative AniSongDB asset filenames into failover CDN URLs.
  static List<String> buildCdnUrls(String? asset) {
    final trimmed = asset?.trim() ?? '';
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return [trimmed];
    }
    return [for (final base in ApiConstants.amqCdnBases) '$base/$trimmed'];
  }

  /// Formats a theme song duration in seconds as `m:ss`, or `null` when unavailable.
  static String? formatSongDuration(num? songLength) {
    final sec = songLength?.round();
    if (sec == null || sec <= 0) return null;
    final mins = sec ~/ 60;
    final rem = sec % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  /// Copies formatted song metadata to the clipboard and shows a themed SnackBar.
  static void copySongInfoToClipboard(
    BuildContext context, {
    required String copyText,
    required String songName,
  }) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: copyText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied "$songName" to clipboard',
          style: TextStyle(color: context.appOnAccent, fontWeight: FontWeight.w600),
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: context.appAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
