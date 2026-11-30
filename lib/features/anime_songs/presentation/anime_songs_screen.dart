import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/widgets/in_app_video_dialog.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_detail/data/theme_audio_service.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/anime_songs_repository.dart';

class AnimeSongsScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = My List, 1 = Explore

  const AnimeSongsScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  ConsumerState<AnimeSongsScreen> createState() => _AnimeSongsScreenState();
}

class _AnimeSongsScreenState extends ConsumerState<AnimeSongsScreen>
    with WidgetsBindingObserver {
  static const Color _opColor = Color(0xFF00B4D8);
  static const Color _edColor = Color(0xFFE040FB);
  static const Color _inColor = Color(0xFFFFB74D);

  static const List<String> _quickExploreSeeds = [
    'Frieren',
    'Attack on Titan',
    'Yuuki Yuuna',
    'Jujutsu Kaisen',
    'Bocchi the Rock',
    'Oshi no Ko',
  ];

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  late int _selectedTab;
  String _searchQuery = '';
  AnimeSongCategory _categoryFilter = AnimeSongCategory.all;
  String _myListStatusFilter = 'ALL'; // ALL, CURRENT, COMPLETED, PLANNING

  // My List state
  int _myListAnimeLimit = 30;
  int _loadedMyListAnimeCount = 0;
  int _totalMyListAnimeCount = 0;
  bool _isLoadingMyList = false;
  String? _myListError;
  List<AnimeSongItem> _myListSongs = const [];
  int _myListRequestSeq = 0;

  // Explore state
  bool _isLoadingExplore = false;
  String? _exploreError;
  List<AnimeSongItem> _trendingExploreSongs = const [];
  List<AnimeSongItem> _exploreSearchResults = const [];
  bool _isRankedTimeFallback = false;
  int _exploreRequestSeq = 0;

  // Sticky Mini-Player & Auto-Next Playlist state
  List<AnimeSongItem> _activeQueue = const [];
  int _activeQueueIndex = 0;
  bool _userPaused = false;
  bool _pausedByLifecycle = false;
  int _consecutiveErrors = 0;
  StreamSubscription<String>? _trackCompletedSub;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
    WidgetsBinding.instance.addObserver(this);
    _trackCompletedSub =
        ThemeAudioService.instance.onTrackCompleted.listen(_handleTrackCompleted);
    ThemeAudioService.instance.state.addListener(_handleAudioStateChanged);

    Future.microtask(() {
      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (auth is Authenticated) {
        final rawLists = ref.read(animeListControllerProvider).valueOrNull;
        if (rawLists != null) {
          _loadMyListSongs(rawLists);
        }
      }
      if (_selectedTab == 1) {
        _loadTrendingExplore();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final current = _activeTrack;
    final audio = ThemeAudioService.instance;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (current != null &&
          audio.state.value.trackId == current.trackId &&
          audio.state.value.status == ThemeAudioStatus.playing) {
        _pausedByLifecycle = true;
        audio.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedByLifecycle && !_userPaused && _activeQueue.isNotEmpty) {
        _pausedByLifecycle = false;
        audio.resume(fadeInMs: 400);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _searchController.dispose();
    _trackCompletedSub?.cancel();
    ThemeAudioService.instance.state.removeListener(_handleAudioStateChanged);
    ThemeAudioService.instance.stop();
    super.dispose();
  }

  AnimeSongItem? get _activeTrack {
    if (_activeQueue.isEmpty) return null;
    final idx = _activeQueueIndex.clamp(0, _activeQueue.length - 1);
    return _activeQueue[idx];
  }

  List<int> _findMatchingAnimeIdsInRawList(
    List<Map<String, dynamic>> rawLists,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final List<int> ids = [];
    final Set<int> seen = {};
    for (final group in rawLists) {
      final entries =
          (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final e in entries) {
        final media = e['media'] as Map<String, dynamic>?;
        final id = media?['id'] as int?;
        if (id == null || !seen.add(id)) continue;
        final title = media?['title'] as Map<String, dynamic>?;
        final haystack = [
          title?['romaji'] as String? ?? '',
          title?['english'] as String? ?? '',
          title?['native'] as String? ?? '',
          title?['userPreferred'] as String? ?? '',
        ].join(' ').toLowerCase();
        if (haystack.contains(q)) {
          ids.add(id);
          if (ids.length >= 20) return ids;
        }
      }
    }
    return ids;
  }

  Future<void> _loadMyListSongs(
    List<Map<String, dynamic>> rawLists, {
    List<int> priorityIds = const [],
  }) async {
    final reqId = ++_myListRequestSeq;
    setState(() {
      _isLoadingMyList = true;
      _myListError = null;
    });
    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final page = await repo.fetchMyListSongs(
        rawMediaLists: rawLists,
        titleLanguage: titleLang,
        limit: _myListAnimeLimit,
        priorityAnilistIds: priorityIds,
      );
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListSongs = page.items;
        _loadedMyListAnimeCount = page.loadedAnimeCount;
        _totalMyListAnimeCount = page.totalAnimeCount;
        _isLoadingMyList = false;
      });
    } catch (e) {
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListError = e.toString();
        _isLoadingMyList = false;
      });
    }
  }

  Future<void> _loadTrendingExplore() async {
    if (_trendingExploreSongs.isNotEmpty) return;
    final reqId = ++_exploreRequestSeq;
    setState(() {
      _isLoadingExplore = true;
      _exploreError = null;
      _isRankedTimeFallback = false;
    });
    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final songs = await repo.fetchTrendingExploreSongs(titleLanguage: titleLang);
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _trendingExploreSongs = songs;
        _isLoadingExplore = false;
      });
    } catch (e) {
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _exploreError = e.toString();
        _isLoadingExplore = false;
      });
    }
  }

  Future<void> _performExploreSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _exploreSearchResults = const [];
        _isRankedTimeFallback = false;
        _exploreError = null;
      });
      await _loadTrendingExplore();
      return;
    }

    final reqId = ++_exploreRequestSeq;
    setState(() {
      _isLoadingExplore = true;
      _exploreError = null;
    });

    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final result = await repo.searchExploreSongs(
        query: trimmed,
        titleLanguage: titleLang,
        category: _categoryFilter,
      );
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _exploreSearchResults = result.items;
        _isRankedTimeFallback = result.isRankedTimeFallback;
        _isLoadingExplore = false;
      });
    } catch (e) {
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _exploreError = e.toString();
        _isLoadingExplore = false;
      });
    }
  }

  void _onSearchChanged(String raw) {
    setState(() => _searchQuery = raw);
    _searchDebounce?.cancel();

    if (_selectedTab == 1) {
      _searchDebounce = Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        _performExploreSearch(raw);
      });
    } else if (raw.trim().isNotEmpty &&
        _loadedMyListAnimeCount < _totalMyListAnimeCount) {
      _searchDebounce = Timer(const Duration(milliseconds: 320), () {
        if (!mounted) return;
        final rawLists = ref.read(animeListControllerProvider).valueOrNull;
        if (rawLists == null) return;
        final priorityIds = _findMatchingAnimeIdsInRawList(rawLists, raw);
        if (priorityIds.isNotEmpty) {
          _loadMyListSongs(rawLists, priorityIds: priorityIds);
        }
      });
    }
  }

  void _switchTab(int tabIndex) {
    if (_selectedTab == tabIndex) return;
    HapticFeedback.selectionClick();
    _searchDebounce?.cancel();
    setState(() => _selectedTab = tabIndex);
    if (tabIndex == 0) {
      final auth = ref.read(authControllerProvider);
      final rawLists = ref.read(animeListControllerProvider).valueOrNull;
      if (auth is Authenticated && rawLists != null && _myListSongs.isEmpty) {
        _loadMyListSongs(rawLists);
      }
    } else {
      if (_searchQuery.trim().isNotEmpty) {
        _performExploreSearch(_searchQuery);
      } else {
        _loadTrendingExplore();
      }
    }
  }

  List<AnimeSongItem> _visibleSongs() {
    if (_selectedTab == 0) {
      return _myListSongs.where((item) {
        if (_categoryFilter != AnimeSongCategory.all &&
            item.category != _categoryFilter) {
          return false;
        }
        if (_myListStatusFilter != 'ALL') {
          final st = item.listStatus?.toUpperCase() ?? '';
          if (_myListStatusFilter == 'CURRENT') {
            if (st != 'CURRENT' && st != 'REPEATING') return false;
          } else if (st != _myListStatusFilter) {
            return false;
          }
        }
        if (_searchQuery.trim().isNotEmpty && !item.matchesQuery(_searchQuery)) {
          return false;
        }
        return true;
      }).toList();
    }

    final base = _searchQuery.trim().isNotEmpty
        ? _exploreSearchResults
        : _trendingExploreSongs;
    if (_categoryFilter == AnimeSongCategory.all) return base;
    return base.where((item) => item.category == _categoryFilter).toList();
  }

  Future<void> _playQueueAt(
    List<AnimeSongItem> queue,
    int index, {
    int fadeInMs = 350,
  }) async {
    final playable = queue.where((s) => s.hasAudio).toList();
    if (playable.isEmpty) return;

    final target = queue[index.clamp(0, queue.length - 1)];
    final playableIndex = playable.indexWhere((s) => s.trackId == target.trackId);
    final safeIdx = playableIndex >= 0 ? playableIndex : 0;
    final track = playable[safeIdx];

    setState(() {
      _activeQueue = playable;
      _activeQueueIndex = safeIdx;
      _userPaused = false;
      _pausedByLifecycle = false;
      _consecutiveErrors = 0;
    });

    await ThemeAudioService.instance.play(
      track.trackId,
      track.audioUrls,
      fadeInMs: fadeInMs,
      volume: 1.0,
    );
  }

  Future<void> _toggleTrackPlayback(
    AnimeSongItem track,
    List<AnimeSongItem> visibleSongs,
  ) async {
    HapticFeedback.lightImpact();
    final audioState = ThemeAudioService.instance.state.value;
    if (audioState.trackId == track.trackId) {
      if (audioState.status == ThemeAudioStatus.playing) {
        setState(() {
          _userPaused = true;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.pause();
        return;
      }
      if (audioState.status == ThemeAudioStatus.loading) {
        setState(() {
          _userPaused = true;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.stop();
        return;
      }
      if (audioState.status == ThemeAudioStatus.paused) {
        setState(() {
          _userPaused = false;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.resume(fadeInMs: 250);
        return;
      }
    }

    final idx = visibleSongs.indexWhere((s) => s.trackId == track.trackId);
    await _playQueueAt(visibleSongs, idx >= 0 ? idx : 0);
  }

  Future<void> _playNextInQueue() async {
    if (_activeQueue.isEmpty) return;
    HapticFeedback.selectionClick();
    final nextIdx = (_activeQueueIndex + 1) % _activeQueue.length;
    await _playQueueAt(_activeQueue, nextIdx);
  }

  Future<void> _playPrevInQueue() async {
    if (_activeQueue.isEmpty) return;
    HapticFeedback.selectionClick();
    final prevIdx = (_activeQueueIndex - 1 + _activeQueue.length) % _activeQueue.length;
    await _playQueueAt(_activeQueue, prevIdx);
  }

  Future<void> _toggleMiniPlayerPlayPause() async {
    final current = _activeTrack;
    if (current == null) return;
    await _toggleTrackPlayback(current, _activeQueue);
  }

  Future<void> _stopMiniPlayer() async {
    setState(() {
      _activeQueue = const [];
      _activeQueueIndex = 0;
      _userPaused = false;
      _pausedByLifecycle = false;
      _consecutiveErrors = 0;
    });
    await ThemeAudioService.instance.stop();
  }

  void _handleTrackCompleted(String completedId) {
    if (!mounted || _userPaused || _activeQueue.isEmpty) return;
    final current = _activeTrack;
    if (current == null || current.trackId != completedId) return;
    _consecutiveErrors = 0;
    final nextIdx = (_activeQueueIndex + 1) % _activeQueue.length;
    unawaited(_playQueueAt(_activeQueue, nextIdx));
  }

  void _handleAudioStateChanged() {
    if (!mounted || _activeQueue.isEmpty) return;
    final current = _activeTrack;
    if (current == null) return;
    final audioState = ThemeAudioService.instance.state.value;
    if (audioState.trackId != current.trackId) return;
    if (audioState.status == ThemeAudioStatus.playing) {
      _consecutiveErrors = 0;
      return;
    }
    if (audioState.status == ThemeAudioStatus.error && !_userPaused) {
      _consecutiveErrors++;
      if (_consecutiveErrors < _activeQueue.length) {
        final nextIdx = (_activeQueueIndex + 1) % _activeQueue.length;
        unawaited(_playQueueAt(_activeQueue, nextIdx));
      }
    }
  }

  Color _badgeColor(AnimeSongCategory category) {
    switch (category) {
      case AnimeSongCategory.opening:
        return _opColor;
      case AnimeSongCategory.ending:
        return _edColor;
      case AnimeSongCategory.insert:
      case AnimeSongCategory.all:
        return _inColor;
    }
  }

  String? _formatDuration(int? sec) {
    if (sec == null || sec <= 0) return null;
    final mins = sec ~/ 60;
    final rem = sec % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  Future<void> _openVideoInApp(AnimeSongItem item) async {
    if (item.videoUrls.isEmpty) return;
    await ThemeAudioService.instance.stop();
    if (!mounted) return;
    InAppVideoDialog.show(
      context,
      url: item.videoUrls.first,
      fallbackUrl: item.videoUrls.length > 1 ? item.videoUrls[1] : null,
      isYoutube: false,
      accentColor: _badgeColor(item.category),
      title: '${item.shortBadge} • ${item.songName}',
    );
  }

  void _copySongInfo(AnimeSongItem item) {
    HapticFeedback.selectionClick();
    Clipboard.setData(
      ClipboardData(
        text: '${item.shortBadge} — ${item.songName} by ${item.artist} (${item.animeTitle})',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied "${item.songName}" to clipboard'),
        duration: const Duration(seconds: 2),
        backgroundColor: context.appAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isAuthenticated = authState is Authenticated;

    ref.listen<AsyncValue<List<Map<String, dynamic>>>>(
      animeListControllerProvider,
      (prev, next) {
        final nextLists = next.valueOrNull;
        if (nextLists != null && isAuthenticated) {
          _loadMyListSongs(nextLists);
        }
      },
    );

    final visibleSongs = _visibleSongs();
    final playableVisible = visibleSongs.where((s) => s.hasAudio).toList();
    final activeAccent = _selectedTab == 0
        ? context.appAccent
        : (context.isYuYuYu ? YuYuYuAssets.shinjuGold : _opColor);

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            Icon(Icons.music_note_rounded, size: 20, color: activeAccent),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Anime Songs',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (playableVisible.isNotEmpty)
            TextButton.icon(
              onPressed: () => _playQueueAt(playableVisible, 0),
              icon: Icon(Icons.play_arrow_rounded, size: 18, color: activeAccent),
              label: Text(
                'Play All',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: activeAccent,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 1. Tab Switcher (My List / Explore)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _buildModeTab(
                    index: 0,
                    label: 'My List',
                    icon: Icons.bookmark_rounded,
                    color: context.appAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildModeTab(
                    index: 1,
                    label: 'Explore',
                    icon: Icons.explore_rounded,
                    color: context.isYuYuYu ? YuYuYuAssets.shinjuGold : _opColor,
                  ),
                ),
              ],
            ),
          ),

          // 2. Search Input Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: AppSpacing.borderRadius12,
                border: Border.all(color: context.appBorder),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (val) {
                  _searchDebounce?.cancel();
                  _onSearchChanged(val);
                  if (_selectedTab == 1) _performExploreSearch(val);
                },
                style: TextStyle(
                  color: context.appTextPrimary,
                  fontSize: 13.5,
                  fontFamily: 'Overpass',
                ),
                decoration: InputDecoration(
                  hintText: _selectedTab == 0
                      ? 'Search anime, song title, or artist in My List...'
                      : 'Search anime, song, or artist globally...',
                  hintStyle: TextStyle(
                    color: context.appTextMuted,
                    fontSize: 12.5,
                    fontFamily: 'Overpass',
                  ),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: activeAccent),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded,
                              size: 16, color: context.appTextSecondary),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                            if (_selectedTab == 1) _performExploreSearch('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),

          // 3. Category & Status Filter Strip
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 8, AppSpacing.p16, 4),
              scrollDirection: Axis.horizontal,
              children: [
                _buildCategoryChip(AnimeSongCategory.all, 'All', activeAccent),
                const SizedBox(width: 6),
                _buildCategoryChip(AnimeSongCategory.opening, 'OP', _opColor),
                const SizedBox(width: 6),
                _buildCategoryChip(AnimeSongCategory.ending, 'ED', _edColor),
                const SizedBox(width: 6),
                _buildCategoryChip(AnimeSongCategory.insert, 'Insert', _inColor),
                if (_selectedTab == 0 && isAuthenticated) ...[
                  const SizedBox(width: 10),
                  Center(
                    child: Container(width: 1, height: 18, color: context.appBorder),
                  ),
                  const SizedBox(width: 10),
                  _buildStatusChip('ALL', 'All Status'),
                  const SizedBox(width: 6),
                  _buildStatusChip('CURRENT', 'Watching'),
                  const SizedBox(width: 6),
                  _buildStatusChip('COMPLETED', 'Completed'),
                  const SizedBox(width: 6),
                  _buildStatusChip('PLANNING', 'Planning'),
                ],
              ],
            ),
          ),

          // 4. Ranked-Time Banner (Explore) or Quick Seed Chips
          if (_selectedTab == 1 && _searchQuery.trim().isEmpty)
            SizedBox(
              height: 34,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
                scrollDirection: Axis.horizontal,
                itemCount: _quickExploreSeeds.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, idx) {
                  final seed = _quickExploreSeeds[idx];
                  return ActionChip(
                    label: Text(
                      seed,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.appTextPrimary,
                      ),
                    ),
                    backgroundColor: context.appSurface,
                    side: BorderSide(color: context.appBorder),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () {
                      _searchController.text = seed;
                      _searchController.selection =
                          TextSelection.collapsed(offset: seed.length);
                      setState(() => _searchQuery = seed);
                      _performExploreSearch(seed);
                    },
                  );
                },
              ),
            ),

          if (_selectedTab == 1 && _isRankedTimeFallback && _searchQuery.trim().isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 15, color: Colors.amberAccent),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'AMQ ranked time active — searching by anime title',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.amberAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 5. Songs List Body
          Expanded(
            child: _buildBody(
              isAuthenticated: isAuthenticated,
              visibleSongs: visibleSongs,
              activeAccent: activeAccent,
            ),
          ),

          // 6. Sticky Mini-Player
          if (_activeQueue.isNotEmpty) _buildMiniPlayer(activeAccent),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required int index,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedTab == index;
    final fg = isSelected
        ? (color.computeLuminance() > 0.55 ? Colors.black : Colors.white)
        : context.appTextSecondary;
    return GestureDetector(
      onTap: () => _switchTab(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? color : context.appSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : context.appBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(
    AnimeSongCategory category,
    String label,
    Color color,
  ) {
    final selected = _categoryFilter == category;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _categoryFilter = category);
        if (_selectedTab == 1 && _searchQuery.trim().isNotEmpty) {
          _performExploreSearch(_searchQuery);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.2) : context.appSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? color : context.appBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? color : context.appTextSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String value, String label) {
    final selected = _myListStatusFilter == value;
    final color = context.appAccent;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _myListStatusFilter = value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : context.appSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? color : context.appBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? color : context.appTextSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required bool isAuthenticated,
    required List<AnimeSongItem> visibleSongs,
    required Color activeAccent,
  }) {
    if (_selectedTab == 0) {
      if (!isAuthenticated) {
        return EmptyView(
          title: 'Sign in for My List Songs',
          subtitle:
              'Connect your AniList account to browse and play theme songs from your Anime List, or switch to Explore.',
          icon: Icons.music_note_rounded,
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                style: ElevatedButton.styleFrom(backgroundColor: context.appAccent),
                child: const Text('Sign In'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => _switchTab(1),
                child: const Text('Explore Songs'),
              ),
            ],
          ),
        );
      }

      final animeListAsync = ref.watch(animeListControllerProvider);
      if (animeListAsync.isLoading && _myListSongs.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_isLoadingMyList && _myListSongs.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_myListError != null && _myListSongs.isEmpty) {
        return ErrorView(
          message: _myListError!,
          onRetry: () {
            final rawLists = ref.read(animeListControllerProvider).valueOrNull;
            if (rawLists != null) _loadMyListSongs(rawLists);
          },
        );
      }
      if (visibleSongs.isEmpty) {
        return EmptyView(
          title: 'No matching anime songs',
          subtitle: _searchQuery.trim().isNotEmpty
              ? 'Try another anime title, song name, or check Explore.'
              : 'No theme songs found for this filter yet.',
          icon: Icons.queue_music_rounded,
          action: OutlinedButton(
            onPressed: () => _switchTab(1),
            child: const Text('Search in Explore'),
          ),
        );
      }

      final canLoadMore = _searchQuery.trim().isEmpty &&
          _loadedMyListAnimeCount < _totalMyListAnimeCount;

      return RefreshIndicator(
        onRefresh: () async {
          final rawLists = ref.read(animeListControllerProvider).valueOrNull;
          if (rawLists != null) await _loadMyListSongs(rawLists);
        },
        child: _buildSongListView(
          visibleSongs: visibleSongs,
          footer: canLoadMore
              ? Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 16),
                  child: Center(
                    child: OutlinedButton.icon(
                      onPressed: _isLoadingMyList
                          ? null
                          : () {
                              setState(() => _myListAnimeLimit += 30);
                              final rawLists =
                                  ref.read(animeListControllerProvider).valueOrNull;
                              if (rawLists != null) _loadMyListSongs(rawLists);
                            },
                      icon: _isLoadingMyList
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.expand_more_rounded, size: 18),
                      label: Text(
                        'Load more anime ($_loadedMyListAnimeCount/$_totalMyListAnimeCount)',
                      ),
                    ),
                  ),
                )
              : null,
        ),
      );
    }

    // Explore Tab
    if (_isLoadingExplore && visibleSongs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_exploreError != null && visibleSongs.isEmpty) {
      return ErrorView(
        message: _exploreError!,
        onRetry: () {
          if (_searchQuery.trim().isNotEmpty) {
            _performExploreSearch(_searchQuery);
          } else {
            _loadTrendingExplore();
          }
        },
      );
    }
    if (visibleSongs.isEmpty) {
      return EmptyView(
        title: _searchQuery.trim().isNotEmpty
            ? 'No songs matched "$_searchQuery"'
            : 'Discover Anime Songs',
        subtitle: 'Search by anime title, opening/ending name, or artist.',
        icon: Icons.music_off_rounded,
      );
    }

    return _buildSongListView(
      visibleSongs: visibleSongs,
      header: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Text(
              _searchQuery.trim().isEmpty
                  ? 'Trending Anime Songs'
                  : '${visibleSongs.length} song${visibleSongs.length == 1 ? '' : 's'} found',
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.appTextSecondary,
              ),
            ),
            const Spacer(),
            if (_isLoadingExplore)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongListView({
    required List<AnimeSongItem> visibleSongs,
    Widget? header,
    Widget? footer,
  }) {
    final extraTop = header != null ? 1 : 0;
    final extraBottom = footer != null ? 1 : 0;
    return ValueListenableBuilder<ThemeAudioState>(
      valueListenable: ThemeAudioService.instance.state,
      builder: (context, audioState, _) {
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 8, AppSpacing.p16, 18),
          itemCount: visibleSongs.length + extraTop + extraBottom,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (header != null && index == 0) return header;
            final songIdx = index - extraTop;
            if (footer != null && songIdx >= visibleSongs.length) return footer;
            final song = visibleSongs[songIdx];
            return _buildSongTile(song, visibleSongs, audioState);
          },
        );
      },
    );
  }

  Widget _buildSongTile(
    AnimeSongItem item,
    List<AnimeSongItem> visibleSongs,
    ThemeAudioState audioState,
  ) {
    final badgeColor = _badgeColor(item.category);
    final isThisTrack = audioState.trackId == item.trackId;
    final isLoading = isThisTrack && audioState.status == ThemeAudioStatus.loading;
    final isPlaying = isThisTrack && audioState.status == ThemeAudioStatus.playing;
    final durationLabel = _formatDuration(item.songLengthSeconds);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isThisTrack && (isPlaying || isLoading)
            ? badgeColor.withValues(alpha: 0.08)
            : context.appCard,
        borderRadius: AppSpacing.borderRadius12,
        border: Border.all(
          color: isThisTrack && (isPlaying || isLoading)
              ? badgeColor.withValues(alpha: 0.55)
              : context.appBorder,
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: item.anilistId == null
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MediaDetailScreen(mediaId: item.anilistId!),
                      ),
                    );
                  },
            child: AppNetworkImage(
              imageUrl: item.coverUrl,
              width: 44,
              height: 62,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        item.shortBadge,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.songName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isPlaying ? badgeColor : context.appTextPrimary,
                        ),
                      ),
                    ),
                    if (durationLabel != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        durationLabel,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: context.appTextMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.animeTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.appAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          if (item.hasAudio)
            SizedBox(
              width: 34,
              height: 34,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: isPlaying ? 'Pause preview' : 'Play preview in app',
                icon: isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: badgeColor,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_filled_rounded,
                        color: badgeColor,
                        size: 28,
                      ),
                onPressed: () => _toggleTrackPlayback(item, visibleSongs),
              ),
            ),
          if (item.hasVideo)
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: 'Watch video in app',
                icon: Icon(
                  Icons.ondemand_video_rounded,
                  size: 20,
                  color: context.appTextSecondary,
                ),
                onPressed: () => _openVideoInApp(item),
              ),
            ),
          SizedBox(
            width: 30,
            height: 32,
            child: PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              tooltip: 'Open link & options',
              icon: Icon(
                Icons.more_vert_rounded,
                size: 19,
                color: context.appTextSecondary,
              ),
              color: context.appSurface,
              onSelected: (value) {
                if (value == 'open_audio' && item.hasAudio) {
                  launchExternalVideoOrWebUrl(item.audioUrls.first);
                } else if (value == 'open_video' && item.hasVideo) {
                  launchExternalVideoOrWebUrl(item.videoUrls.first);
                } else if (value == 'open_anime' && item.anilistId != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MediaDetailScreen(mediaId: item.anilistId!),
                    ),
                  );
                } else if (value == 'copy') {
                  _copySongInfo(item);
                }
              },
              itemBuilder: (_) => [
                if (item.hasAudio)
                  const PopupMenuItem<String>(
                    value: 'open_audio',
                    child: Row(
                      children: [
                        Icon(Icons.audiotrack_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Audio Link', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                if (item.hasVideo)
                  const PopupMenuItem<String>(
                    value: 'open_video',
                    child: Row(
                      children: [
                        Icon(Icons.videocam_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Video Link', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                if (item.anilistId != null)
                  const PopupMenuItem<String>(
                    value: 'open_anime',
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('Open Anime Detail', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                const PopupMenuItem<String>(
                  value: 'copy',
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Copy Track Info', style: TextStyle(fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPlayer(Color activeAccent) {
    final track = _activeTrack;
    if (track == null) return const SizedBox.shrink();

    return ValueListenableBuilder<ThemeAudioState>(
      valueListenable: ThemeAudioService.instance.state,
      builder: (context, audioState, _) {
        final isCurrent = audioState.trackId == track.trackId;
        final isLoading = isCurrent && audioState.status == ThemeAudioStatus.loading;
        final isPlaying = isCurrent && audioState.status == ThemeAudioStatus.playing;
        final badgeColor = _badgeColor(track.category);
        final safeIdx = _activeQueueIndex.clamp(0, _activeQueue.length - 1);

        return SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: activeAccent.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                AppNetworkImage(
                  imageUrl: track.coverUrl,
                  width: 34,
                  height: 46,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              track.shortBadge,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              track.songName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: context.appTextPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${safeIdx + 1}/${_activeQueue.length}',
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: context.appTextMuted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${track.artist} · ${track.animeTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 10.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _activeQueue.length > 1 ? _playPrevInQueue : null,
                  tooltip: 'Previous track',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(28, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 28, height: 32),
                  icon: Icon(
                    Icons.skip_previous_rounded,
                    size: 20,
                    color: _activeQueue.length > 1
                        ? context.appTextPrimary
                        : context.appTextMuted,
                  ),
                ),
                IconButton(
                  onPressed: _toggleMiniPlayerPlayPause,
                  tooltip: (isPlaying || isLoading) ? 'Pause' : 'Resume',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(32, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                  icon: isLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: activeAccent,
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 22,
                          color: activeAccent,
                        ),
                ),
                IconButton(
                  onPressed: _activeQueue.length > 1 ? _playNextInQueue : null,
                  tooltip: 'Next track',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(28, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 28, height: 32),
                  icon: Icon(
                    Icons.skip_next_rounded,
                    size: 20,
                    color: _activeQueue.length > 1
                        ? context.appTextPrimary
                        : context.appTextMuted,
                  ),
                ),
                IconButton(
                  onPressed: _stopMiniPlayer,
                  tooltip: 'Stop player',
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(26, 32),
                    padding: EdgeInsets.zero,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 26, height: 32),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
