import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/utils/clipboard_util.dart';
import '../../../core/utils/media_status_util.dart';
import '../../../core/utils/text_util.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/feedback/shimmer_loading.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/state/favourite_sync_store.dart';
import '../../../shared/widgets/mankai_load_more_button.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../data/studio_repository.dart';

/// Displays studio or producer details, favorite toggle, filters, and paginated works.
class StudioDetailScreen extends ConsumerStatefulWidget {
  final int studioId;
  final String? studioName;

  const StudioDetailScreen({
    super.key,
    required this.studioId,
    this.studioName,
  });

  @override
  ConsumerState<StudioDetailScreen> createState() => _StudioDetailScreenState();
}

class _StudioDetailScreenState extends ConsumerState<StudioDetailScreen> {
  StudioDetailData? _studio;
  List<StudioMediaItem> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isTogglingFav = false;
  String? _error;
  int _currentPage = 1;
  bool _hasNextPage = false;
  StudioSortOption _sort = StudioSortOption.popularityDesc;
  bool _onlyOnList = false;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadStudio(reset: true);
  }

  Future<void> _loadStudio({required bool reset}) async {
    final seq = ++_requestSeq;
    final nextPage = reset ? 1 : _currentPage + 1;

    setState(() {
      if (reset) {
        _isLoading = true;
        _error = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final data = await ref.read(studioRepositoryProvider).fetchStudioDetail(
            studioId: widget.studioId,
            page: nextPage,
            sort: _sort,
            onList: _onlyOnList ? true : null,
          );
      if (!mounted || seq != _requestSeq) return;

      final favSync = ref.read(favouriteSyncStoreProvider);
      final resolvedFav = favSync.resolve(
        FavouriteKind.studio,
        data.id,
        data.isFavourite,
      );

      final merged = reset ? <StudioMediaItem>[] : List<StudioMediaItem>.from(_items);
      final seenIds = merged.map((e) => e.media.id).toSet();
      for (final item in data.media) {
        if (seenIds.add(item.media.id)) merged.add(item);
      }

      setState(() {
        _studio = data.copyWith(isFavourite: resolvedFav);
        _items = merged;
        _currentPage = nextPage;
        _hasNextPage = data.hasNextPage;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        if (reset) {
          _error = e.toString();
          _isLoading = false;
        } else {
          _isLoadingMore = false;
        }
      });
      if (!reset) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load more titles: $e')),
        );
      }
    }
  }

  Future<void> _toggleFavourite() async {
    final studio = _studio;
    if (studio == null || _isTogglingFav) return;
    final auth = ref.read(authControllerProvider);
    if (auth is! Authenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in with AniList to favorite studios.')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    final prevFav = studio.isFavourite;
    final prevCount = studio.favourites;
    final nextFav = !prevFav;
    final nextCount = (prevCount + (nextFav ? 1 : -1)).clamp(0, 1 << 30);

    setState(() {
      _isTogglingFav = true;
      _studio = studio.copyWith(isFavourite: nextFav, favourites: nextCount);
    });

    try {
      await ref.read(studioRepositoryProvider).toggleFavourite(studio.id);
      ref.read(favouriteSyncStoreProvider).record(
            FavouriteKind.studio,
            studio.id,
            nextFav,
            itemPreview: {
              'id': studio.id,
              'name': studio.name,
            },
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _studio = studio.copyWith(isFavourite: prevFav, favourites: prevCount);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update studio favorite: $e'),
          backgroundColor: AppColors.statusDropped,
        ),
      );
    } finally {
      if (mounted) setState(() => _isTogglingFav = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final includeAdult = ref.watch(adultContentProvider);
    final titleLang = ref.watch(titleLanguageProvider);
    final auth = ref.watch(authControllerProvider);
    final isAuthenticated = auth is Authenticated;
    final accent = context.appAccent;

    final visibleItems = includeAdult
        ? _items
        : _items.where((it) => !it.media.isAdult).toList();

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          _studio?.name ?? widget.studioName ?? 'Studio',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          if (_studio?.siteUrl != null && _studio!.siteUrl!.isNotEmpty)
            IconButton(
              tooltip: 'Open on AniList',
              icon: const Icon(Icons.open_in_new_rounded, size: 20),
              onPressed: () => launchUrl(
                Uri.parse(_studio!.siteUrl!),
                mode: LaunchMode.externalApplication,
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(AppSpacing.p16),
              child: ShimmerMediaGrid(count: 6),
            )
          : _error != null
              ? ErrorView(
                  message: _error!,
                  onRetry: () => _loadStudio(reset: true),
                )
              : SelectionArea(
                  child: RefreshIndicator(
                    onRefresh: () => _loadStudio(reset: true),
                  color: accent,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (_studio != null)
                        SliverToBoxAdapter(
                          child: _buildHeaderCard(_studio!, accent),
                        ),
                      SliverToBoxAdapter(
                        child: _buildFilterBar(isAuthenticated, accent),
                      ),
                      if (visibleItems.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyView(
                            title: _onlyOnList
                                ? 'No matching titles on your list'
                                : 'No titles found',
                            subtitle: _onlyOnList
                                ? 'Disable "On My List" to view the full catalog.'
                                : 'Try switching sort options or refreshing.',
                            icon: Icons.video_camera_back_outlined,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.p16,
                            6,
                            AppSpacing.p16,
                            12,
                          ),
                          sliver: SliverLayoutBuilder(
                            builder: (context, constraints) {
                              final crossAxisCount =
                                  constraints.crossAxisExtent < 320 ? 2 : 3;
                              return SliverGrid(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) => _StudioMediaTile(
                                    item: visibleItems[index],
                                    titleLang: titleLang,
                                    accent: accent,
                                  ),
                                  childCount: visibleItems.length,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.56,
                                ),
                              );
                            },
                          ),
                        ),
                      if (_hasNextPage)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.p16,
                              4,
                              AppSpacing.p16,
                              24,
                            ),
                            child: MankaiLoadMoreButton(
                              label: 'Load More Titles',
                              isLoading: _isLoadingMore,
                              accentColor: accent,
                              onPressed: () => _loadStudio(reset: false),
                            ),
                          ),
                        )
                      else
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildHeaderCard(StudioDetailData studio, Color accent) {
    final badgeLabel = studio.isAnimationStudio ? 'Animation Studio' : 'Producer';
    final favColor = studio.isFavourite ? AppColors.statusDropped : accent;
    final favFg = AppColors.foregroundOn(favColor);

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.p16, 12, AppSpacing.p16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Icon(
              studio.isAnimationStudio
                  ? Icons.movie_creation_rounded
                  : Icons.business_center_rounded,
              color: accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => ClipboardUtil.copy(
                    context,
                    studio.name,
                    label: 'studio name',
                  ),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          studio.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: context.appTextPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: context.appTextMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                    Text(
                      '${studio.favourites} favorites',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.appTextSecondary,
                      ),
                    ),
                    if (studio.totalMedia != null && studio.totalMedia! > 0)
                      Text(
                        '• ${studio.totalMedia} titles',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.appTextSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            key: const ValueKey('studio_favorite_button'),
            onPressed: _isTogglingFav ? null : _toggleFavourite,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  studio.isFavourite ? favColor : context.appInputSurface,
              foregroundColor: studio.isFavourite ? favFg : context.appTextPrimary,
              elevation: 0,
              side: BorderSide(
                color: studio.isFavourite ? favColor : context.appBorder,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(0, 36),
            ),
            icon: Icon(
              studio.isFavourite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 16,
            ),
            label: Text(
              studio.isFavourite ? 'Saved' : 'Fav',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(bool isAuthenticated, Color accent) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16, vertical: 4),
        children: [
          for (final opt in StudioSortOption.values) ...[
            ChoiceChip(
              label: Text(
                opt.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: _sort == opt ? FontWeight.w800 : FontWeight.w600,
                  color: _sort == opt
                      ? AppColors.foregroundOn(accent)
                      : context.appTextSecondary,
                ),
              ),
              selected: _sort == opt,
              selectedColor: accent,
              backgroundColor: context.appSurface,
              showCheckmark: false,
              side: BorderSide(color: _sort == opt ? accent : context.appBorder),
              visualDensity: VisualDensity.compact,
              onSelected: (_) {
                if (_sort == opt) return;
                HapticFeedback.selectionClick();
                setState(() => _sort = opt);
                _loadStudio(reset: true);
              },
            ),
            const SizedBox(width: 6),
          ],
          if (isAuthenticated)
            FilterChip(
              key: const ValueKey('studio_on_my_list_chip'),
              label: Text(
                'On My List',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: _onlyOnList ? FontWeight.w800 : FontWeight.w600,
                  color: _onlyOnList
                      ? AppColors.foregroundOn(accent)
                      : context.appTextSecondary,
                ),
              ),
              selected: _onlyOnList,
              selectedColor: accent,
              backgroundColor: context.appSurface,
              checkmarkColor: AppColors.foregroundOn(accent),
              side: BorderSide(color: _onlyOnList ? accent : context.appBorder),
              visualDensity: VisualDensity.compact,
              onSelected: (next) {
                HapticFeedback.selectionClick();
                setState(() => _onlyOnList = next);
                _loadStudio(reset: true);
              },
            ),
        ],
      ),
    );
  }
}

class _StudioMediaTile extends StatelessWidget {
  final StudioMediaItem item;
  final String titleLang;
  final Color accent;

  const _StudioMediaTile({
    required this.item,
    required this.titleLang,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final media = item.media;
    final title = media.title.preferred(titleLang);
    final year = media.startDate?.year ?? media.seasonYear;
    final format = TextUtil.formatMediaFormat(media.format);
    final meta = [
      if (format.isNotEmpty) format,
      if (year != null) '$year',
    ].join(' • ');

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).push(
        AppPageRoute(page: MediaDetailScreen(mediaId: media.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppNetworkImage(
                    imageUrl: media.coverImage?.bestUrl,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                  ),
                  if (item.isMainStudio)
                    Positioned(
                      top: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'MAIN',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.foregroundOn(accent),
                          ),
                        ),
                      ),
                    ),
                  if (media.averageScore != null && media.averageScore! > 0)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${media.averageScore}%',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (item.listStatus != null && item.listStatus!.isNotEmpty)
                    Positioned(
                      bottom: 5,
                      left: 5,
                      right: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.76),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          MediaStatusUtil.formatListStatusLabel(
                            item.listStatus!,
                            isManga: media.type == 'MANGA',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.appTextPrimary,
              height: 1.2,
            ),
          ),
          if (meta.isNotEmpty)
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: context.appTextMuted,
              ),
            ),
        ],
      ),
    );
  }
}
