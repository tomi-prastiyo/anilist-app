import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/settings/content_settings_provider.dart';
import '../../../../shared/feedback/shimmer_loading.dart';
import '../../../../shared/widgets/mankai_load_more_button.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../activity/data/activity_repository.dart';
import '../../../activity/presentation/widgets/activity_actions.dart';
import '../../../activity/presentation/widgets/activity_card.dart';
import '../../../activity/presentation/widgets/activity_feed_mixin.dart';
import '../../../activity/presentation/widgets/activity_filter_toolbar.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../profile/presentation/profile_screen.dart';

class HomeActivityFeed extends ConsumerStatefulWidget {
  const HomeActivityFeed({super.key});

  @override
  ConsumerState<HomeActivityFeed> createState() => HomeActivityFeedState();
}

class HomeActivityFeedState extends ConsumerState<HomeActivityFeed>
    with ActivityFeedMixin {
  // Default to Following when authenticated; Guest Mode is Global-only.
  bool _isFollowing = true;
  String? _activityType; // null = All, 'MEDIA_LIST', 'TEXT'
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasNextPage = true;

  @override
  void initState() {
    super.initState();
    _isFollowing = ref.read(authControllerProvider) is Authenticated;
    initActivityFeedSync();
    loadActivities();
  }

  Future<void> loadActivities({int page = 1, bool reset = true}) async {
    final isAuthenticated = ref.read(authControllerProvider) is Authenticated;
    final effectiveFollowing = isAuthenticated && _isFollowing;
    if (!isAuthenticated && _isFollowing) {
      _isFollowing = false;
    }
    if (reset) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _hasNextPage = true;
      });
    }
    try {
      final repo = ref.read(activityRepositoryProvider);
      final data = await repo.fetchActivities(
        page: page,
        isFollowing: effectiveFollowing,
        activityType: _activityType,
        includeAdult: ref.read(adultContentProvider),
      );
      final pageInfo = data['pageInfo'] as Map<String, dynamic>?;
      final list = (data['activities'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (mounted) {
        setState(() {
          if (reset) {
            activities = list;
          } else {
            activities.addAll(list);
          }
          _currentPage = page;
          _hasNextPage = pageInfo?['hasNextPage'] as bool? ?? false;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _loadMoreActivities() async {
    if (_isLoadingMore || !_hasNextPage) return;
    HapticFeedback.lightImpact();
    setState(() => _isLoadingMore = true);
    await loadActivities(page: _currentPage + 1, reset: false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final titleLang = ref.watch(titleLanguageProvider);
    final accentColor = context.isAnimeTheme
        ? context.appAccent
        : (auth is Authenticated
            ? AppColors.getProfileAccentColor(auth.user.profileColor)
            : AppColors.brandBlue);
    final currentViewerId = auth is Authenticated ? auth.user.id : null;

    registerActivitySyncListeners(
      onExternalMutation: loadActivities,
    );

    ref.listen<bool>(adultContentProvider, (_, _) {
      loadActivities();
    });

    final isAuthenticated = auth is Authenticated;
    final effectiveFollowing = isAuthenticated && _isFollowing;
    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      final wasAuth = prev is Authenticated;
      final isNowAuth = next is Authenticated;
      if (wasAuth != isNowAuth) {
        setState(() => _isFollowing = isNowAuth);
        loadActivities();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MankaiSectionHeader(
          title: 'ACTIVITY',
          dotColor: context.appAccent,
          trailing: !isAuthenticated
              ? Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: context.appInputSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.appBorder),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.public_rounded,
                        size: 13,
                        color: context.appTextSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Global',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.appTextPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              : Container(
                  height: 28,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: context.appInputSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Row(
                    children: [
                      _buildFeedSegment(
                        context,
                        label: 'Following',
                        selected: _isFollowing,
                        onTap: () {
                          if (!_isFollowing) {
                            setState(() => _isFollowing = true);
                            loadActivities();
                          }
                        },
                      ),
                      _buildFeedSegment(
                        context,
                        label: 'Global',
                        selected: !_isFollowing,
                        onTap: () {
                          if (_isFollowing) {
                            setState(() => _isFollowing = false);
                            loadActivities();
                          }
                        },
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
          child: ActivityFilterToolbar(
            selectedType: _activityType,
            accentColor: accentColor,
            canPost: isAuthenticated,
            onSelectType: (nextType) {
              setState(() => _activityType = nextType);
              loadActivities();
            },
            onPostTap: () => openCreateStatus(
              accentColor: accentColor,
              activeActivityType: _activityType,
              onSwitchToTextAndReload: () {
                setState(() => _activityType = 'TEXT');
                loadActivities();
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoading)
          const ShimmerListCard(
            count: 3,
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.p16),
          )
        else if (activities.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16, vertical: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.appBorder),
              ),
              alignment: Alignment.center,
              child: Text(
                effectiveFollowing
                    ? 'No activity from followed users for this filter.\nTry switching to All or Global!'
                    : 'No global activity found for this filter.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: context.appTextSecondary,
                ),
              ),
            ),
          )
        else
          ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = activities[index];
              final activityId = item['id'] as int?;
              final userId = (item['user'] as Map<String, dynamic>?)?['id'] as int?;
              return ActivityCard(
                activity: item,
                accentColor: accentColor,
                currentViewerId: currentViewerId,
                titleLanguage: titleLang,
                onUserTap: () {
                  if (userId != null) {
                    Navigator.of(context).push(
                      AppPageRoute(page: ProfileScreen(userId: userId)),
                    );
                  }
                },
                onLikeTap: () => toggleLikeAt(index),
                onLikesCountTap: () => ActivityActions.openLikes(
                  context: context,
                  activity: item,
                ),
                onCommentsTap: () => ActivityActions.openComments(
                  context: context,
                  activity: item,
                  onReplyAdded: () => setState(() {
                    item['replyCount'] = (item['replyCount'] as int? ?? 0) + 1;
                  }),
                ),
                onSubscribeTap:
                    isAuthenticated ? () => toggleSubscriptionAt(index) : null,
                onEditTap: () => openEditStatusAt(index, accentColor),
                onDeleteTap: () => deleteActivityAt(index),
                onCopyLinkTap: activityId != null
                    ? () => ActivityActions.copyLink(context, activityId)
                    : null,
                onOpenWebTap: activityId != null
                    ? () => ActivityActions.openInBrowser(activityId)
                    : null,
              );
            },
          ),
        if (activities.isNotEmpty)
          MankaiLoadMoreButton(
            label: 'Load More Activities',
            hasMore: _hasNextPage,
            isLoading: _isLoadingMore,
            endLabel: 'No more activities ✨',
            accentColor: accentColor,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.p16,
              vertical: 12,
            ),
            onPressed: _loadMoreActivities,
          ),
      ],
    );
  }

  Widget _buildFeedSegment(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? context.appSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: context.isDark ? 0.3 : 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  )
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? context.appTextPrimary : context.appTextSecondary,
          ),
        ),
      ),
    );
  }
}
