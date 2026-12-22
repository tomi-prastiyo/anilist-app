import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'text_util.dart';

/// Shared status color and label mapping for AniList and MyAnimeList entries.
class MediaStatusUtil {
  MediaStatusUtil._();

  /// Returns the canonical badge/button color for an AniList or MAL [status].
  static Color statusColor(
    String? status, {
    Color fallback = AppColors.darkTextMuted,
  }) {
    switch (status?.toUpperCase()) {
      case 'CURRENT':
      case 'WATCHING':
      case 'READING':
      case 'RELEASING':
        return AppColors.statusWatching;
      case 'COMPLETED':
      case 'FINISHED':
        return AppColors.statusCompleted;
      case 'PAUSED':
      case 'ON_HOLD':
        return AppColors.statusPaused;
      case 'DROPPED':
      case 'CANCELLED':
        return AppColors.statusDropped;
      case 'PLANNING':
      case 'PLAN_TO_WATCH':
      case 'PLAN_TO_READ':
      case 'NOT_YET_RELEASED':
        return AppColors.statusPlanning;
      case 'REPEATING':
        return AppColors.statusRepeating;
      default:
        return fallback;
    }
  }

  /// Returns a human-readable list status label adapted for Anime vs Manga.
  static String formatListStatusLabel(
    String status, {
    required bool isManga,
  }) {
    final upper = status.toUpperCase();
    switch (upper) {
      case 'CURRENT':
      case 'WATCHING':
      case 'READING':
        return isManga ? 'Reading' : 'Watching';
      case 'REPEATING':
        return isManga ? 'Rereading' : 'Rewatching';
      case 'COMPLETED':
        return 'Completed';
      case 'PLANNING':
      case 'PLAN_TO_WATCH':
      case 'PLAN_TO_READ':
        return 'Planning';
      case 'PAUSED':
      case 'ON_HOLD':
        return 'Paused';
      case 'DROPPED':
        return 'Dropped';
      default:
        return TextUtil.toTitleCase(status);
    }
  }
}
