import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/utils/media_progress_util.dart';
import '../../../core/utils/score_util.dart';
import '../../../core/utils/text_util.dart';
import '../../../shared/cards/media_card.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/feedback/shimmer_loading.dart';
import '../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../../shared/widgets/mankai_search_field.dart';
import '../../../shared/widgets/offline_cache_banner.dart';
import '../../../shared/widgets/random_pick_sheet.dart';
import '../../anime_songs/presentation/anime_songs_screen.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../seasonal/presentation/seasonal_screen.dart';
import '../data/media_list_repository.dart';
import 'media_list_controller.dart';

enum ListSortOption {
  updatedAt('Last Updated'),
  nextAiring('Next Airing (Soonest)'),
  releaseDate('Release Date (Newest)'),
  releaseDateOldest('Release Date (Oldest)'),
  score('Score'),
  title('Title (A-Z)'),
  progress('Progress');

  final String label;
  const ListSortOption(this.label);
}

class MediaListScreen extends ConsumerStatefulWidget {
  final String type; // ANIME or MANGA
  final int? userId;
  final String? userName;

  const MediaListScreen({
    super.key,
    required this.type,
    this.userId,
    this.userName,
  });

  /// Returns an integer sort key (`YYYYMMDD`, fallback `YYYY0000`) from a media's
  /// `startDate` or `seasonYear`, or `0` when the release date is unknown.
  static int releaseDateSortKey(Map<String, dynamic>? media) {
    if (media == null) return 0;
    final sd = media['startDate'] as Map<String, dynamic>?;
    final y = (sd?['year'] as int?) ?? (media['seasonYear'] as int?);
    if (y == null || y <= 0) return 0;
    final m = (sd?['month'] as int? ?? 0).clamp(0, 12);
    final d = (sd?['day'] as int? ?? 0).clamp(0, 31);
    return y * 10000 + m * 100 + d;
  }

  /// Returns epoch seconds of the next airing episode (> now), or `0` if none.
  static int nextAiringSortKey(Map<String, dynamic>? media, {int? nowEpochSec}) {
    if (media == null) return 0;
    final next = media['nextAiringEpisode'] as Map<String, dynamic>?;
    if (next == null) return 0;
    final now = nowEpochSec ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final airingAt = (next['airingAt'] as num?)?.toInt();
    if (airingAt != null && airingAt > now) return airingAt;
    final timeUntil = (next['timeUntilAiring'] as num?)?.toInt();
    if (timeUntil != null && timeUntil > 0) return now + timeUntil;
    return 0;
  }

  @override
  ConsumerState<MediaListScreen> createState() => _MediaListScreenState();
}

class _MediaListTab {
  final String key;
  final String label;
  final String? status;
  final String? customListName;
  final bool isCustomList;

  const _MediaListTab.status({
    required String this.status,
    required this.label,
  })  : key = status,
        customListName = null,
        isCustomList = false;

  const _MediaListTab.custom({
    required String name,
  })  : key = 'custom:$name',
        label = name,
        status = null,
        customListName = name,
        isCustomList = true;
}

class _MediaListScreenState extends ConsumerState<MediaListScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<String> _tabKeys = const [
    'CURRENT',
    'REPEATING',
    'PLANNING',
    'COMPLETED',
    'PAUSED',
    'DROPPED',
  ];
  int _selectedTabIndex = 0;
  MediaCardMode _cardMode = MediaCardMode.list; // Model 1 Neo-Card as default
  String _searchQuery = '';
  bool _isSearchVisible = false;
  ListSortOption _selectedSort = ListSortOption.updatedAt;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  AsyncValue<List<Map<String, dynamic>>> _foreignListState = const AsyncValue.loading();

  // Reordered: Active tracking first (Watching/Reading & Rewatching/Rereading), then Planning, Completed, Paused, Dropped
  final List<String> _statuses = [
    'CURRENT',    // Watching / Reading
    'REPEATING',  // Rewatching / Rereading
    'PLANNING',   // Planning
    'COMPLETED',  // Completed
    'PAUSED',     // Paused
    'DROPPED',    // Dropped
  ];

  bool _isForeignUser(AuthState auth) {
    if (widget.userId == null) return false;
    if (auth is Authenticated && auth.user.id == widget.userId) return false;
    return true;
  }

  Future<void> _loadForeignLists() async {
    final targetUserId = widget.userId;
    if (targetUserId == null) return;
    setState(() => _foreignListState = const AsyncValue.loading());
    try {
      final lists = await ref.read(mediaListRepositoryProvider).fetchUserMediaLists(
            userId: targetUserId,
            type: widget.type,
          );
      if (mounted) {
        setState(() => _foreignListState = AsyncValue.data(lists));
      }
    } catch (e, st) {
      if (mounted) {
        setState(() => _foreignListState = AsyncValue.error(e, st));
      }
    }
  }

  List<_MediaListTab> _buildTabs(List<Map<String, dynamic>> lists) {
    final tabs = <_MediaListTab>[
      for (final status in _statuses)
        _MediaListTab.status(status: status, label: _getStatusLabel(status)),
      for (final name in MediaListRepository.extractCustomListNames(lists))
        _MediaListTab.custom(name: name),
    ];
    return tabs;
  }

  void _handleTabControllerChange() {
    if (!_tabController.indexIsChanging &&
        _selectedTabIndex != _tabController.index &&
        mounted) {
      setState(() => _selectedTabIndex = _tabController.index);
    }
  }

  void _syncTabController(List<_MediaListTab> tabs) {
    final nextKeys = tabs.map((t) => t.key).toList();
    final sameKeys = nextKeys.length == _tabKeys.length &&
        [for (var i = 0; i < nextKeys.length; i++) nextKeys[i] == _tabKeys[i]]
            .every((v) => v);
    if (sameKeys) return;

    final previousKey = (_selectedTabIndex >= 0 && _selectedTabIndex < _tabKeys.length)
        ? _tabKeys[_selectedTabIndex]
        : _statuses.first;
    final preservedIdx = nextKeys.indexOf(previousKey);
    final nextIndex = preservedIdx >= 0 ? preservedIdx : 0;

    _tabController.removeListener(_handleTabControllerChange);
    _tabController.dispose();
    _tabKeys = nextKeys;
    _selectedTabIndex = nextIndex;
    _tabController = TabController(
      length: tabs.length,
      initialIndex: nextIndex,
      vsync: this,
    )..addListener(_handleTabControllerChange);
  }

  List<Map<String, dynamic>> _entriesForTab(
    List<Map<String, dynamic>> lists,
    _MediaListTab tab,
  ) {
    if (tab.isCustomList) {
      for (final group in lists) {
        if (group['isCustomList'] == true &&
            (group['name'] as String?)?.trim() == tab.customListName) {
          return (group['entries'] as List?)?.cast<Map<String, dynamic>>() ??
              const [];
        }
      }
      return const [];
    }

    final seenKeys = <Object>{};
    final result = <Map<String, dynamic>>[];
    for (final group in lists) {
      if (group['isCustomList'] == true) continue;
      if ((group['status'] as String?)?.toUpperCase() != tab.status) continue;
      final entries =
          (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final entry in entries) {
        final dedupKey = entry['id'] ?? entry['media']?['id'];
        if (dedupKey != null && !seenKeys.add(dedupKey)) continue;
        result.add(entry);
      }
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _tabController.addListener(_handleTabControllerChange);
    if (_isForeignUser(ref.read(authControllerProvider))) {
      Future.microtask(_loadForeignLists);
    }
  }

  @override
  void didUpdateWidget(covariant MediaListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId || widget.type != oldWidget.type) {
      if (widget.type != 'ANIME' && _selectedSort == ListSortOption.nextAiring) {
        _selectedSort = ListSortOption.updatedAt;
      }
      if (_isForeignUser(ref.read(authControllerProvider))) {
        _loadForeignLists();
      }
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _tabController.removeListener(_handleTabControllerChange);
    _tabController.dispose();
    super.dispose();
  }

  String _getStatusLabel(String status) {
    if (widget.type == 'ANIME') {
      if (status == 'CURRENT') return 'Watching';
      if (status == 'REPEATING') return 'Rewatching';
    } else {
      if (status == 'CURRENT') return 'Reading';
      if (status == 'REPEATING') return 'Rereading';
    }
    return status[0] + status.substring(1).toLowerCase();
  }

  IconData _getLayoutIcon() {
    switch (_cardMode) {
      case MediaCardMode.list:
        return Icons.view_headline_rounded;
      case MediaCardMode.compact:
        return Icons.grid_view_rounded;
      case MediaCardMode.grid:
        return Icons.table_rows_rounded;
    }
  }

  void _cycleLayoutMode() {
    HapticFeedback.lightImpact();
    setState(() {
      switch (_cardMode) {
        case MediaCardMode.list:
          _cardMode = MediaCardMode.compact;
          break;
        case MediaCardMode.compact:
          _cardMode = MediaCardMode.grid;
          break;
        case MediaCardMode.grid:
          _cardMode = MediaCardMode.list;
          break;
      }
    });
  }

  Color _resolveAccentColor(BuildContext context) {
    final isAnime = widget.type == 'ANIME';
    return context.isYuYuYu
        ? (isAnime ? context.appAccent : YuYuYuAssets.shinjuGold)
        : (isAnime ? AppColors.brandBlue : const Color(0xFF7C57E8));
  }

  void _showSortMenu(BuildContext context) {
    final accentColor = _resolveAccentColor(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MankaiBottomSheet(
          maxHeightFraction: 0.75,
          includeKeyboardInset: false,
          handleBottomSpacing: 4,
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text(
                  'Sort Collection By',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: ListSortOption.values
                        .where((opt) =>
                            widget.type == 'ANIME' ||
                            opt != ListSortOption.nextAiring)
                        .map((opt) {
                      final isSelected = _selectedSort == opt;
                      return ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        leading: Icon(
                          isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          color: isSelected ? accentColor : context.appTextSecondary,
                          size: 20,
                        ),
                        title: Text(
                          opt.label,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? accentColor : context.appTextPrimary,
                            fontSize: 14,
                          ),
                        ),
                        onTap: () {
                          setState(() => _selectedSort = opt);
                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getLayoutLabel() {
    switch (_cardMode) {
      case MediaCardMode.list:
        return 'List';
      case MediaCardMode.compact:
        return 'Compact';
      case MediaCardMode.grid:
        return 'Grid';
    }
  }

  void _showScoreDialog(BuildContext context, Map<String, dynamic> entry, String scoreFormat) {
    final media = entry['media'] as Map<String, dynamic>;
    final titleLang = ref.read(titleLanguageProvider);
    final title = TextUtil.getPreferredTitle(media['title'], preference: titleLang);
    final accentColor = _resolveAccentColor(context);
    final maxScore = ScoreUtil.maxScoreForFormat(scoreFormat);
    final step = ScoreUtil.stepForFormat(scoreFormat);
    double tempScore = ScoreUtil.normalizeScore(
      scoreFormat,
      (entry['score'] as num?)?.toDouble() ?? 0.0,
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: context.appSurface,
          title: Text(
            'Rate: $title',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: context.appTextPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: tempScore > 0
                        ? () => setDialogState(
                              () => tempScore = (tempScore - step).clamp(0.0, maxScore),
                            )
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.star_rounded, color: Color(0xFFE5A158), size: 26),
                  const SizedBox(width: 6),
                  Text(
                    tempScore > 0
                        ? ScoreUtil.formatScore(tempScore, format: scoreFormat)
                        : 'Unrated',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    onPressed: tempScore < maxScore
                        ? () => setDialogState(
                              () => tempScore = (tempScore + step).clamp(0.0, maxScore),
                            )
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Slider(
                value: tempScore.clamp(0.0, maxScore),
                min: 0,
                max: maxScore,
                divisions: (maxScore / step).round(),
                activeColor: accentColor,
                inactiveColor: context.appInputSurface,
                onChanged: (val) {
                  setDialogState(() => tempScore = val);
                },
              ),
            ],
          ),
          actions: [
            if (tempScore > 0)
              TextButton(
                onPressed: () => setDialogState(() => tempScore = 0.0),
                child: const Text(
                  'Clear',
                  style: TextStyle(color: AppColors.statusDropped),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: context.appTextSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                final provider = widget.type == 'ANIME'
                    ? animeListControllerProvider
                    : mangaListControllerProvider;
                ref.read(provider.notifier).updateScore(
                      entryId: entry['id'] as int,
                      mediaId: media['id'] as int,
                      score: tempScore,
                    );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: AppColors.foregroundOn(accentColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Save Score', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final titleLang = ref.watch(titleLanguageProvider);
    final isForeignList = _isForeignUser(authState);
    final isGuest = authState is! Authenticated;

    final isAnime = widget.type == 'ANIME';
    final accentColor = _resolveAccentColor(context);
    final accentForeground = AppColors.foregroundOn(accentColor);
    final listTitle = isForeignList && widget.userName != null && widget.userName!.trim().isNotEmpty
        ? "${widget.userName!.trim()}'s ${isAnime ? 'Anime' : 'Manga'}"
        : (isAnime ? 'Anime List' : 'Manga List');

    if (isGuest && !isForeignList) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(title: Text(listTitle)),
        body: EmptyView(
          title: 'Sign in to access your list',
          subtitle: 'Keep track of what you are watching, set scores, and update progress.',
          icon: Icons.bookmark_border_rounded,
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: () {
                  ref.read(authControllerProvider.notifier).logout();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: accentForeground,
                ),
                child: const Text('Sign In to AniList'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    AppPageRoute(
                      page: isAnime ? const SeasonalScreen() : const SearchScreen(),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: accentColor,
                  side: BorderSide(color: accentColor.withValues(alpha: 0.45)),
                ),
                icon: Icon(
                  isAnime ? Icons.auto_awesome_rounded : Icons.explore_rounded,
                  size: 16,
                ),
                label: Text(isAnime ? 'Explore Seasonal Chart' : 'Explore Popular Manga'),
              ),
            ],
          ),
        ),
      );
    }

    final scoreFormat =
        authState is Authenticated ? authState.user.scoreFormat : 'POINT_100';
    final provider = isAnime ? animeListControllerProvider : mangaListControllerProvider;
    final listState = isForeignList ? _foreignListState : ref.watch(provider);
    final cacheMeta = isForeignList
        ? const MediaListCacheMeta()
        : ref.watch(mediaListCacheMetaProvider(widget.type));

    // Compute entry count per standard tab, custom list tab, and total
    // (never double-count custom list membership in the global badge).
    final loadedLists = listState.valueOrNull ?? const <Map<String, dynamic>>[];
    final tabs = _buildTabs(loadedLists);
    _syncTabController(tabs);
    final safeTabIndex = _selectedTabIndex.clamp(0, tabs.length - 1);

    int totalCount = 0;
    final Map<String, int> statusCounts = {};
    final Map<String, int> customListCounts = {};
    listState.whenData((lists) {
      for (final listGroup in lists) {
        final entries = (listGroup['entries'] as List?) ?? [];
        if (listGroup['isCustomList'] == true) {
          final name = (listGroup['name'] as String?)?.trim() ?? '';
          if (name.isNotEmpty) {
            customListCounts[name] = (customListCounts[name] ?? 0) + entries.length;
          }
          continue;
        }
        final st = (listGroup['status'] as String?)?.toUpperCase() ?? '';
        statusCounts[st] = (statusCounts[st] ?? 0) + entries.length;
        totalCount += entries.length;
      }
    });

    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        leadingWidth: canPop ? 40 : null,
        titleSpacing: canPop ? 2 : AppSpacing.p16,
        actionsPadding: const EdgeInsets.only(right: 6),
        title: Row(
          children: [
            Flexible(
              child: Text(
                listTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: canPop ? 16 : 17.5,
                  color: context.appTextPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.appBorder),
              ),
              child: Text(
                '$totalCount',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (isAnime)
            IconButton(
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(36, 40),
                padding: EdgeInsets.zero,
              ),
              constraints: const BoxConstraints.tightFor(width: 36, height: 40),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.music_note_rounded, size: 20),
              tooltip: 'Anime Songs',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AnimeSongsScreen(
                      initialTab: 0,
                      userId: isForeignList ? widget.userId : null,
                      userName: isForeignList ? widget.userName : null,
                    ),
                  ),
                );
              },
            ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(36, 40),
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints.tightFor(width: 36, height: 40),
            padding: EdgeInsets.zero,
            icon: Icon(_isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded, size: 20),
            tooltip: 'Search list',
            onPressed: () {
              setState(() {
                _isSearchVisible = !_isSearchVisible;
                if (!_isSearchVisible) {
                  _searchDebounce?.cancel();
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(36, 40),
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints.tightFor(width: 36, height: 40),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.casino_rounded, size: 20),
            tooltip: 'Random Pick',
            onPressed: () {
              final lists = listState.valueOrNull ?? const [];
              final activeTab = tabs[safeTabIndex];
              final candidates = <Map<String, dynamic>>[];
              for (final e in _entriesForTab(lists, activeTab)) {
                final m = e['media'] as Map<String, dynamic>?;
                if (m != null) candidates.add(m);
              }
              RandomPickSheet.show(
                context,
                mediaList: candidates,
                titlePreference: titleLang,
                contextTitle: 'Random from ${activeTab.label}',
              );
            },
          ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(36, 40),
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints.tightFor(width: 36, height: 40),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.sort_rounded, size: 20),
            tooltip: 'Sort by',
            onPressed: () => _showSortMenu(context),
          ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(36, 40),
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints.tightFor(width: 36, height: 40),
            padding: EdgeInsets.zero,
            icon: Icon(_getLayoutIcon(), size: 20),
            tooltip: 'Switch layout',
            onPressed: _cycleLayoutMode,
          ),
        ],
      ),
      body: Column(
        children: [
          // Smooth Search Reveal
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _isSearchVisible
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: MankaiSearchField(
                      controller: _searchController,
                      hintText: 'Search $listTitle...',
                      autofocus: true,
                      accentColor: context.appTextSecondary,
                      onChanged: (val) {
                        setState(() {});
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(const Duration(milliseconds: 250), () {
                          if (mounted) setState(() => _searchQuery = val);
                        });
                      },
                      onClear: () {
                        _searchDebounce?.cancel();
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Custom Pill Status Tabs Bar (Scrollable Pill Selector)
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final count = tab.isCustomList
                    ? (customListCounts[tab.customListName] ?? 0)
                    : (statusCounts[tab.status] ?? 0);
                final isSelected = safeTabIndex == index;

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedTabIndex = index);
                    _tabController.animateTo(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? accentColor : context.appSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? accentColor : context.appBorder,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tab.isCustomList) ...[
                          Icon(
                            Icons.folder_special_rounded,
                            size: 13,
                            color: isSelected
                                ? AppColors.foregroundOn(accentColor)
                                : accentColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                            color: isSelected
                                ? (AppColors.foregroundOn(accentColor))
                                : context.appTextSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.foregroundOn(accentColor).withValues(
                                    alpha: AppColors.foregroundOn(accentColor) == Colors.black
                                        ? 0.16
                                        : 0.25,
                                  )
                                : (context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? (AppColors.foregroundOn(accentColor))
                                  : context.appTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Compact Active Controls Strip (Sort, Layout & Search Indicator)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 2, AppSpacing.p16, 4),
            child: SizedBox(
              height: 30,
              child: Row(
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildControlPill(
                            context,
                            icon: Icons.sort_rounded,
                            label: _selectedSort.label,
                            accentColor: accentColor,
                            onTap: () => _showSortMenu(context),
                          ),
                          const SizedBox(width: 8),
                          _buildControlPill(
                            context,
                            icon: _getLayoutIcon(),
                            label: _getLayoutLabel(),
                            accentColor: accentColor,
                            onTap: _cycleLayoutMode,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_searchQuery.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        _searchDebounce?.cancel();
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 110),
                              child: Text(
                                '"${_searchQuery.trim()}"',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.close_rounded, size: 12, color: accentColor),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (!isForeignList && cacheMeta.isOfflineStale)
            OfflineCacheBanner(
              cachedAtEpochSec: cacheMeta.cachedAtEpochSec,
              onRetry: () => ref.read(provider.notifier).loadLists(),
            ),

          // Main List View
          Expanded(
            child: listState.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.p16),
                child: ShimmerMediaGrid(count: 6),
              ),
              error: (err, _) => ErrorView(
                message: err.toString(),
                onRetry: () => isForeignList
                    ? _loadForeignLists()
                    : ref.read(provider.notifier).loadLists(),
              ),
              data: (lists) {
                return TabBarView(
                  controller: _tabController,
                  children: tabs.map((tab) {
                    final rawEntries = _entriesForTab(lists, tab);

                    // 1. Search Filter
                    var entries = rawEntries.where((entry) {
                      if (_searchQuery.isEmpty) return true;
                      final title = TextUtil.getPreferredTitle(
                        entry['media']?['title'],
                        preference: titleLang,
                      );
                      return title.toLowerCase().contains(_searchQuery.toLowerCase());
                    }).toList();

                    // 2. Sorting: Updated, Release Date (Newest/Oldest), Score, Title, or Progress
                    entries.sort((a, b) {
                      switch (_selectedSort) {
                        case ListSortOption.updatedAt:
                          final updatedCmp = (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                          if (updatedCmp != 0) return updatedCmp;
                          return (b['id'] as int? ?? 0).compareTo(a['id'] as int? ?? 0);
                        case ListSortOption.nextAiring:
                          final nowEpoch = DateTime.now().millisecondsSinceEpoch ~/ 1000;
                          final keyA = MediaListScreen.nextAiringSortKey(
                            a['media'] as Map<String, dynamic>?,
                            nowEpochSec: nowEpoch,
                          );
                          final keyB = MediaListScreen.nextAiringSortKey(
                            b['media'] as Map<String, dynamic>?,
                            nowEpochSec: nowEpoch,
                          );
                          if (keyA != keyB) {
                            if (keyA == 0) return 1;
                            if (keyB == 0) return -1;
                            return keyA.compareTo(keyB);
                          }
                          return (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                        case ListSortOption.releaseDate:
                          final keyA = MediaListScreen.releaseDateSortKey(a['media'] as Map<String, dynamic>?);
                          final keyB = MediaListScreen.releaseDateSortKey(b['media'] as Map<String, dynamic>?);
                          if (keyA != keyB) {
                            if (keyA == 0) return 1;
                            if (keyB == 0) return -1;
                            return keyB.compareTo(keyA);
                          }
                          return (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                        case ListSortOption.releaseDateOldest:
                          final keyA = MediaListScreen.releaseDateSortKey(a['media'] as Map<String, dynamic>?);
                          final keyB = MediaListScreen.releaseDateSortKey(b['media'] as Map<String, dynamic>?);
                          if (keyA != keyB) {
                            if (keyA == 0) return 1;
                            if (keyB == 0) return -1;
                            return keyA.compareTo(keyB);
                          }
                          return (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                        case ListSortOption.score:
                          final scoreCmp = ((b['score'] as num?) ?? 0).compareTo((a['score'] as num?) ?? 0);
                          if (scoreCmp != 0) return scoreCmp;
                          return (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                        case ListSortOption.title:
                          final titleA = TextUtil.getPreferredTitle(
                            a['media']?['title'],
                            preference: titleLang,
                          ).toLowerCase();
                          final titleB = TextUtil.getPreferredTitle(
                            b['media']?['title'],
                            preference: titleLang,
                          ).toLowerCase();
                          return titleA.compareTo(titleB);
                        case ListSortOption.progress:
                          final progCmp = (b['progress'] as int? ?? 0).compareTo(a['progress'] as int? ?? 0);
                          if (progCmp != 0) return progCmp;
                          return (b['updatedAt'] as int? ?? 0).compareTo(a['updatedAt'] as int? ?? 0);
                      }
                    });

                    if (entries.isEmpty) {
                      return EmptyView(
                        title: 'No entries in ${tab.label}',
                        subtitle: _searchQuery.isNotEmpty
                            ? 'No matches found for "$_searchQuery".'
                            : (isForeignList
                                ? 'Nothing recorded under ${tab.label}.'
                                : 'Add items to your list to see them here.'),
                        icon: tab.isCustomList
                            ? Icons.folder_special_outlined
                            : Icons.movie_filter_outlined,
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => isForeignList
                          ? _loadForeignLists()
                          : ref.read(provider.notifier).loadLists(),
                      color: accentColor,
                      backgroundColor: context.appSurface,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        child: KeyedSubtree(
                          key: ValueKey('${_cardMode.name}_${tab.key}'),
                          child: _buildLayout(
                            entries,
                            status: tab.status ?? 'CURRENT',
                            accentColor: accentColor,
                            scoreFormat: scoreFormat,
                            titleLanguage: titleLang,
                            onIncrementProgress: isForeignList
                                ? null
                                : (entryId, mediaId, currentProgress, maxCount, maxVolumes,
                                    currentRepeat, entryStatus) {
                                    HapticFeedback.lightImpact();
                                    ref.read(provider.notifier).incrementProgress(
                                          entryId: entryId,
                                          mediaId: mediaId,
                                          currentProgress: currentProgress,
                                          maxEpisodesOrChapters: maxCount,
                                          maxVolumes: maxVolumes,
                                          currentStatus: entryStatus,
                                          currentRepeat: currentRepeat,
                                        );
                                    if (maxCount != null && currentProgress + 1 >= maxCount) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            entryStatus == 'REPEATING'
                                                ? 'Rewatch/Reread Completed (+1 Repeat, Finish Date set)!'
                                                : 'Marked as Completed (Finish Date set)!',
                                          ),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                            onIncrementVolume: (!isForeignList && widget.type == 'MANGA')
                                ? (entryId, mediaId, currentVols, maxVols) {
                                    HapticFeedback.lightImpact();
                                    ref.read(provider.notifier).incrementVolume(
                                          entryId: entryId,
                                          mediaId: mediaId,
                                          currentVolumes: currentVols,
                                          maxVolumes: maxVols,
                                        );
                                  }
                                : null,
                            onUpdateScore: isForeignList
                                ? null
                                : (entry) {
                                    _showScoreDialog(context, entry, scoreFormat);
                                  },
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.appBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: accentColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.appTextPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaCardForEntry(
    BuildContext context,
    Map<String, dynamic> entry, {
    required MediaCardMode mode,
    required String fallbackStatus,
    required Color accentColor,
    required String scoreFormat,
    required String titleLanguage,
    required bool isManga,
    void Function(
      int entryId,
      int mediaId,
      int currentProgress,
      int? maxCount,
      int? maxVolumes,
      int currentRepeat,
      String entryStatus,
    )? onIncrementProgress,
    void Function(int entryId, int mediaId, int currentVols, int? maxVols)?
        onIncrementVolume,
    void Function(Map<String, dynamic> entry)? onUpdateScore,
  }) {
    final media = entry['media'] as Map<String, dynamic>;
    final entryStatus = (entry['status'] as String?)?.toUpperCase() ?? fallbackStatus;
    final progress = entry['progress'] as int? ?? 0;
    final maxCount = media['episodes'] as int? ?? media['chapters'] as int?;
    final volProgress = entry['progressVolumes'] as int? ?? 0;
    final maxVols = media['volumes'] as int?;
    final repeatCount = entry['repeat'] as int? ?? 0;
    final canIncProg = onIncrementProgress != null &&
        MediaProgressUtil.canIncrementProgress(
          status: entryStatus,
          progress: progress,
          media: media,
        );
    final canIncVol = onIncrementVolume != null &&
        MediaProgressUtil.canIncrementVolume(
          status: entryStatus,
          progressVolumes: volProgress,
          media: media,
        );

    return MediaCard(
      media: media,
      mode: mode,
      accentColor: accentColor,
      titlePreference: titleLanguage,
      listStatus: entryStatus,
      userProgress: progress,
      userVolumeProgress: isManga ? volProgress : null,
      userScore: (entry['score'] as num?)?.toDouble(),
      scoreFormat: scoreFormat,
      onTap: () => _navigateToDetail(context, media['id']),
      onUpdateScore: onUpdateScore != null ? () => onUpdateScore(entry) : null,
      onIncrementProgress: canIncProg
          ? () => onIncrementProgress(
                entry['id'] as int,
                media['id'] as int,
                progress,
                maxCount,
                maxVols,
                repeatCount,
                entryStatus,
              )
          : null,
      onIncrementVolume: canIncVol
          ? () => onIncrementVolume(
                entry['id'] as int,
                media['id'] as int,
                volProgress,
                maxVols,
              )
          : null,
    );
  }

  Widget _buildLayout(
    List<Map<String, dynamic>> entries, {
    required String status,
    required Color accentColor,
    required String scoreFormat,
    required String titleLanguage,
    void Function(
      int entryId,
      int mediaId,
      int currentProgress,
      int? maxCount,
      int? maxVolumes,
      int currentRepeat,
      String entryStatus,
    )? onIncrementProgress,
    void Function(int entryId, int mediaId, int currentVols, int? maxVols)?
        onIncrementVolume,
    void Function(Map<String, dynamic> entry)? onUpdateScore,
  }) {
    final isManga = widget.type == 'MANGA';
    switch (_cardMode) {
      case MediaCardMode.grid:
        final isTablet = MediaQuery.sizeOf(context).width >= 600;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isTablet ? 3 : 2,
            childAspectRatio: 0.67,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: entries.length,
          itemBuilder: (context, index) => _buildMediaCardForEntry(
            context,
            entries[index],
            mode: MediaCardMode.grid,
            fallbackStatus: status,
            accentColor: accentColor,
            scoreFormat: scoreFormat,
            titleLanguage: titleLanguage,
            isManga: isManga,
            onIncrementProgress: onIncrementProgress,
            onIncrementVolume: onIncrementVolume,
            onUpdateScore: onUpdateScore,
          ),
        );

      case MediaCardMode.compact:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) => _buildMediaCardForEntry(
            context,
            entries[index],
            mode: MediaCardMode.compact,
            fallbackStatus: status,
            accentColor: accentColor,
            scoreFormat: scoreFormat,
            titleLanguage: titleLanguage,
            isManga: isManga,
            onIncrementProgress: onIncrementProgress,
            onIncrementVolume: onIncrementVolume,
            onUpdateScore: onUpdateScore,
          ),
        );

      // Model 1: Neo-Card Detailed (Default)
      case MediaCardMode.list:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _buildMediaCardForEntry(
            context,
            entries[index],
            mode: MediaCardMode.list,
            fallbackStatus: status,
            accentColor: accentColor,
            scoreFormat: scoreFormat,
            titleLanguage: titleLanguage,
            isManga: isManga,
            onIncrementProgress: onIncrementProgress,
            onIncrementVolume: onIncrementVolume,
            onUpdateScore: onUpdateScore,
          ),
        );
    }
  }

  void _navigateToDetail(BuildContext context, int? mediaId) {
    if (mediaId != null) {
      Navigator.of(context).push(
        AppPageRoute(page: MediaDetailScreen(mediaId: mediaId)),
      );
    }
  }
}
