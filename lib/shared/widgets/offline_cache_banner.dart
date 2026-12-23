import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_util.dart';

/// Compact banner shown when displaying stale offline cached data with a Retry button.
class OfflineCacheBanner extends StatelessWidget {
  final int? cachedAtEpochSec;
  final VoidCallback onRetry;

  const OfflineCacheBanner({
    super.key,
    this.cachedAtEpochSec,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final timestampText = cachedAtEpochSec != null && cachedAtEpochSec! > 0
        ? DateUtil.timeAgo(cachedAtEpochSec)
        : null;
    final message = (timestampText != null && timestampText.isNotEmpty)
        ? 'Offline • Cached list ($timestampText)'
        : 'Offline • Showing cached list';

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 6),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.scoreMedium.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.scoreMedium.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 16,
            color: AppColors.scoreMedium,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: context.appTextPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.scoreMedium,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            child: const Text(
              'Retry',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
