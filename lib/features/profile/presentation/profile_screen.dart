import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/madoka_assets.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/clipboard_util.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/state/favourite_sync_store.dart';
import '../../../shared/widgets/mankai_motifs.dart';
import '../../../shared/widgets/notification_bell_button.dart';
import '../../activity/presentation/activity_screen.dart';
import '../../anime_songs/presentation/anime_songs_screen.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_list/presentation/media_list_screen.dart';
import '../../oath/presentation/oath_certificate_screen.dart';
import '../../oath/presentation/oath_provider.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../wrapped/presentation/wrapped_screen.dart';
import '../data/profile_repository.dart';
import 'anilist_profile_media_webview_screen.dart';
import 'user_follows_screen.dart';
import 'widgets/profile_favorites_tab.dart';
import 'widgets/profile_stats_tab.dart';
import 'widgets/reorder_favorites_sheet.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final int? userId;
  final String? userName;

  const ProfileScreen({
    super.key,
    this.userId,
    this.userName,
  });

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  Map<String, dynamic>? _userProfile;
  bool _isLoading = true;
  String? _errorMessage;

  int _followingCount = 0;
  int _followersCount = 0;
  bool _isFollowing = false;
  bool _isFollower = false;
  bool _waitingForExternalProfileMediaEdit = false;
  String? _pendingPrevAvatar;
  String? _pendingPrevBanner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    _loadProfile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _waitingForExternalProfileMediaEdit) {
      _waitingForExternalProfileMediaEdit = false;
      final prevAvatar = _pendingPrevAvatar;
      final prevBanner = _pendingPrevBanner;
      _pendingPrevAvatar = null;
      _pendingPrevBanner = null;
      _syncAfterProfileMediaEdit(
        prevAvatar: prevAvatar,
        prevBanner: prevBanner,
      );
    }
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId || oldWidget.userName != widget.userName) {
      _loadProfile();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  bool _isOwnProfile(dynamic authUser) {
    if (widget.userId == null && widget.userName == null) return true;
    if (authUser != null) {
      if (widget.userId != null && widget.userId == authUser.id) return true;
      if (widget.userName != null && widget.userName == authUser.name) return true;
    }
    return false;
  }

  Future<void> _loadProfile({bool silent = false}) async {
    final auth = ref.read(authControllerProvider);
    final authUser = auth is Authenticated ? auth.user : null;
    final isOwn = _isOwnProfile(authUser);

    // If viewing own profile and not signed in, show unauthenticated empty state
    if (isOwn && authUser == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final repo = ref.read(profileRepositoryProvider);
      final targetUserId = widget.userId ?? (isOwn ? authUser?.id : null);
      final targetUserName = widget.userName ?? (isOwn ? authUser?.name : null);

      final profile = await repo.fetchUserProfile(
        userId: targetUserId,
        userName: targetUserName,
      );

      final profileId = profile['id'] as int? ?? targetUserId;
      Map<String, int> counts = {'following': 0, 'followers': 0};
      if (profileId != null && profileId > 0) {
        counts = await repo.fetchFollowCounts(userId: profileId);
      }

      if (mounted) {
        setState(() {
          _userProfile = profile;
          _isFollowing = profile['isFollowing'] as bool? ?? false;
          _isFollower = profile['isFollower'] as bool? ?? false;
          _followingCount = counts['following'] ?? 0;
          _followersCount = counts['followers'] ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _toggleFollow() async {
    if (_userProfile == null) return;
    HapticFeedback.lightImpact();
    final previousStatus = _isFollowing;
    final previousFollowers = _followersCount;

    setState(() {
      _isFollowing = !previousStatus;
      _followersCount = _isFollowing ? previousFollowers + 1 : (previousFollowers > 0 ? previousFollowers - 1 : 0);
    });

    try {
      final repo = ref.read(profileRepositoryProvider);
      final targetId = _userProfile!['id'] as int;
      final newStatus = await repo.toggleFollow(targetId);
      if (mounted) {
        setState(() => _isFollowing = newStatus);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isFollowing = previousStatus;
          _followersCount = previousFollowers;
        });
      }
    }
  }

  void _openFollowsScreen(int tab) {
    final profileId = _userProfile?['id'] as int? ?? widget.userId;
    final profileName = _userProfile?['name'] as String? ?? widget.userName ?? 'User';
    if (profileId == null) return;

    Navigator.of(context).push(
      AppPageRoute(
        page: UserFollowsScreen(
          userId: profileId,
          userName: profileName,
          initialTab: tab,
        ),
      ),
    );
  }

  Future<void> _syncAfterProfileMediaEdit({
    String? prevAvatar,
    String? prevBanner,
  }) async {
    if (!mounted) return;
    if (prevAvatar != null && prevAvatar.isNotEmpty) {
      await CachedNetworkImage.evictFromCache(prevAvatar);
    }
    if (prevBanner != null && prevBanner.isNotEmpty) {
      await CachedNetworkImage.evictFromCache(prevBanner);
    }
    if (!mounted) return;
    await ref.read(authControllerProvider.notifier).refreshViewer();
    if (!mounted) return;
    await _loadProfile(silent: false);
  }

  Future<void> _openEditAvatarAndBanner() async {
    final prevAvatar = _userProfile?['avatar']?['large'] as String?;
    final prevBanner = _userProfile?['bannerImage'] as String?;

    _waitingForExternalProfileMediaEdit = true;
    _pendingPrevAvatar = prevAvatar;
    _pendingPrevBanner = prevBanner;

    bool launched = false;
    try {
      launched = await launchUrl(
        Uri.parse(ApiConstants.anilistSettingsUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }

    if (launched) return;

    _waitingForExternalProfileMediaEdit = false;
    _pendingPrevAvatar = null;
    _pendingPrevBanner = null;
    if (!mounted) return;

    await Navigator.of(context).push<bool>(
      AppPageRoute(
        page: const AniListProfileMediaWebViewScreen(),
      ),
    );
    await _syncAfterProfileMediaEdit(
      prevAvatar: prevAvatar,
      prevBanner: prevBanner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final activeHeroine = ref.watch(yuyuyuHeroineProvider);
    final activePripriAgent = ref.watch(pripriAgentProvider);
    final activeMadoka = ref.watch(madokaCharacterProvider);
    final themeBrightness = Theme.of(context).brightness;
    final themePalette = context.appPalette;
    final statsThemeKey = ValueKey(
      'stats_${themeMode.name}_${activeHeroine.id}_${activePripriAgent.id}_${activeMadoka.id}_${themeBrightness.name}',
    );
    final isAuthenticated = auth is Authenticated;
    final authUser = isAuthenticated ? auth.user : null;
    final isOwn = _isOwnProfile(authUser);

    ref.watch(favoritesRevisionProvider);
    ref.listen<int>(favoritesRevisionProvider, (prev, next) {
      if (mounted && isOwn && isAuthenticated) {
        _loadProfile(silent: true);
      }
    });

    // Unauthenticated viewing own profile
    if (isOwn && !isAuthenticated) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          title: const Text('Profile'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () {
                Navigator.of(context).push(
                  AppPageRoute(page: const SettingsScreen()),
                );
              },
            ),
          ],
        ),
        body: EmptyView(
          title: 'Sign in to see your profile',
          subtitle: 'View your anime & manga stats, favorites, friends, and personal activity.',
          icon: Icons.person_outline_rounded,
          action: Builder(
            builder: (context) {
              final ctaColor =
                  context.isAnimeTheme ? context.appAccent : AppColors.brandBlue;
              return ElevatedButton(
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ctaColor,
                  foregroundColor: AppColors.foregroundOn(ctaColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Sign In with AniList'),
              );
            },
          ),
        ),
      );
    }

    if (_errorMessage != null && _userProfile == null) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(title: const Text('Profile')),
        body: ErrorView(
          message: _errorMessage!,
          onRetry: _loadProfile,
        ),
      );
    }

    final userName = _userProfile?['name'] as String? ?? (isOwn ? authUser?.name : (widget.userName ?? 'User'));
    final userAvatar = _userProfile?['avatar']?['large'] as String? ?? (isOwn ? authUser?.avatarUrl : null);
    final userBanner = _userProfile?['bannerImage'] as String? ?? (isOwn ? authUser?.bannerUrl : null);
    final accentColor = context.isAnimeTheme
        ? context.appAccent
        : (isOwn
            ? AppColors.getProfileAccentColor(authUser?.profileColor)
            : AppColors.brandBlue);
    final profileId = _userProfile?['id'] as int? ?? (isOwn ? authUser?.id : widget.userId);

    // Stats
    final stats = _userProfile?['statistics']?['anime'] as Map<String, dynamic>?;
    final mangaStats = _userProfile?['statistics']?['manga'] as Map<String, dynamic>?;
    final count = stats?['count'] as int? ?? 0;
    final minutes = stats?['minutesWatched'] as int? ?? 0;
    final days = (minutes / (60 * 24)).toStringAsFixed(1);
    final meanScore = (stats?['meanScore'] as num?)?.toDouble() ?? 0.0;
    final stdDev = (stats?['standardDeviation'] as num?)?.toDouble() ?? 0.0;
    final episodes = stats?['episodesWatched'] as int? ?? 0;
    final animeStatuses = (stats?['statuses'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final scoreList = (stats?['scores'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final formatList = (stats?['formats'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final genreList = (stats?['genres'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final mangaCount = mangaStats?['count'] as int? ?? 0;
    final mangaChapters = mangaStats?['chaptersRead'] as int? ?? 0;
    final mangaVolumes = mangaStats?['volumesRead'] as int? ?? 0;
    final mangaMeanScore = (mangaStats?['meanScore'] as num?)?.toDouble() ?? 0.0;
    final mangaStatuses = (mangaStats?['statuses'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final mangaScores = (mangaStats?['scores'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final mangaGenres = (mangaStats?['genres'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final about = _userProfile?['about'] as String?;
    final aboutHtml = _userProfile?['aboutHtml'] as String?;

    // Favourites
    final favs = _userProfile?['favourites'] as Map<String, dynamic>?;
    final rawFavAnime = (favs?['anime']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final rawFavManga = (favs?['manga']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final rawFavCharacters = (favs?['characters']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final rawFavStaff = (favs?['staff']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final rawFavStudios = (favs?['studios']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final favSync = ref.watch(favouriteSyncStoreProvider);
    final favAnime = isOwn ? favSync.applyToList(FavouriteKind.anime, rawFavAnime) : rawFavAnime;
    final favManga = isOwn ? favSync.applyToList(FavouriteKind.manga, rawFavManga) : rawFavManga;
    final favCharacters = isOwn ? favSync.applyToList(FavouriteKind.character, rawFavCharacters) : rawFavCharacters;
    final favStaff = isOwn ? favSync.applyToList(FavouriteKind.staff, rawFavStaff) : rawFavStaff;
    final favStudios = isOwn ? favSync.applyToList(FavouriteKind.studio, rawFavStudios) : rawFavStudios;

    final canPop = Navigator.of(context).canPop();
    final showBackButton = !isOwn || canPop;

    return Scaffold(
      backgroundColor: context.appBackground,
      body: MankaiAmbientScaffoldBody(
        child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 245,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: context.appBackground,
            title: innerBoxIsScrolled
                ? Row(
                    children: [
                      if (userAvatar != null) ...[
                        ClipOval(
                          child: AppNetworkImage(
                            imageUrl: userAvatar,
                            width: 28,
                            height: 28,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          userName ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  )
                : null,
            leading: showBackButton
                ? IconButton(
                    tooltip: 'Back',
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
            actions: isOwn
                ? [
                    const NotificationBellButton(darkBackdrop: true),
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: const Icon(Icons.settings_outlined, color: Colors.white, size: 18),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          AppPageRoute(page: const SettingsScreen()),
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                  ]
                : null,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Banner Image (falls back to official YuYuYu artwork when user has no custom banner)
                  if (userBanner != null)
                    AppNetworkImage(imageUrl: userBanner, borderRadius: BorderRadius.zero)
                  else if (context.isYuYuYu)
                    Builder(
                      builder: (context) {
                        final backdrop = YuYuYuAssets.backdropFor(activeHeroine);
                        return MankaiBackdropImage(
                          assetPath: backdrop.assetPath,
                          alignment: backdrop.alignment,
                        );
                      },
                    )
                  else if (context.isPrincessPrincipal)
                    MankaiBackdropImage(
                      assetPath: activePripriAgent.heroBackdropAsset,
                      alignment: const Alignment(0.15, -0.40),
                    )
                  else if (context.isMadoka)
                    MankaiBackdropImage(
                      assetPath: activeMadoka.heroBackdropAsset,
                      alignment: const Alignment(0.18, -0.35),
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF0E2238), Color(0xFF162A44)],
                        ),
                      ),
                    ),
                  // Dark Multi-stop Gradient Scrim (includes top scrim for status bar legibility)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.48),
                          Colors.black.withValues(alpha: 0.12),
                          Colors.black.withValues(alpha: 0.45),
                          Colors.black.withValues(alpha: 0.85),
                        ],
                        stops: const [0.0, 0.28, 0.65, 1.0],
                      ),
                    ),
                  ),

                  // Edit Banner CTA (own authenticated profile)
                  if (isOwn && isAuthenticated)
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 10,
                      left: showBackButton ? 58 : 14,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _openEditAvatarAndBanner,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_camera_outlined,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Edit Banner',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // User Info Area (Overlapping Banner)
                  Positioned(
                    bottom: 10,
                    left: 16,
                    right: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Circular Pop-out Avatar (+ Edit Avatar badge on own profile)
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 86,
                              height: 86,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.isAnimeTheme
                                      ? context.appSecondaryAccent
                                          .withValues(alpha: 0.85)
                                      : context.appSurface,
                                  width: context.isAnimeTheme ? 3.0 : 3.5,
                                ),
                                color: context.appSurface,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                  if (context.isAnimeTheme)
                                    BoxShadow(
                                      color: context.appAccent.withValues(alpha: 0.35),
                                      blurRadius: 14,
                                    )
                                  else
                                    BoxShadow(
                                      color: accentColor.withValues(alpha: 0.35),
                                      blurRadius: 10,
                                    ),
                                ],
                              ),
                              child: ClipOval(
                                child: userAvatar != null
                                    ? AppNetworkImage(imageUrl: userAvatar, fit: BoxFit.cover)
                                    : Icon(Icons.person, size: 40, color: context.appTextSecondary),
                              ),
                            ),
                            if (isOwn && isAuthenticated)
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Semantics(
                                  label: 'Edit Avatar',
                                  button: true,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _openEditAvatarAndBanner,
                                      customBorder: const CircleBorder(),
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: accentColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: context.appSurface,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.45),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.camera_alt_rounded,
                                          size: 13,
                                          color: AppColors.foregroundOn(accentColor),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 14),

                        // Username, Badges, Following/Followers, & Follow Button
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: (userName == null || userName.isEmpty)
                                          ? null
                                          : () => ClipboardUtil.copy(
                                                context,
                                                userName,
                                                label: 'username',
                                              ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              userName ?? '',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                shadows: [
                                                  Shadow(color: Colors.black87, blurRadius: 6, offset: Offset(0, 1)),
                                                ],
                                              ),
                                            ),
                                          ),
                                          if (userName != null && userName.isNotEmpty) ...[
                                            const SizedBox(width: 5),
                                            Icon(
                                              Icons.copy_rounded,
                                              size: 13.5,
                                              color: Colors.white.withValues(alpha: 0.72),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Follow Button (if viewing another user's profile)
                                  if (!isOwn && isAuthenticated) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _toggleFollow,
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: _isFollowing ? context.appSurface : accentColor,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: _isFollowing ? accentColor : Colors.transparent,
                                          ),
                                          boxShadow: !_isFollowing
                                              ? [
                                                  BoxShadow(
                                                    color: accentColor.withValues(alpha: 0.35),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isFollowing
                                                  ? Icons.check_rounded
                                                  : (_isFollower ? Icons.sync_alt_rounded : Icons.person_add_rounded),
                                              size: 13,
                                              color: _isFollowing
                                                  ? accentColor
                                                  : AppColors.foregroundOn(accentColor),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              _isFollowing
                                                  ? 'Following'
                                                  : (_isFollower ? 'Follow Back' : 'Follow'),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: _isFollowing
                                                    ? accentColor
                                                    : AppColors.foregroundOn(accentColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 5),

                              // Relation Badges (Mutual / Follows you / Following) & AniList Member Badge
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (!isOwn && isAuthenticated) ...[
                                    if (_isFollowing && _isFollower)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                        decoration: BoxDecoration(
                                          color: AppColors.scoreHigh.withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppColors.scoreHigh.withValues(alpha: 0.6)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.sync_alt_rounded, size: 11, color: AppColors.scoreHigh),
                                            SizedBox(width: 4),
                                            Text(
                                              'Mutual',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.scoreHigh,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else if (_isFollower && !_isFollowing)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                        decoration: BoxDecoration(
                                          color: accentColor.withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: accentColor.withValues(alpha: 0.6)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.south_west_rounded, size: 10, color: accentColor),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Follows you',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: accentColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else if (_isFollowing && !_isFollower)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.45),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.north_east_rounded, size: 10, color: Colors.white70),
                                            SizedBox(width: 4),
                                            Text(
                                              'Following',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: accentColor,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        const Text(
                                          'AniList Member',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Interactive Following & Followers Counters (Optimized Touch Targets)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openFollowsScreen(0),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '$_followingCount',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Following',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openFollowsScreen(1),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '$_followersCount',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Followers',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Quick Shortcuts to Anime & Manga Lists (works for own profile & friends!)
          if (profileId != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildListShortcutCard(
                        context,
                        icon: Icons.movie_rounded,
                        title: isOwn ? 'Anime List' : 'Their Anime',
                        count: count,
                        accent: accentColor,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            AppPageRoute(
                              page: MediaListScreen(
                                type: 'ANIME',
                                userId: isOwn ? null : profileId,
                                userName: isOwn ? null : userName,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildListShortcutCard(
                        context,
                        icon: Icons.menu_book_rounded,
                        title: isOwn ? 'Manga List' : 'Their Manga',
                        count: mangaCount,
                        accent: context.isAnimeTheme
                            ? context.appSecondaryAccent
                            : const Color(0xFF7C57E8),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            AppPageRoute(
                              page: MediaListScreen(
                                type: 'MANGA',
                                userId: isOwn ? null : profileId,
                                userName: isOwn ? null : userName,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Foreign user Anime Songs shortcut
          if (!isOwn && profileId != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: _buildListShortcutCard(
                  context,
                  icon: Icons.music_note_rounded,
                  title: "${userName ?? 'User'}'s Anime Songs",
                  count: count,
                  subtitle: 'Listen to theme songs from their list',
                  accent: context.isAnimeTheme
                      ? context.appSecondaryAccent
                      : context.appAccent,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).push(
                      AppPageRoute(
                        page: AnimeSongsScreen(
                          initialTab: 0,
                          userId: profileId,
                          userName: userName,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Personal Mankai Wrapped & Mankai Oath showcase banners (own profile only)
          if (isOwn && profileId != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  children: [
                    _buildPersonalWrappedBanner(
                      context,
                      accent: accentColor,
                      profileId: profileId,
                      userName: userName,
                      userAvatar: userAvatar,
                      userBanner: userBanner,
                    ),
                    const SizedBox(height: 8),
                    _buildOathShowcaseBanner(context, accent: accentColor),
                  ],
                ),
              ),
            ),

          // Pinned Modern Pill Tabs Bar (Consistently styled with Home, MediaList & Search)
          SliverPersistentHeader(
            pinned: true,
            delegate: _ProfilePillTabsDelegate(
              tabController: _tabController,
              accentColor: accentColor,
              isOwnProfile: isOwn,
              brightness: themeBrightness,
              palette: themePalette,
            ),
          ),
        ],
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: accentColor))
            : RefreshIndicator(
                onRefresh: _loadProfile,
                color: accentColor,
                backgroundColor: context.appSurface,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Tab 1: Stats & Visual Charts
                    ProfileStatsTab(
                      key: statsThemeKey,
                      about: about,
                      aboutHtml: aboutHtml,
                      animeCount: count,
                      animeDays: days,
                      animeMeanScore: meanScore,
                      animeStdDev: stdDev,
                      animeEpisodes: episodes,
                      animeMinutes: minutes,
                      animeStatuses: animeStatuses,
                      animeScores: scoreList,
                      animeFormats: formatList,
                      animeGenres: genreList,
                      mangaCount: mangaCount,
                      mangaChapters: mangaChapters,
                      mangaVolumes: mangaVolumes,
                      mangaMeanScore: mangaMeanScore,
                      mangaStatuses: mangaStatuses,
                      mangaScores: mangaScores,
                      mangaGenres: mangaGenres,
                      accentColor: accentColor,
                      isOwn: isOwn,
                      onSaveBio: isOwn
                          ? (newBio) async {
                              try {
                                final res = await ref
                                    .read(profileRepositoryProvider)
                                    .updateUserBio(newBio);
                                if (mounted) {
                                  setState(() {
                                    _userProfile?['about'] = res['about'] ?? newBio;
                                    _userProfile?['aboutHtml'] = res['aboutHtml'];
                                  });
                                }
                                return true;
                              } catch (e) {
                                if (mounted && this.context.mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to update bio: $e'),
                                      backgroundColor: AppColors.statusDropped,
                                    ),
                                  );
                                }
                                return false;
                              }
                            }
                          : null,
                    ),

                    // Tab 2: Favorites
                    ProfileFavoritesTab(
                      favAnime: favAnime,
                      favManga: favManga,
                      favCharacters: favCharacters,
                      favStaff: favStaff,
                      favStudios: favStudios,
                      accentColor: accentColor,
                      canReorder: isOwn && isAuthenticated,
                      onOpenReorder: (initialCategory) => _openReorderFavorites(
                        initialCategory: initialCategory,
                        favAnime: favAnime,
                        favManga: favManga,
                        favCharacters: favCharacters,
                        favStaff: favStaff,
                        favStudios: favStudios,
                        accentColor: accentColor,
                      ),
                    ),

                    // Tab 3: Personal Activity Feed (Only this user's activity)
                    ActivityScreen(
                      userId: profileId,
                      isEmbedded: true,
                    ),
                  ],
                ),
              ),
      ),
      ),
    );
  }

  void _openReorderFavorites({
    required String initialCategory,
    required List<Map<String, dynamic>> favAnime,
    required List<Map<String, dynamic>> favManga,
    required List<Map<String, dynamic>> favCharacters,
    required List<Map<String, dynamic>> favStaff,
    required List<Map<String, dynamic>> favStudios,
    required Color accentColor,
  }) {
    final repo = ref.read(profileRepositoryProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReorderFavoritesSheet(
        repo: repo,
        accentColor: accentColor,
        initialCategory: initialCategory,
        favAnime: favAnime,
        favManga: favManga,
        favCharacters: favCharacters,
        favStaff: favStaff,
        favStudios: favStudios,
        onSaved: (categoryKey, updated) {
          final favs = _userProfile?['favourites'];
          if (favs is! Map) return;
          const keyMap = {
            'ANIME': 'anime',
            'MANGA': 'manga',
            'CHARACTERS': 'characters',
            'STAFF': 'staff',
            'STUDIOS': 'studios',
          };
          final nodeKey = keyMap[categoryKey];
          if (nodeKey != null && favs[nodeKey] is Map && mounted) {
            setState(() {
              favs[nodeKey]['nodes'] = updated;
            });
          }
        },
      ),
    );
  }

  Widget _buildListShortcutCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required int count,
    String? subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.14),
                context.appSurface,
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: accent),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    Text(
                      subtitle ?? '$count entries',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: context.appTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalWrappedBanner(
    BuildContext context, {
    required Color accent,
    required int profileId,
    String? userName,
    String? userAvatar,
    String? userBanner,
  }) {
    final activeHero = ref.watch(yuyuyuHeroineProvider);
    final activeAgent = ref.watch(pripriAgentProvider);
    final activeMadoka = ref.watch(madokaCharacterProvider);
    final isAnimeTheme = context.isAnimeTheme;
    final bannerColor = isAnimeTheme ? context.appCard : context.appSurface;
    final borderColor = isAnimeTheme
        ? context.appSecondaryAccent.withValues(alpha: 0.55)
        : accent.withValues(alpha: 0.35);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.of(context).push(
            AppPageRoute(
              page: WrappedScreen(
                userId: profileId,
                userName: userName,
                userAvatar: userAvatar,
                userBanner: userBanner,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.2),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.22),
                bannerColor,
                (isAnimeTheme
                        ? context.appSecondaryAccent
                        : YuYuYuAssets.shinjuGold)
                    .withValues(alpha: 0.14),
              ],
            ),
          ),
          child: Row(
            children: [
              if (context.isPrincessPrincipal)
                ClipOval(
                  child: Container(
                    width: 44,
                    height: 44,
                    color: PriPriAssets.albionSurface,
                    child: Image.asset(
                      activeAgent.avatarAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      cacheWidth: 128,
                    ),
                  ),
                )
              else if (context.isMadoka)
                ClipOval(
                  child: Container(
                    width: 44,
                    height: 44,
                    color: MadokaAssets.kaitenSurface,
                    child: Image.asset(
                      activeMadoka.avatarAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      cacheWidth: 128,
                    ),
                  ),
                )
              else
                Image.asset(
                  activeHero.chibiAsset,
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mankai Wrapped ${DateTime.now().year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      context.isPrincessPrincipal
                          ? 'Personal recap, charts & 5 White Pigeon posters'
                          : context.isMadoka
                              ? 'Personal recap, charts & ${MadokaAssets.characters.length} Walpurgis posters'
                              : 'Personal recap, charts & 22 Hero posters',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: context.appTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Open →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.foregroundOn(accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOathShowcaseBanner(
    BuildContext context, {
    required Color accent,
  }) {
    final oathState = ref.watch(oathControllerProvider);
    final primaryOath = oathState.primaryOath;

    if (primaryOath == null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).push(
              AppPageRoute(page: const OathCertificateScreen()),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                    border: Border.all(
                      color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(Icons.diamond_outlined, size: 16, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mankai Oath',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: context.appTextPrimary,
                        ),
                      ),
                      Text(
                        'Open any character to seal your vow',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: context.appTextMuted),
              ],
            ),
          ),
        ),
      );
    }

    final extraCount = oathState.oaths.length - 1;
    final ring = primaryOath.ringStyle;
    final hasBirthday = primaryOath.isCharacterBirthdayToday();
    final hasAnniversary = primaryOath.isAnniversaryToday();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.of(context).push(
            AppPageRoute(
              page: OathCertificateScreen(
                initialCharacterId: primaryOath.characterId,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: ring.badgeGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.62),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ring.primaryColor, width: 1.8),
                ),
                child: ClipOval(
                  child: primaryOath.characterImageUrl != null &&
                          primaryOath.characterImageUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: primaryOath.characterImageUrl,
                          fit: BoxFit.cover,
                        )
                      : Image.asset(
                          'assets/images/mankai_logo.png',
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(ring.icon,
                            size: 13, color: YuYuYuAssets.shinjuGold),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Married to ${primaryOath.characterName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Day ${primaryOath.daysTogether()} • ${ring.displayName}'
                      '${extraCount > 0 ? ' • +$extraCount' : ''}'
                      '${hasAnniversary ? ' • Anniversary!' : (hasBirthday ? ' • Birthday!' : '')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: YuYuYuAssets.blossomTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: ring.primaryColor.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ring.primaryColor.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(
                  'Oath',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: ring.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfilePillTabsDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final Color accentColor;
  final bool isOwnProfile;
  final Brightness brightness;
  final AppThemePalette palette;

  _ProfilePillTabsDelegate({
    required this.tabController,
    required this.accentColor,
    required this.isOwnProfile,
    required this.brightness,
    required this.palette,
  });

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: context.appBackground,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: AnimatedBuilder(
        animation: tabController,
        builder: (context, _) {
          return Row(
            children: [
              _buildPill(context, 0, 'Stats', Icons.bar_chart_rounded),
              const SizedBox(width: 8),
              _buildPill(context, 1, 'Favorites', Icons.favorite_rounded),
              const SizedBox(width: 8),
              _buildPill(context, 2, 'Activity', Icons.history_rounded),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPill(BuildContext context, int index, String title, IconData icon) {
    final isSelected = tabController.index == index;
    final fgOnAccent =
        AppColors.foregroundOn(accentColor);
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          tabController.animateTo(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? accentColor : context.appSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? accentColor : context.appBorder,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: isSelected ? fgOnAccent : context.appTextSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? fgOnAccent : context.appTextSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_ProfilePillTabsDelegate oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.isOwnProfile != isOwnProfile ||
        oldDelegate.tabController != tabController ||
        oldDelegate.brightness != brightness ||
        oldDelegate.palette != palette;
  }
}
