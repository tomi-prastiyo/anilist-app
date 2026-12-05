import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/mal_api_client.dart';
import '../../data/mal_models.dart';
import '../mal_addon_controller.dart';

final malMediaStatsProvider = FutureProvider.autoDispose
    .family<MalMediaStats?, ({bool isManga, int malId})>((ref, args) async {
  if (args.malId <= 0) return null;
  final client = ref.watch(malApiClientProvider);
  return client.fetchMediaStats(isManga: args.isManga, malId: args.malId);
});

Future<void> _openMalPage(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

String _formatCompactMembers(int? count) {
  if (count == null || count <= 0) return '-';
  if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
  if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
  return '$count';
}

/// Compact MAL score pill rendered next to AniList [ScoreBadge] when MAL Add-on is enabled.
class MalDualScoreBadge extends ConsumerWidget {
  final int? malId;
  final bool isManga;

  const MalDualScoreBadge({
    super.key,
    required this.malId,
    required this.isManga,
  });

  static const Color _malBlue = Color(0xFF2E51A2);
  static const Color _malBlueLight = Color(0xFF8DB2FF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(malAddonControllerProvider.select((s) => s.enabled));
    final id = malId;
    if (!enabled || id == null || id <= 0) return const SizedBox.shrink();

    final asyncStats = ref.watch(
      malMediaStatsProvider((isManga: isManga, malId: id)),
    );
    final stats = asyncStats.valueOrNull;
    if (stats == null || stats.mean == null) return const SizedBox.shrink();

    final isDark = context.isDark;
    final fg = isDark ? _malBlueLight : _malBlue;
    final rankSuffix = stats.rank != null ? ' • #${stats.rank}' : '';

    return GestureDetector(
      onTap: () => _openMalPage(stats.malWebUrl),
      child: Container(
        key: const ValueKey('mal_dual_score_badge'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.p6,
          vertical: AppSpacing.p2,
        ),
        decoration: BoxDecoration(
          color: _malBlue.withValues(alpha: isDark ? 0.24 : 0.14),
          borderRadius: AppSpacing.borderRadius4,
          border: Border.all(
            color: fg.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'MAL',
              style: TextStyle(
                color: fg,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 3),
            Icon(Icons.star_rounded, size: 12, color: fg),
            const SizedBox(width: 1.5),
            Text(
              '${stats.mean!.toStringAsFixed(2)}$rankSuffix',
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Community score comparison card (AniList vs MyAnimeList) shown in Overview
/// when the MAL Add-on is enabled and the media has an `idMal`.
class MalStatsComparisonCard extends ConsumerWidget {
  final int? malId;
  final bool isManga;
  final double? anilistAverageScore;

  const MalStatsComparisonCard({
    super.key,
    required this.malId,
    required this.isManga,
    this.anilistAverageScore,
  });

  static const Color _malBlue = Color(0xFF2E51A2);
  static const Color _malBlueLight = Color(0xFF8DB2FF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(malAddonControllerProvider.select((s) => s.enabled));
    final id = malId;
    if (!enabled || id == null || id <= 0) return const SizedBox.shrink();

    final asyncStats = ref.watch(
      malMediaStatsProvider((isManga: isManga, malId: id)),
    );
    final stats = asyncStats.valueOrNull;
    if (stats == null) return const SizedBox.shrink();

    final isDark = context.isDark;
    final malFg = isDark ? _malBlueLight : _malBlue;
    final aniLabel = anilistAverageScore != null && anilistAverageScore! > 0
        ? '${anilistAverageScore!.round()}%'
        : '-';
    final malMeanLabel =
        stats.mean != null ? '${stats.mean!.toStringAsFixed(2)} / 10' : '-';
    final rankLabel = stats.rank != null ? '#${stats.rank}' : '-';
    final membersLabel = _formatCompactMembers(stats.numListUsers);

    return Container(
      key: const ValueKey('mal_stats_comparison_card'),
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _malBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  'MAL',
                  style: AppTypography.style(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: malFg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dual Community Score',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => _openMalPage(stats.malWebUrl),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open MAL',
                        style: AppTypography.style(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: malFg,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.open_in_new_rounded, size: 12, color: malFg),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricBox(
                  label: 'AniList',
                  value: aniLabel,
                  color: context.appAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  label: 'MAL Mean',
                  value: malMeanLabel,
                  color: malFg,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  label: 'MAL Rank',
                  value: rankLabel,
                  color: AppColors.statusCompleted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  label: 'Members',
                  value: membersLabel,
                  color: context.appTextSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        color: context.appInputSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appBorder.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.style(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: context.appTextMuted,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.style(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
