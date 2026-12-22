import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/media_status_util.dart';
import '../../../../shared/image/app_avatar.dart';
import '../../../profile/presentation/profile_screen.dart';

class MediaMutualFriendsCard extends StatelessWidget {
  final List<Map<String, dynamic>> friends;
  final bool isAnime;

  const MediaMutualFriendsCard({
    super.key,
    required this.friends,
    this.isAnime = true,
  });

  String _formatStatusLabel(Map<String, dynamic> item) {
    final status = (item['status'] as String? ?? '').toUpperCase();
    final progress = item['progress'] as int? ?? 0;

    switch (status) {
      case 'CURRENT':
        final base = MediaStatusUtil.formatListStatusLabel(status, isManga: !isAnime);
        final unit = isAnime ? 'Ep' : 'Ch';
        return progress > 0 ? '$base • $unit $progress' : base;
      case 'COMPLETED':
      case 'PLANNING':
        return MediaStatusUtil.formatListStatusLabel(status, isManga: !isAnime);
      case 'PAUSED':
      case 'DROPPED':
        final base = MediaStatusUtil.formatListStatusLabel(status, isManga: !isAnime);
        return progress > 0 ? '$base • $progress' : base;
      default:
        return status.isNotEmpty ? status : 'Tracking';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (friends.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(AppSpacing.p16),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: context.isDark ? Colors.black.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: context.appAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.people_alt_rounded,
                      size: 16,
                      color: context.appAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Following Activity',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.appAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.appAccent.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '${friends.length} friends',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.appAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Horizontal List of Friend Cards
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: friends.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final friend = friends[index];
                final user = friend['user'] as Map<String, dynamic>?;
                final userId = user?['id'] as int?;
                final userName = user?['name'] as String? ?? 'User';
                final avatarUrl = user?['avatar']?['medium'] as String?;
                final statusColor = MediaStatusUtil.statusColor(
      friend['status'] as String?,
      fallback: AppColors.brandBlue,
    );
                final statusLabel = _formatStatusLabel(friend);
                final score = (friend['score'] as num?)?.toDouble() ?? 0.0;

                return Material(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      if (userId != null) {
                        HapticFeedback.lightImpact();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ProfileScreen(userId: userId),
                          ),
                        );
                      }
                    },
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 150, maxWidth: 235),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AppAvatar(imageUrl: avatarUrl, size: 36),
                              Positioned(
                                bottom: -2,
                                right: -2,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: context.appSurface, width: 2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                              Text(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: context.appTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                  if (score > 0) ...[
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded, size: 10, color: Color(0xFFF59E0B)),
                                          const SizedBox(width: 2),
                                          Text(
                                            score > 10 ? '${score.toInt()}%' : score.toStringAsFixed(1),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFF59E0B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
