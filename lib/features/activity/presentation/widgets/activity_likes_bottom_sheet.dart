import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/feedback/empty_view.dart';
import '../../../../shared/image/app_avatar.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../media_detail/presentation/media_detail_screen.dart';
import '../../../profile/presentation/profile_screen.dart';
import '../../data/activity_repository.dart';

class ActivityLikesBottomSheet extends ConsumerStatefulWidget {
  final int activityId;
  final Map<String, dynamic>? media;
  final String? activityStatus;
  final String? activityProgress;
  final String? activityText;
  final String? activityUserName;
  final List<Map<String, dynamic>>? initialLikes;

  const ActivityLikesBottomSheet({
    super.key,
    required this.activityId,
    this.media,
    this.activityStatus,
    this.activityProgress,
    this.activityText,
    this.activityUserName,
    this.initialLikes,
  });

  @override
  ConsumerState<ActivityLikesBottomSheet> createState() => _ActivityLikesBottomSheetState();
}

class _ActivityLikesBottomSheetState extends ConsumerState<ActivityLikesBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _likes = [];
  Map<String, dynamic>? _media;
  String? _activityStatus;
  String? _activityProgress;
  String? _activityText;
  String? _authorName;
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _media = widget.media;
    _activityStatus = widget.activityStatus;
    _activityProgress = widget.activityProgress;
    _activityText = widget.activityText;
    _authorName = widget.activityUserName;
    _likes = List<Map<String, dynamic>>.from(widget.initialLikes ?? const []);
    _isLoading = _likes.isEmpty;
    // Always fetch authoritative activity detail silently so fresh likes & follow badges stay up-to-date.
    _loadActivityDetails(silent: _likes.isNotEmpty);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadActivityDetails({bool silent = false}) async {
    if (!silent) {
      setState(() => _isLoading = true);
    }
    try {
      final repo = ref.read(activityRepositoryProvider);
      final detail = await repo.fetchActivityDetail(widget.activityId);
      if (detail != null && mounted) {
        final rawLikes = detail['likes'] as List?;
        final parsedLikes = rawLikes?.cast<Map<String, dynamic>>() ?? const [];
        final user = detail['user'] as Map<String, dynamic>?;

        setState(() {
          if (parsedLikes.isNotEmpty || !silent) {
            _likes = List<Map<String, dynamic>>.from(parsedLikes);
          }
          _media ??= detail['media'] as Map<String, dynamic>?;
          _activityStatus ??= detail['status'] as String?;
          _activityText ??= detail['text'] as String?;
          if (_activityProgress == null && detail['progress'] != null) {
            _activityProgress = '${detail['progress']}';
          }
          if (_authorName == null && user?['name'] != null) {
            _authorName = user!['name'] as String;
          }
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final filteredLikes = _searchQuery.trim().isEmpty
        ? _likes
        : _likes.where((u) {
            final name = (u['name'] as String? ?? '').toLowerCase();
            return name.contains(_searchQuery.trim().toLowerCase());
          }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: context.appBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.favoritePink.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        size: 16,
                        color: AppColors.favoritePink,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      'Liked by (${_likes.length})',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, size: 20, color: context.appTextSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

          // Media or Text Context Card
          if (_media != null)
            InkWell(
              onTap: () {
                final mediaId = _media!['id'] as int?;
                if (mediaId != null) {
                  Navigator.of(context).push(
                    AppPageRoute(page: MediaDetailScreen(mediaId: mediaId)),
                  );
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.appInputSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.appBorder),
                ),
                child: Row(
                  children: [
                    AppNetworkImage(
                      imageUrl: _media!['coverImage']?['medium'],
                      width: 36,
                      height: 48,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  _media!['type'] ?? 'MEDIA',
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                              if (_activityStatus != null && _activityStatus!.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '$_activityStatus ${_activityProgress ?? ''}'.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.scoreHigh,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _media!['title']?['userPreferred'] ??
                                _media!['title']?['romaji'] ??
                                _media!['title']?['english'] ??
                                '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: context.appTextPrimary,
                            ),
                          ),
                          if (_authorName != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              'Activity by $_authorName',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.appTextSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 20, color: context.appTextSecondary),
                  ],
                ),
              ),
            )
          else if (_activityText != null && _activityText!.trim().isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.appInputSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.appBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_authorName != null)
                    Text(
                      'Status by $_authorName',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  const SizedBox(height: 3),
                  Text(
                    _activityText!.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12,
                      color: context.appTextSecondary,
                    ),
                  ),
                ],
              ),
            ),

          if (_likes.length >= 6)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: TextStyle(fontSize: 13, color: context.appTextPrimary),
                decoration: InputDecoration(
                  hintText: 'Filter likers by username...',
                  hintStyle: TextStyle(fontSize: 12.5, color: context.appTextMuted),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.appTextMuted),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 16, color: context.appTextMuted),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  isDense: true,
                  filled: true,
                  fillColor: context.appInputSurface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.appBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.appBorder),
                  ),
                ),
              ),
            ),

          Divider(color: context.appBorder, height: 1),

          // Likers List
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: accent))
                : RefreshIndicator(
                    onRefresh: () => _loadActivityDetails(silent: false),
                    color: accent,
                    backgroundColor: context.appSurface,
                    child: filteredLikes.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 36),
                                child: EmptyView(
                                  title: _likes.isEmpty ? 'No likes yet' : 'No matching users',
                                  subtitle: _likes.isEmpty
                                      ? 'Be the first to like this activity!'
                                      : 'No liker matched "$_searchQuery".',
                                  icon: Icons.favorite_border_rounded,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                            itemCount: filteredLikes.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final user = filteredLikes[index];
                              final id = user['id'] as int;
                              final name = user['name'] as String? ?? 'User';
                              final avatar = user['avatar']?['medium'] as String?;
                              final isFollowing = user['isFollowing'] as bool? ?? false;
                              final isFollower = user['isFollower'] as bool? ?? false;

                              return InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).push(
                                    AppPageRoute(page: ProfileScreen(userId: id)),
                                  );
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: context.appInputSurface.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: context.appBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(1.5),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: accent.withValues(alpha: 0.4),
                                          ),
                                        ),
                                        child: AppAvatar(imageUrl: avatar, size: 38),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Overpass',
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: context.appTextPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isFollowing && isFollower)
                                        _relationBadge('Mutual', AppColors.scoreHigh)
                                      else if (isFollower)
                                        _relationBadge('Follows you', accent)
                                      else if (isFollowing)
                                        _relationBadge('Following', context.appTextSecondary),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: context.appTextMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _relationBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
