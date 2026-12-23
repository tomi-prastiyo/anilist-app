import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../media_detail/data/theme_audio_service.dart';
import '../../data/anime_songs_repository.dart';

/// Sticky mini-player bar controlling the active Anime Songs playback queue.
class AnimeSongsMiniPlayer extends StatelessWidget {
  final AnimeSongItem track;
  final int queueLength;
  final int queueIndex;
  final Color activeAccent;
  final Color badgeColor;
  final VoidCallback onPrev;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onNext;
  final VoidCallback onStop;

  const AnimeSongsMiniPlayer({
    super.key,
    required this.track,
    required this.queueLength,
    required this.queueIndex,
    required this.activeAccent,
    required this.badgeColor,
    required this.onPrev,
    required this.onTogglePlayPause,
    required this.onNext,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeAudioState>(
      valueListenable: ThemeAudioService.instance.state,
      builder: (context, audioState, _) {
        final isCurrent = audioState.trackId == track.trackId;
        final isLoading =
            isCurrent && audioState.status == ThemeAudioStatus.loading;
        final isPlaying =
            isCurrent && audioState.status == ThemeAudioStatus.playing;
        final maxIdx = queueLength > 0 ? queueLength - 1 : 0;
        final safeIdx = queueIndex.clamp(0, maxIdx);

        return SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: activeAccent.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                AppNetworkImage(
                  imageUrl: track.coverUrl,
                  width: 34,
                  height: 46,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              track.shortBadge,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              track.songName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: context.appTextPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${safeIdx + 1}/$queueLength',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: context.appTextMuted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${track.artist} · ${track.animeTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: queueLength > 1 ? onPrev : null,
                  tooltip: 'Previous track',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(28, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 28, height: 32),
                  icon: Icon(
                    Icons.skip_previous_rounded,
                    size: 20,
                    color: queueLength > 1
                        ? context.appTextPrimary
                        : context.appTextMuted,
                  ),
                ),
                IconButton(
                  onPressed: onTogglePlayPause,
                  tooltip: (isPlaying || isLoading) ? 'Pause' : 'Resume',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(32, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                  icon: isLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: activeAccent,
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 22,
                          color: activeAccent,
                        ),
                ),
                IconButton(
                  onPressed: queueLength > 1 ? onNext : null,
                  tooltip: 'Next track',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(28, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 28, height: 32),
                  icon: Icon(
                    Icons.skip_next_rounded,
                    size: 20,
                    color: queueLength > 1
                        ? context.appTextPrimary
                        : context.appTextMuted,
                  ),
                ),
                IconButton(
                  onPressed: onStop,
                  tooltip: 'Stop player',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(26, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 26, height: 32),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
