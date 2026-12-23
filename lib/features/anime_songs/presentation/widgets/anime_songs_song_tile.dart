import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/text_util.dart';
import '../../../../core/utils/theme_song_util.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/in_app_video_dialog.dart';
import '../../../media_detail/data/theme_audio_service.dart';
import '../../data/anime_songs_repository.dart';

/// List tile displaying one anime theme song entry with preview & menu actions.
class AnimeSongTile extends StatelessWidget {
  final AnimeSongItem item;
  final ThemeAudioState audioState;
  final Color badgeColor;
  final bool showComposerMeta;
  final String searchQuery;
  final VoidCallback onOpenAnimeDetail;
  final VoidCallback onTogglePlayback;
  final VoidCallback onOpenVideoInApp;
  final VoidCallback onCopyInfo;

  const AnimeSongTile({
    super.key,
    required this.item,
    required this.audioState,
    required this.badgeColor,
    required this.showComposerMeta,
    required this.searchQuery,
    required this.onOpenAnimeDetail,
    required this.onTogglePlayback,
    required this.onOpenVideoInApp,
    required this.onCopyInfo,
  });

  @override
  Widget build(BuildContext context) {
    final isThisTrack = audioState.trackId == item.trackId;
    final isLoading =
        isThisTrack && audioState.status == ThemeAudioStatus.loading;
    final isPlaying =
        isThisTrack && audioState.status == ThemeAudioStatus.playing;
    final durationLabel = ThemeSongUtil.formatSongDuration(item.songLengthSeconds);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isThisTrack && (isPlaying || isLoading)
            ? badgeColor.withValues(alpha: 0.08)
            : context.appCard,
        borderRadius: AppSpacing.borderRadius12,
        border: Border.all(
          color: isThisTrack && (isPlaying || isLoading)
              ? badgeColor.withValues(alpha: 0.55)
              : context.appBorder,
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: (item.anilistId == null && item.malId == null)
                ? null
                : onOpenAnimeDetail,
            child: AppNetworkImage(
              imageUrl: item.coverUrl,
              width: 44,
              height: 62,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        item.shortBadge,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.songName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isPlaying ? badgeColor : context.appTextPrimary,
                        ),
                      ),
                    ),
                    if (durationLabel != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        durationLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: context.appTextMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    item.animeTitle,
                    if (item.season != null || item.seasonYear != null)
                      [
                        if (item.season != null)
                          TextUtil.formatSeasonLabel(item.season),
                        if (item.seasonYear != null) '${item.seasonYear}',
                      ].where((s) => s.isNotEmpty).join(' '),
                    if (item.animeType != null) item.animeType!.toUpperCase(),
                    if (item.anilistId == null && item.malId != null) 'MAL',
                    if (item.difficulty != null) '${item.difficulty!.round()}%',
                    if (item.isDub) 'DUB',
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.appAccent,
                  ),
                ),
                if (item.composer != null &&
                    (showComposerMeta ||
                        (item.songCategory != null &&
                            item.songCategory!.toLowerCase() != 'standard')))
                  Text(
                    [
                      if (item.composer != null && searchQuery.trim().isNotEmpty)
                        'Comp: ${item.composer}',
                      if (item.songCategory != null &&
                          item.songCategory!.toLowerCase() != 'standard')
                        item.songCategory!,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: context.appTextMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          if (item.hasAudio)
            SizedBox(
              width: 34,
              height: 34,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: isPlaying ? 'Pause preview' : 'Play preview in app',
                icon: isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: badgeColor,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_filled_rounded,
                        color: badgeColor,
                        size: 28,
                      ),
                onPressed: onTogglePlayback,
              ),
            ),
          if (item.hasVideo)
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: 'Watch video in app',
                icon: Icon(
                  Icons.ondemand_video_rounded,
                  size: 20,
                  color: context.appTextSecondary,
                ),
                onPressed: onOpenVideoInApp,
              ),
            ),
          SizedBox(
            width: 30,
            height: 32,
            child: PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              tooltip: 'Open link & options',
              icon: Icon(
                Icons.more_vert_rounded,
                size: 19,
                color: context.appTextSecondary,
              ),
              color: context.appSurface,
              onSelected: (value) {
                if (value == 'open_audio' && item.hasAudio) {
                  launchExternalVideoOrWebUrl(item.audioUrls.first);
                } else if (value == 'open_video' && item.hasVideo) {
                  launchExternalVideoOrWebUrl(item.videoUrls.first);
                } else if (value == 'open_anime' &&
                    (item.anilistId != null || item.malId != null)) {
                  onOpenAnimeDetail();
                } else if (value == 'copy') {
                  onCopyInfo();
                }
              },
              itemBuilder: (_) => [
                if (item.hasAudio)
                  const PopupMenuItem<String>(
                    value: 'open_audio',
                    child: Row(
                      children: [
                        Icon(Icons.audiotrack_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Audio Link', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                if (item.hasVideo)
                  const PopupMenuItem<String>(
                    value: 'open_video',
                    child: Row(
                      children: [
                        Icon(Icons.videocam_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Video Link', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                if (item.anilistId != null || item.malId != null)
                  const PopupMenuItem<String>(
                    value: 'open_anime',
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Anime Detail', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                const PopupMenuItem<String>(
                  value: 'copy',
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Copy Track Info', style: TextStyle(fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
