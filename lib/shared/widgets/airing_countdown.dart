import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_util.dart';

enum AiringUrgency {
  aired,
  imminent,
  thisWeek,
  upcoming,
}

/// Parsed airing schedule metadata extracted from either a `Media` map or an
/// `AiringSchedule` map.
class AiringCountdownData {
  final int episode;
  final int? airingAt;
  final int? timeUntilAiring;

  const AiringCountdownData({
    required this.episode,
    this.airingAt,
    this.timeUntilAiring,
  });

  /// Extracts `nextAiringEpisode` from an AniList `Media` map.
  /// Returns `null` for manga or when required episode/timing fields are absent.
  static AiringCountdownData? fromMedia(Map<String, dynamic>? media) {
    if (media == null) return null;
    if (media['type'] == 'MANGA' || media['chapters'] != null) return null;
    final next = media['nextAiringEpisode'];
    if (next is! Map<String, dynamic> || next.isEmpty) return null;

    final episode = (next['episode'] as num?)?.toInt();
    final airingAt = (next['airingAt'] as num?)?.toInt();
    final timeUntilAiring = (next['timeUntilAiring'] as num?)?.toInt();
    if (episode == null || (airingAt == null && timeUntilAiring == null)) {
      return null;
    }

    return AiringCountdownData(
      episode: episode,
      airingAt: airingAt,
      timeUntilAiring: timeUntilAiring,
    );
  }

  /// Extracts airing metadata from an AniList `AiringSchedule` map.
  static AiringCountdownData? fromSchedule(Map<String, dynamic>? schedule) {
    if (schedule == null || schedule.isEmpty) return null;
    final episode = (schedule['episode'] as num?)?.toInt();
    final airingAt = (schedule['airingAt'] as num?)?.toInt();
    final timeUntilAiring = (schedule['timeUntilAiring'] as num?)?.toInt();
    if (episode == null || (airingAt == null && timeUntilAiring == null)) {
      return null;
    }

    return AiringCountdownData(
      episode: episode,
      airingAt: airingAt,
      timeUntilAiring: timeUntilAiring,
    );
  }
}

/// Classifies urgency from remaining seconds until airing.
AiringUrgency airingUrgencyFor(int? remainingSeconds) {
  if (remainingSeconds == null || remainingSeconds <= 0) {
    return AiringUrgency.aired;
  }
  if (remainingSeconds < 86400) {
    return AiringUrgency.imminent;
  }
  if (remainingSeconds <= 7 * 86400) {
    return AiringUrgency.thisWeek;
  }
  return AiringUrgency.upcoming;
}

/// Returns the accent color matching the airing urgency tier.
Color airingCountdownColor(BuildContext context, int? remainingSeconds) {
  switch (airingUrgencyFor(remainingSeconds)) {
    case AiringUrgency.aired:
      return AppColors.scoreHigh;
    case AiringUrgency.imminent:
      return AppColors.statusBehind;
    case AiringUrgency.thisWeek:
      return AppColors.statusWatching;
    case AiringUrgency.upcoming:
      return context.appAccent;
  }
}

/// Battery-friendly live countdown builder that avoids global periodic timers
/// and cleanly cancels its single-shot timer on disposal.
class LiveAiringBuilder extends StatefulWidget {
  final int? airingAt;
  final int? timeUntilAiring;
  final bool tickSeconds;
  final Widget Function(BuildContext context, int? remainingSeconds, bool isAired)
      builder;

  const LiveAiringBuilder({
    super.key,
    required this.airingAt,
    required this.timeUntilAiring,
    this.tickSeconds = false,
    required this.builder,
  });

  @override
  State<LiveAiringBuilder> createState() => _LiveAiringBuilderState();
}

class _LiveAiringBuilderState extends State<LiveAiringBuilder> {
  Timer? _timer;
  int? _targetAiringAt;

  @override
  void initState() {
    super.initState();
    _syncTargetAndSchedule();
  }

  @override
  void didUpdateWidget(covariant LiveAiringBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.airingAt != widget.airingAt ||
        oldWidget.timeUntilAiring != widget.timeUntilAiring ||
        oldWidget.tickSeconds != widget.tickSeconds) {
      _syncTargetAndSchedule();
    }
  }

  void _syncTargetAndSchedule() {
    _timer?.cancel();
    _timer = null;
    _targetAiringAt = DateUtil.resolveAiringAtEpochSec(
      airingAt: widget.airingAt,
      timeUntilAiring: widget.timeUntilAiring,
    );
    _scheduleNextTick();
  }

  int? _computeRemaining() {
    return DateUtil.secondsUntilAiring(
      airingAt: _targetAiringAt,
      timeUntilAiring: widget.timeUntilAiring,
    );
  }

  void _scheduleNextTick() {
    if (!mounted || _targetAiringAt == null) return;
    final remaining = _computeRemaining();
    if (remaining == null || remaining <= 0) return;

    final delay = (widget.tickSeconds || remaining <= 60)
        ? const Duration(seconds: 1)
        : const Duration(seconds: 30);

    _timer = Timer(delay, () {
      if (!mounted) return;
      setState(() {});
      _scheduleNextTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _computeRemaining();
    final isAired = remaining != null && remaining <= 0;
    return widget.builder(context, remaining, isAired);
  }
}

/// Compact badge showing upcoming episode number & live countdown (`Ep 7 • 2d 5h`).
class AiringCountdownPill extends StatelessWidget {
  final int? episode;
  final int? airingAt;
  final int? timeUntilAiring;
  final bool compact;
  final bool overlay;
  final bool showEpisode;

  const AiringCountdownPill({
    super.key,
    required this.episode,
    this.airingAt,
    this.timeUntilAiring,
    this.compact = false,
    this.overlay = false,
    this.showEpisode = true,
  });

  /// Builds a countdown pill from an AniList `Media` map if airing info exists.
  factory AiringCountdownPill.fromMedia(
    Map<String, dynamic> media, {
    Key? key,
    bool compact = false,
    bool overlay = false,
    bool showEpisode = true,
  }) {
    final parsed = AiringCountdownData.fromMedia(media);
    return AiringCountdownPill(
      key: key,
      episode: parsed?.episode,
      airingAt: parsed?.airingAt,
      timeUntilAiring: parsed?.timeUntilAiring,
      compact: compact,
      overlay: overlay,
      showEpisode: showEpisode,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (episode == null || (airingAt == null && timeUntilAiring == null)) {
      return const SizedBox.shrink();
    }

    return LiveAiringBuilder(
      airingAt: airingAt,
      timeUntilAiring: timeUntilAiring,
      tickSeconds: false,
      builder: (context, remaining, isAired) {
        final urgencyColor = airingCountdownColor(context, remaining);
        final timeText = isAired
            ? 'Aired'
            : DateUtil.formatCompactCountdown(remaining);
        final label = showEpisode ? 'Ep $episode • $timeText' : timeText;

        final horizontalPad = overlay ? 5.5 : (compact ? 5.0 : 6.0);
        final verticalPad = overlay ? 2.0 : (compact ? 1.5 : 2.5);
        final fontSize = overlay ? 8.5 : (compact ? 8.5 : 9.5);
        final iconSize = overlay ? 10.0 : (compact ? 9.5 : 11.0);

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: verticalPad,
          ),
          decoration: BoxDecoration(
            color: overlay
                ? Colors.black.withValues(alpha: 0.78)
                : urgencyColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(overlay ? 4 : 5),
            border: Border.all(
              color: urgencyColor.withValues(alpha: overlay ? 0.65 : 0.34),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.schedule_rounded,
                size: iconSize,
                color: urgencyColor,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: overlay ? Colors.white : urgencyColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Prominent live-ticking banner for the Media Detail screen showing seconds
/// remaining and the exact local broadcast date and time.
class AiringCountdownBanner extends StatelessWidget {
  final int episode;
  final int? airingAt;
  final int? timeUntilAiring;
  final VoidCallback? onOpenSchedule;

  const AiringCountdownBanner({
    super.key,
    required this.episode,
    this.airingAt,
    this.timeUntilAiring,
    this.onOpenSchedule,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAiringAt = DateUtil.resolveAiringAtEpochSec(
      airingAt: airingAt,
      timeUntilAiring: timeUntilAiring,
    );
    final localDateTime = DateUtil.formatAiringLocalDateTime(resolvedAiringAt);

    return LiveAiringBuilder(
      airingAt: resolvedAiringAt ?? airingAt,
      timeUntilAiring: timeUntilAiring,
      tickSeconds: true,
      builder: (context, remaining, isAired) {
        final urgency = airingUrgencyFor(remaining);
        final urgencyColor = airingCountdownColor(context, remaining);
        final countdownText = DateUtil.formatDetailedCountdown(
          remaining,
          includeSeconds: true,
        );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color.lerp(context.appSurface, urgencyColor, 0.14)!,
                Color.lerp(context.appSurface, urgencyColor, 0.05)!,
              ],
            ),
            border: Border.all(
              color: urgencyColor.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: urgencyColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: urgencyColor.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(
                  urgency == AiringUrgency.imminent
                      ? Icons.live_tv_rounded
                      : Icons.schedule_rounded,
                  size: 20,
                  color: urgencyColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isAired
                                ? 'Episode $episode has aired!'
                                : 'Episode $episode airing in',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.style(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                        if (urgency == AiringUrgency.imminent && !isAired) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: urgencyColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'TODAY',
                              style: AppTypography.style(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                color: urgencyColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      countdownText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.style(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: urgencyColor,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (localDateTime.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        localDateTime,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.style(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onOpenSchedule != null) ...[
                const SizedBox(width: 6),
                TextButton(
                  onPressed: onOpenSchedule,
                  style: TextButton.styleFrom(
                    foregroundColor: urgencyColor,
                    backgroundColor: urgencyColor.withValues(alpha: 0.12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Schedule',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: urgencyColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: urgencyColor,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
