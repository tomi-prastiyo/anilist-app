import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/feedback/shimmer_loading.dart';
import '../../../shared/widgets/mankai_load_more_button.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../profile/presentation/profile_screen.dart';
import '../data/activity_repository.dart';
import 'widgets/activity_actions.dart';
import 'widgets/activity_card.dart';
import 'widgets/activity_feed_mixin.dart';
import 'widgets/activity_filter_toolbar.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  final int? userId;
  final bool isEmbedded;

  const ActivityScreen({
    super.key,
    this.userId,
    this.isEmbedded = false,
  });

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen>
    with ActivityFeedMixin {
  bool _isFollowing = true; // Default: Friends Only
  String? _activityType; // null = All, 'MEDIA_LIST', 'TEXT'
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 1;
  bool _hasNextPage = true;

  @override
  void initState() {
    super.initState();
    _isFollowing = ref.read(authControllerProvider) is Authenticated;
    initActivityFeedSync();
    _load(page: 1);
  }

  @override
  void didUpdateWidget(covariant ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _load(page: 1);
    }
  }

  Future<void> _load({required int page, bool reset = true}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _currentPage = 1;
      });
    } else {
      if (_isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final repo = ref.read(activityRepositoryProvider);
      final isAuthenticated = ref.read(authControllerProvider) is Authenticated;
      final effectiveFollowing = isAuthenticated && _isFollowing;
      final pageData = await repo.fetchActivities(
        page: page,
        userId: widget.userId,
        isFollowing: widget.userId == null ? effectiveFollowing : null,
        activityType: _activityType,
        includeAdult: ref.read(adultContentProvider),
      );
      final pageInfo = pageData['pageInfo'] as Map<String, dynamic>?;
      final list = (pageData['activities'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      if (mounted) {
        setState(() {
          if (reset) {
            activities = list;
          } else {
            activities.addAll(list);
          }
          _currentPage = page;
          _hasNextPage = pageInfo?['hasNextPage'] as bool? ?? false;
          _error = null;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (reset) _error = e.toString();
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _openUserProfile(int? authorId) {
    if (authorId == null) return;
    if (widget.userId == authorId) return;

    Navigator.of(context).push(
      AppPageRoute(page: ProfileScreen(userId: authorId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(adultContentProvider, (_, _) {
      _load(page: 1);
    });
    final auth = ref.watch(authControllerProvider);
    final titleLang = ref.watch(titleLanguageProvider);
    final accentColor = context.isAnimeTheme
        ? context.appAccent
        : (auth is Authenticated
            ? AppColors.getProfileAccentColor(auth.user.profileColor)
            : AppColors.brandBlue);
    final currentViewerId = auth is Authenticated ? auth.user.id : null;

    registerActivitySyncListeners(
      onExternalMutation: () => _load(page: 1),
    );

    final isAuthenticated = auth is Authenticated;
    final effectiveFollowing = isAuthenticated && _isFollowing;
    final canPostHere = isAuthenticated &&
        (widget.userId == null || widget.userId == currentViewerId);

    final feedBody = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: ActivityFilterToolbar(
            selectedType: _activityType,
            accentColor: accentColor,
            canPost: canPostHere,
            onSelectType: (nextType) {
              setState(() => _activityType = nextType);
              _load(page: 1);
            },
            onPostTap: () => openCreateStatus(
              accentColor: accentColor,
              activeActivityType: _activityType,
              onSwitchToTextAndReload: () {
                setState(() => _activityType = 'TEXT');
                _load(page: 1);
              },
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const ShimmerListCard(count: 5)
              : (_error != null && activities.isEmpty)
                  ? ErrorView(
                      message: _error!,
                      onRetry: () => _load(page: 1),
                    )
                  : RefreshIndicator(
                  onRefresh: () => _load(page: 1),
                  color: accentColor,
                  backgroundColor: context.appSurface,
                  child: activities.isEmpty
                      ? EmptyView(
                          title: widget.userId != null
                              ? 'No Activity Yet'
                              : (effectiveFollowing
                                  ? 'No Friends Activity Yet'
                                  : 'No Activity Found'),
                          subtitle: _activityType != null
                              ? 'Try switching back to All to see other activity updates.'
                              : (widget.userId != null
                                  ? 'This user has not posted any status or list updates yet.'
                                  : (effectiveFollowing
                                      ? 'Follow people on AniList or switch to Global to see updates!'
                                      : 'Check back later for recent updates.')),
                          icon: Icons.people_outline_rounded,
                          action: _activityType != null
                              ? TextButton(
                                  onPressed: () {
                                    setState(() => _activityType = null);
                                    _load(page: 1);
                                  },
                                  child: const Text('Show All Activities'),
                                )
                              : (widget.userId == null && effectiveFollowing)
                                  ? TextButton(
                                      onPressed: () {
                                        setState(() => _isFollowing = false);
                                        _load(page: 1);
                                      },
                                      child: const Text('Switch to Global Feed'),
                                    )
                                  : null,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                          itemCount: activities.length +
                              (_hasNextPage || activities.isNotEmpty ? 1 : 0),
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            if (index == activities.length) {
                              return MankaiLoadMoreButton(
                                label: 'Load More Activities',
                                hasMore: _hasNextPage,
                                isLoading: _isLoadingMore,
                                endLabel: 'No more activities ✨',
                                accentColor: accentColor,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                onPressed: () =>
                                    _load(page: _currentPage + 1, reset: false),
                              );
                            }

                            final item = activities[index];
                            final activityId = item['id'] as int?;
                            final authorId =
                                (item['user'] as Map<String, dynamic>?)?['id'] as int?;

                            return ActivityCard(
                              activity: item,
                              accentColor: accentColor,
                              currentViewerId: currentViewerId,
                              titleLanguage: titleLang,
                              onUserTap: () => _openUserProfile(authorId),
                              onLikeTap: () => toggleLikeAt(index),
                              onLikesCountTap: () => ActivityActions.openLikes(
                                context: context,
                                activity: item,
                              ),
                              onCommentsTap: () => ActivityActions.openComments(
                                context: context,
                                activity: item,
                                onReplyAdded: () => setState(() {
                                  item['replyCount'] =
                                      (item['replyCount'] as int? ?? 0) + 1;
                                }),
                              ),
                              onSubscribeTap: isAuthenticated
                                  ? () => toggleSubscriptionAt(index)
                                  : null,
                              onEditTap: () => openEditStatusAt(index, accentColor),
                              onDeleteTap: () => deleteActivityAt(index),
                              onCopyLinkTap: activityId != null
                                  ? () => ActivityActions.copyLink(context, activityId)
                                  : null,
                              onOpenWebTap: activityId != null
                                  ? () => ActivityActions.openInBrowser(activityId)
                                  : null,
                            ).animateEntrance(index: index);
                          },
                        ),
                      ),
        ),
      ],
    );

    if (widget.isEmbedded) {
      return feedBody;
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          isAuthenticated ? 'Activity' : 'Global Activity',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        bottom: !isAuthenticated
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: context.appInputSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: Row(
                      children: [
                        _buildAppBarSegment(
                          context,
                          label: 'Following',
                          selected: _isFollowing,
                          onTap: () {
                            if (!_isFollowing) {
                              setState(() => _isFollowing = true);
                              _load(page: 1);
                            }
                          },
                        ),
                        _buildAppBarSegment(
                          context,
                          label: 'Global',
                          selected: !_isFollowing,
                          onTap: () {
                            if (_isFollowing) {
                              setState(() => _isFollowing = false);
                              _load(page: 1);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      body: feedBody,
    );
  }

  Widget _buildAppBarSegment(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? context.appSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.08),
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
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? context.appTextPrimary : context.appTextSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
