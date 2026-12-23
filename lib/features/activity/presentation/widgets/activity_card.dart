import 'package:flutter/material.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/utils/clipboard_util.dart';
import '../../../../core/utils/date_util.dart';
import '../../../../core/utils/text_util.dart';
import '../../../../core/widgets/anilist_bio_widget.dart';
import '../../../../shared/image/app_avatar.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../media_detail/presentation/media_detail_screen.dart';

/// Unified activity card used across both [HomeActivityFeed] and [ActivityScreen].
class ActivityCard extends StatelessWidget {
  final Map<String, dynamic> activity;
  final Color accentColor;
  final int? currentViewerId;
  final bool compact;
  final String titleLanguage;
  final VoidCallback onUserTap;
  final VoidCallback onLikeTap;
  final VoidCallback onLikesCountTap;
  final VoidCallback onCommentsTap;
  final VoidCallback? onSubscribeTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onDeleteTap;
  final VoidCallback? onCopyLinkTap;
  final VoidCallback? onOpenWebTap;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.accentColor,
    required this.currentViewerId,
    required this.onUserTap,
    required this.onLikeTap,
    required this.onLikesCountTap,
    required this.onCommentsTap,
    this.onSubscribeTap,
    this.onEditTap,
    this.onDeleteTap,
    this.onCopyLinkTap,
    this.onOpenWebTap,
    this.compact = false,
    this.titleLanguage = 'ROMAJI',
  });

  @override
  Widget build(BuildContext context) {
    final activityId = activity['id'] as int?;
    final user = activity['user'] as Map<String, dynamic>?;
    final userId = user?['id'] as int?;
    final avatarUrl = user?['avatar']?['medium'] as String?;
    final userName = user?['name'] as String? ?? 'Anonymous';
    final type = activity['__typename'] as String?;
    final isText = type == 'TextActivity' ||
        (activity['media'] == null &&
            (activity['text'] != null || activity['textHtml'] != null));
    final isLiked = activity['isLiked'] as bool? ?? false;
    final isSubscribed = activity['isSubscribed'] as bool? ?? false;
    final likeCount = activity['likeCount'] as int? ?? 0;
    final likes = (activity['likes'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final replyCount = activity['replyCount'] as int? ?? 0;
    final createdAt = activity['createdAt'] as int?;
    final isOwner =
        currentViewerId != null && userId != null && userId == currentViewerId;

    final rawText = activity['text'] as String? ?? '';
    final rawHtml = activity['textHtml'] as String?;

    final media = activity['media'] as Map<String, dynamic>?;
    final mediaId = media?['id'] as int?;
    final mediaFormat = media?['format'] as String?;
    final bannerOrCover =
        (media?['bannerImage'] ?? media?['coverImage']?['large']) as String?;
    final coverImage =
        (media?['coverImage']?['large'] ?? media?['coverImage']?['medium'])
            as String?;
    final mediaTitle = media != null
        ? TextUtil.getPreferredTitle(media['title'], preference: titleLanguage)
        : '';

    final showLikesPreview = likeCount > 0 || likes.isNotEmpty;
    final hasMenu = activityId != null ||
        showLikesPreview ||
        onSubscribeTap != null ||
        (isOwner && isText && onEditTap != null) ||
        (isOwner && onDeleteTap != null);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.isYuYuYu
              ? accentColor.withValues(alpha: 0.22)
              : context.appBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Author Header + Action Menu
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: InkWell(
                  onTap: onUserTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                          ),
                          child: AppAvatar(imageUrl: avatarUrl, size: 34),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: userName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: accentColor,
                                            ),
                                          ),
                                          if (!isText) ...[
                                            TextSpan(
                                              text:
                                                  ' ${activity['status'] ?? 'updated'}',
                                              style: TextStyle(
                                                fontSize: 12.2,
                                                color: context.appTextSecondary,
                                              ),
                                            ),
                                            if (activity['progress'] != null)
                                              TextSpan(
                                                text: ' ${activity['progress']}',
                                                style: TextStyle(
                                                  fontSize: 12.2,
                                                  fontWeight: FontWeight.w800,
                                                  color: context.isYuYuYu
                                                      ? YuYuYuAssets.shinjuGold
                                                      : accentColor,
                                                ),
                                              ),
                                          ],
                                        ],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isText) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: accentColor.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        'Status',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    DateUtil.timeAgo(createdAt),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: context.appTextMuted,
                                    ),
                                  ),
                                  if (isSubscribed) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.notifications_active_rounded,
                                      size: 11.5,
                                      color: accentColor,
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
              ),
              if (hasMenu)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 165),
                  iconSize: 18,
                  color: context.appSurface,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: context.appTextMuted,
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'likes':
                        onLikesCountTap();
                        break;
                      case 'subscribe':
                        onSubscribeTap?.call();
                        break;
                      case 'edit':
                        onEditTap?.call();
                        break;
                      case 'copy_text':
                        ClipboardUtil.copy(
                          context,
                          TextUtil.stripHtml(rawText),
                          label: 'post text',
                        );
                        break;
                      case 'copy':
                        onCopyLinkTap?.call();
                        break;
                      case 'web':
                        onOpenWebTap?.call();
                        break;
                      case 'delete':
                        onDeleteTap?.call();
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    if (showLikesPreview)
                      PopupMenuItem(
                        value: 'likes',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.favorite_rounded,
                              size: 16,
                              color: AppColors.favoritePink,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'View likes (${likeCount > 0 ? likeCount : likes.length})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (onSubscribeTap != null)
                      PopupMenuItem(
                        value: 'subscribe',
                        child: Row(
                          children: [
                            Icon(
                              isSubscribed
                                  ? Icons.notifications_off_outlined
                                  : Icons.notifications_active_outlined,
                              size: 16,
                              color: accentColor,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isSubscribed ? 'Unsubscribe replies' : 'Subscribe replies',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    if (isOwner && isText && onEditTap != null)
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 16, color: accentColor),
                            const SizedBox(width: 8),
                            const Text(
                              'Edit status',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    if (isText && rawText.trim().isNotEmpty)
                      PopupMenuItem(
                        value: 'copy_text',
                        child: Row(
                          children: [
                            Icon(Icons.notes_rounded, size: 16, color: context.appTextSecondary),
                            const SizedBox(width: 8),
                            const Text(
                              'Copy text',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    if (onCopyLinkTap != null)
                      PopupMenuItem(
                        value: 'copy',
                        child: Row(
                          children: [
                            Icon(Icons.copy_rounded, size: 16, color: context.appTextSecondary),
                            const SizedBox(width: 8),
                            const Text(
                              'Copy AniList link',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    if (onOpenWebTap != null)
                      PopupMenuItem(
                        value: 'web',
                        child: Row(
                          children: [
                            Icon(Icons.open_in_new_rounded, size: 16, color: context.appTextSecondary),
                            const SizedBox(width: 8),
                            const Text(
                              'Open on AniList',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    if (isOwner && onDeleteTap != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: AppColors.statusDropped,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Delete activity',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.statusDropped,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),

          // 2. Activity Body (Rich Status Markdown / HTML or Media Card)
          if (isText) ...[
            if (rawText.trim().isNotEmpty || (rawHtml?.trim().isNotEmpty ?? false)) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.appInputSurface.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: context.appBorder.withValues(alpha: 0.85),
                  ),
                ),
                child: AniListBioWidget(
                  bio: rawText,
                  bioHtml: rawHtml,
                  accentColor: accentColor,
                  alwaysExpanded: true,
                ),
              ),
            ],
          ] else if (media != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: mediaId == null
                  ? null
                  : () {
                      Navigator.of(context).push(
                        AppPageRoute(
                          page: MediaDetailScreen(mediaId: mediaId),
                        ),
                      );
                    },
              borderRadius: BorderRadius.circular(11),
              child: Container(
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.appBackground,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: context.appBorder),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (bannerOrCover != null)
                      Opacity(
                        opacity: context.isDark ? 0.24 : 0.14,
                        child: AppNetworkImage(
                          imageUrl: bannerOrCover,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            context.appBackground.withValues(alpha: 0.93),
                            context.appBackground.withValues(alpha: 0.62),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(7),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(7),
                            child: AppNetworkImage(
                              imageUrl: coverImage,
                              width: 46,
                              height: 64,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (mediaFormat != null && mediaFormat.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accentColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      mediaFormat.replaceAll('_', ' '),
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                ],
                                Text(
                                  mediaTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.8,
                                    height: 1.18,
                                    color: context.appTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: context.appTextMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 10),

          // 3. Unified Footer Action Pills
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: isLiked
                      ? AppColors.statusBehind.withValues(alpha: 0.14)
                      : context.appInputSurface.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isLiked
                        ? AppColors.statusBehind.withValues(alpha: 0.4)
                        : context.appBorder.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onLikeTap,
                      borderRadius:
                          const BorderRadius.horizontal(left: Radius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(9, 5, 4, 5),
                        child: Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 15,
                          color: isLiked
                              ? AppColors.statusBehind
                              : context.appTextSecondary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onLikesCountTap,
                      borderRadius:
                          const BorderRadius.horizontal(right: Radius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(3, 5, 9, 5),
                        child: Text(
                          '$likeCount',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isLiked
                                ? AppColors.statusBehind
                                : context.appTextSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: context.appInputSurface.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onCommentsTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: context.appBorder.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 14.5,
                          color: context.appTextSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          replyCount > 0 ? '$replyCount' : 'Reply',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (onSubscribeTap != null) ...[
                const Spacer(),
                Material(
                  color: isSubscribed
                      ? accentColor.withValues(alpha: 0.14)
                      : context.appInputSurface.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onSubscribeTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSubscribed
                              ? accentColor.withValues(alpha: 0.45)
                              : context.appBorder.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Icon(
                        isSubscribed
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        size: 14.5,
                        color: isSubscribed ? accentColor : context.appTextMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // 4. Tappable "Liked by ..." preview strip with liker avatars & names
          if (showLikesPreview) ...[
            const SizedBox(height: 8),
            _buildLikesPreviewStrip(context, likes, likeCount),
          ],
        ],
      ),
    );
  }

  Widget _buildLikesPreviewStrip(
    BuildContext context,
    List<Map<String, dynamic>> likes,
    int likeCount,
  ) {
    final total = likeCount > likes.length ? likeCount : likes.length;
    final visibleLikers = likes.take(3).toList();
    final firstName =
        visibleLikers.isNotEmpty ? (visibleLikers[0]['name'] as String?) : null;
    final secondName =
        visibleLikers.length >= 2 ? (visibleLikers[1]['name'] as String?) : null;

    final String summaryText;
    if (firstName != null && firstName.isNotEmpty) {
      if (total == 1) {
        summaryText = 'Liked by $firstName';
      } else if (total == 2 && secondName != null && secondName.isNotEmpty) {
        summaryText = 'Liked by $firstName & $secondName';
      } else {
        final others = total - 1;
        summaryText = 'Liked by $firstName & $others ${others == 1 ? 'other' : 'others'}';
      }
    } else {
      summaryText = 'Liked by $total ${total == 1 ? 'person' : 'people'} • Tap to view';
    }

    return InkWell(
      key: const ValueKey('activity_likes_preview'),
      onTap: onLikesCountTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5.5),
        decoration: BoxDecoration(
          color: AppColors.favoritePink.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.favoritePink.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            if (visibleLikers.isNotEmpty) ...[
              SizedBox(
                width: 20.0 + (visibleLikers.length - 1) * 13.0,
                height: 20,
                child: Stack(
                  children: [
                    for (var i = 0; i < visibleLikers.length; i++)
                      Positioned(
                        left: i * 13.0,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.appSurface,
                              width: 1.5,
                            ),
                          ),
                          child: AppAvatar(
                            imageUrl: visibleLikers[i]['avatar']?['medium'] as String?,
                            size: 17,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
            ] else ...[
              const Icon(
                Icons.favorite_rounded,
                size: 13,
                color: AppColors.favoritePink,
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                summaryText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.appTextSecondary,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 15,
              color: context.appTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
