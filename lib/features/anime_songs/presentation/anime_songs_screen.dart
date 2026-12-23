import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/utils/text_util.dart';
import '../../../core/utils/theme_song_util.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/widgets/in_app_video_dialog.dart';
import '../../../shared/widgets/mankai_load_more_button.dart';
import '../../../shared/widgets/mankai_search_field.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../mal_addon/data/mal_api_client.dart';
import '../../mal_addon/data/mal_models.dart';
import '../../mal_addon/presentation/mal_addon_controller.dart';
import '../../mal_addon/presentation/mal_media_detail_screen.dart';
import '../../media_detail/data/theme_audio_service.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_list/data/media_list_repository.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/anime_songs_repository.dart';
import 'widgets/anime_songs_browse_account_dialog.dart';
import 'widgets/anime_songs_filter_sheet.dart';
import 'widgets/anime_songs_mini_player.dart';
import 'widgets/anime_songs_song_tile.dart';

class AnimeSongsScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = My List, 1 = Explore
  final int? userId;
  final String? userName;

  const AnimeSongsScreen({
    super.key,
    this.initialTab = 0,
    this.userId,
    this.userName,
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
  int? _targetUserId;
  String? _targetUserName;
  bool _targetIsMal = false;
  List<MalListEntry>? _foreignMalEntries;
  bool _isLoadingForeignList = false;
  String? _foreignListError;
  List<Map<String, dynamic>>? _foreignRawLists;
  int _foreignListSeq = 0;

  String _searchQuery = '';
  AnimeSongCategory _categoryFilter = AnimeSongCategory.all;
  String _myListStatusFilter = 'ALL'; // ALL, CURRENT, COMPLETED, PLANNING
  String? _seasonFilter; // WINTER, SPRING, SUMMER, FALL
  int? _yearFilter;
  AnimeSongSort _sortBy = AnimeSongSort.defaultOrder;
  AniSongDbFilter _anisongFilter = const AniSongDbFilter();
  String _lastLoadedMyListKey = '';

  // My List state
  int _myListAnimeLimit = 30;
  int _loadedMyListAnimeCount = 0;
  int _totalMyListAnimeCount = 0;
  bool _isLoadingMyList = false;
  String? _myListError;
  List<AnimeSongItem> _myListSongs = const [];
  int _myListRequestSeq = 0;
  List<MalListEntry>? _cachedMalAnimeList;

  // My List full search state (song title + artist + anime title)
  bool _isSearchingMyList = false;
  String? _myListSearchError;
  List<AnimeSongItem> _myListSearchResults = const [];
  bool _isMyListRankedTimeFallback = false;
  int _myListSearchSeq = 0;

  // Explore state
  static const int _exploreSearchPageSize = 40;
  bool _isLoadingExplore = false;
  bool _isLoadingMoreExplore = false;
  String? _exploreError;
  List<AnimeSongItem> _trendingExploreSongs = const [];
  int _exploreTrendingPage = 1;
  bool _exploreTrendingHasNextPage = false;
  List<AnimeSongItem> _exploreFilteredSongs = const [];
  int _exploreFilteredPage = 1;
  bool _exploreFilteredHasNextPage = false;
  List<AnimeSongItem> _exploreSearchResults = const [];
  int _exploreSearchVisibleLimit = _exploreSearchPageSize;
  bool _isRankedTimeFallback = false;
  int _exploreRequestSeq = 0;

  // Sticky Mini-Player & Auto-Next Playlist state
  List<AnimeSongItem> _activeQueue = const [];
  int _activeQueueIndex = 0;
  bool _userPaused = false;
  bool _pausedByLifecycle = false;
  int _consecutiveErrors = 0;
  StreamSubscription<String>? _trackCompletedSub;

  bool get _isViewingOtherUser =>
      _targetUserId != null || (_targetIsMal && _targetUserName != null);

  bool get _hasActiveFiltersOrSort =>
      _seasonFilter != null ||
      _yearFilter != null ||
      _sortBy != AnimeSongSort.defaultOrder ||
      _anisongFilter.hasNonDefaultFilters;

  List<Map<String, dynamic>>? _activeRawLists() {
    if (_targetIsMal) return null;
    if (_isViewingOtherUser) return _foreignRawLists;
    return ref.read(animeListControllerProvider).valueOrNull;
  }

  Future<List<MalListEntry>> _getMalOnlyEntries(
    List<Map<String, dynamic>> rawAniLists,
  ) async {
    if (_isViewingOtherUser) return const [];
    final malState = ref.read(malAddonControllerProvider);
    if (!malState.enabled || !malState.isConnected) return const [];

    try {
      _cachedMalAnimeList ??= await ref
          .read(malApiClientProvider)
          .fetchUserMediaList(isManga: false);
    } catch (_) {
      return const [];
    }

    final malList = _cachedMalAnimeList;
    if (malList == null || malList.isEmpty) return const [];

    final aniMalIds = <int>{};
    for (final group in rawAniLists) {
      final entries = (group['entries'] as List?) ?? const [];
      for (final raw in entries) {
        if (raw is Map) {
          final media = raw['media'];
          if (media is Map) {
            final mid = (media['idMal'] as num?)?.toInt();
            if (mid != null && mid > 0) aniMalIds.add(mid);
          }
        }
      }
    }
    return malList.where((e) => !aniMalIds.contains(e.malId)).toList();
  }

  void _openSongAnimeDetail(AnimeSongItem item) {
    if (item.anilistId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MediaDetailScreen(mediaId: item.anilistId!),
        ),
      );
      return;
    }
    final malId = item.malId;
    if (malId != null && malId > 0) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MalMediaDetailScreen(malId: malId, isManga: false),
        ),
      );
    }
  }

  String _currentMyListFilterKey() {
    final who = _targetIsMal
        ? 'mal:${_targetUserName ?? ""}'
        : (_targetUserId?.toString() ?? 'me');
    return '$who|$_myListStatusFilter|${_seasonFilter ?? ""}|${_yearFilter ?? ""}|${_sortBy.name}|${_anisongFilter.cacheSignature}';
  }

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
    _targetUserId = widget.userId;
    _targetUserName = widget.userName;
    WidgetsBinding.instance.addObserver(this);
    _trackCompletedSub =
        ThemeAudioService.instance.onTrackCompleted.listen(_handleTrackCompleted);
    ThemeAudioService.instance.state.addListener(_handleAudioStateChanged);

    Future.microtask(() {
      if (!mounted) return;
      if (_isViewingOtherUser) {
        _loadForeignUserLists(_targetUserId!);
      } else {
        final auth = ref.read(authControllerProvider);
        if (auth is Authenticated) {
          final rawLists = ref.read(animeListControllerProvider).valueOrNull;
          if (rawLists != null) {
            _loadMyListSongs(rawLists);
          }
        }
      }
      if (_selectedTab == 1) {
        _loadExploreDefaultOrFiltered();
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

  String _friendlyErrorMessage(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        return 'Connection timed out while fetching songs. Please try again.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'Network unavailable. Check your internet connection and retry.';
      }
      final code = e.response?.statusCode;
      if (code != null && code >= 500) {
        return 'AniSongDB server is temporarily busy ($code). Please tap Try Again.';
      }
      return 'Unable to load anime songs right now. Please try again.';
    }
    return 'Unable to load anime songs right now. Please try again.';
  }

  List<int> _findMatchingAnimeIdsInRawList(
    List<Map<String, dynamic>> rawLists,
    String query, {
    String statusFilter = 'ALL',
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final upperFilter = statusFilter.toUpperCase();
    final List<int> ids = [];
    final Set<int> seen = {};
    for (final group in rawLists) {
      final groupStatus = (group['status'] as String?)?.toUpperCase() ?? '';
      final entries =
          (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final e in entries) {
        final entryStatus = (e['status'] as String? ?? groupStatus).toUpperCase();
        if (upperFilter != 'ALL') {
          if (upperFilter == 'CURRENT') {
            if (entryStatus != 'CURRENT' && entryStatus != 'REPEATING') continue;
          } else if (entryStatus != upperFilter) {
            continue;
          }
        }
        final media = e['media'] as Map<String, dynamic>?;
        final id = media?['id'] as int?;
        if (id == null || !seen.add(id)) continue;
        final title = media?['title'] as Map<String, dynamic>?;
        final synonyms = (media?['synonyms'] as List?)?.whereType<String>().join(' ') ?? '';
        final haystack = [
          title?['romaji'] as String? ?? '',
          title?['english'] as String? ?? '',
          title?['native'] as String? ?? '',
          title?['userPreferred'] as String? ?? '',
          synonyms,
        ].join(' ').toLowerCase();
        if (haystack.contains(q)) {
          ids.add(id);
          if (ids.length >= 25) return ids;
        }
      }
    }
    return ids;
  }

  Future<void> _loadForeignUserLists(int userId) async {
    final seq = ++_foreignListSeq;
    setState(() {
      _targetIsMal = false;
      _foreignMalEntries = null;
      _isLoadingForeignList = true;
      _foreignListError = null;
      _foreignRawLists = null;
      _myListSongs = const [];
      _myListSearchResults = const [];
      _myListError = null;
      _myListSearchError = null;
      _myListAnimeLimit = 30;
      _loadedMyListAnimeCount = 0;
      _totalMyListAnimeCount = 0;
      _lastLoadedMyListKey = '';
    });
    try {
      final rawLists = await ref
          .read(mediaListRepositoryProvider)
          .fetchUserMediaLists(userId: userId, type: 'ANIME');
      if (!mounted || seq != _foreignListSeq) return;
      setState(() {
        _foreignRawLists = rawLists;
        _isLoadingForeignList = false;
      });
      await _loadMyListSongs(rawLists);
      if (_searchQuery.trim().isNotEmpty) {
        await _performMyListSearch(_searchQuery);
      }
    } catch (e) {
      if (!mounted || seq != _foreignListSeq) return;
      setState(() {
        _foreignListError = _friendlyErrorMessage(e);
        _isLoadingForeignList = false;
      });
    }
  }

  Future<void> _loadForeignMalUserSongs({bool resetLimit = false}) async {
    final entries = _foreignMalEntries;
    if (entries == null) return;
    final reqId = ++_myListRequestSeq;
    if (resetLimit) {
      _myListAnimeLimit = 30;
    }
    setState(() {
      _isLoadingMyList = true;
      _myListError = null;
    });
    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final page = await repo.fetchMalUserSongsPage(
        malEntries: entries,
        titleLanguage: titleLang,
        statusFilter: _myListStatusFilter,
        seasonFilter: _seasonFilter,
        yearFilter: _yearFilter,
        sort: _sortBy,
        limit: _myListAnimeLimit,
        anisongFilter: _anisongFilter,
      );
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListSongs = page.items;
        _loadedMyListAnimeCount = page.loadedAnimeCount;
        _totalMyListAnimeCount = page.totalAnimeCount;
        _lastLoadedMyListKey = _currentMyListFilterKey();
        _isLoadingMyList = false;
      });
    } catch (e) {
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListError = _friendlyErrorMessage(e);
        _isLoadingMyList = false;
      });
    }
  }

  void _resetToOwnList() {
    HapticFeedback.selectionClick();
    _foreignListSeq++;
    _myListSearchSeq++;
    setState(() {
      _targetUserId = null;
      _targetUserName = null;
      _targetIsMal = false;
      _foreignMalEntries = null;
      _foreignRawLists = null;
      _foreignListError = null;
      _isLoadingForeignList = false;
      _myListSongs = const [];
      _myListSearchResults = const [];
      _myListError = null;
      _myListSearchError = null;
      _isSearchingMyList = false;
      _isMyListRankedTimeFallback = false;
      _myListAnimeLimit = 30;
      _loadedMyListAnimeCount = 0;
      _totalMyListAnimeCount = 0;
      _lastLoadedMyListKey = '';
    });
    final auth = ref.read(authControllerProvider);
    final rawLists = ref.read(animeListControllerProvider).valueOrNull;
    if (auth is Authenticated && rawLists != null) {
      _loadMyListSongs(rawLists).then((_) {
        if (mounted && _searchQuery.trim().isNotEmpty) {
          _performMyListSearch(_searchQuery);
        }
      });
    }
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
        statusFilter: _myListStatusFilter,
        seasonFilter: _seasonFilter,
        yearFilter: _yearFilter,
        sort: _sortBy,
        limit: _myListAnimeLimit,
        priorityAnilistIds: priorityIds,
        anisongFilter: _anisongFilter,
      );
      List<AnimeSongItem> mergedItems = page.items;
      final malOnly = await _getMalOnlyEntries(rawLists);
      if (malOnly.isNotEmpty) {
        final malSongs = await repo.fetchSongsForMalEntries(
          malOnlyEntries: malOnly,
          titleLanguage: titleLang,
          statusFilter: _myListStatusFilter,
          seasonFilter: _seasonFilter,
          yearFilter: _yearFilter,
          anisongFilter: _anisongFilter,
        );
        if (malSongs.isNotEmpty) {
          final seen = <String>{for (final it in mergedItems) it.trackId};
          final next = List<AnimeSongItem>.from(mergedItems);
          for (final s in malSongs) {
            if (seen.add(s.trackId)) next.add(s);
          }
          mergedItems = AnimeSongsRepository.sortSongs(next, _sortBy);
        }
      }
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListSongs = mergedItems;
        _loadedMyListAnimeCount = page.loadedAnimeCount;
        _totalMyListAnimeCount = page.totalAnimeCount;
        _lastLoadedMyListKey = _currentMyListFilterKey();
        _isLoadingMyList = false;
      });
    } catch (e) {
      if (!mounted || reqId != _myListRequestSeq) return;
      setState(() {
        _myListError = _friendlyErrorMessage(e);
        _isLoadingMyList = false;
      });
    }
  }

  Future<void> _performMyListSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _myListSearchSeq++;
      setState(() {
        _myListSearchResults = const [];
        _myListSearchError = null;
        _isSearchingMyList = false;
        _isMyListRankedTimeFallback = false;
      });
      return;
    }

    if (_targetIsMal) {
      final entries = _foreignMalEntries;
      if (entries == null) return;
      final seq = ++_myListSearchSeq;
      setState(() {
        _isSearchingMyList = true;
        _myListSearchError = null;
      });
      try {
        final repo = ref.read(animeSongsRepositoryProvider);
        final titleLang = ref.read(titleLanguageProvider);
        final res = await repo.searchMalUserSongs(
          query: trimmed,
          malEntries: entries,
          titleLanguage: titleLang,
          statusFilter: _myListStatusFilter,
          seasonFilter: _seasonFilter,
          yearFilter: _yearFilter,
          anisongFilter: _anisongFilter,
        );
        if (!mounted || seq != _myListSearchSeq) return;
        setState(() {
          _myListSearchResults = res.items;
          _isMyListRankedTimeFallback = res.isRankedTimeFallback;
          _isSearchingMyList = false;
        });
      } catch (e) {
        if (!mounted || seq != _myListSearchSeq) return;
        setState(() {
          _myListSearchError = _friendlyErrorMessage(e);
          _isSearchingMyList = false;
        });
      }
      return;
    }

    final rawLists = _activeRawLists();
    if (rawLists == null) return;

    final seq = ++_myListSearchSeq;
    setState(() {
      _isSearchingMyList = true;
      _myListSearchError = null;
    });

    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final priorityIds = _findMatchingAnimeIdsInRawList(
        rawLists,
        trimmed,
        statusFilter: _myListStatusFilter,
      );
      final res = await repo.searchMyListSongs(
        query: trimmed,
        rawMediaLists: rawLists,
        titleLanguage: titleLang,
        statusFilter: _myListStatusFilter,
        seasonFilter: _seasonFilter,
        yearFilter: _yearFilter,
        priorityAnilistIds: priorityIds,
        anisongFilter: _anisongFilter,
      );
      List<AnimeSongItem> mergedSearch = res.items;
      final malOnly = await _getMalOnlyEntries(rawLists);
      if (malOnly.isNotEmpty) {
        final malSongs = await repo.fetchSongsForMalEntries(
          malOnlyEntries: malOnly,
          titleLanguage: titleLang,
          statusFilter: _myListStatusFilter,
          seasonFilter: _seasonFilter,
          yearFilter: _yearFilter,
          anisongFilter: _anisongFilter,
        );
        final matchingMal = malSongs
            .where((s) => s.matchesQuery(trimmed, filter: _anisongFilter))
            .toList();
        if (matchingMal.isNotEmpty) {
          final seen = <String>{for (final it in mergedSearch) it.trackId};
          final next = List<AnimeSongItem>.from(mergedSearch);
          for (final s in matchingMal) {
            if (seen.add(s.trackId)) next.add(s);
          }
          mergedSearch = next;
        }
      }
      if (!mounted || seq != _myListSearchSeq) return;
      setState(() {
        _myListSearchResults = mergedSearch;
        _isMyListRankedTimeFallback = res.isRankedTimeFallback;
        _isSearchingMyList = false;
      });
    } catch (e) {
      if (!mounted || seq != _myListSearchSeq) return;
      setState(() {
        _myListSearchError = _friendlyErrorMessage(e);
        _isSearchingMyList = false;
      });
    }
  }

  List<AnimeSongItem> _mergeUniqueSongs(
    List<AnimeSongItem> existing,
    List<AnimeSongItem> incoming,
  ) {
    final seen = <String>{for (final s in existing) s.trackId};
    final merged = List<AnimeSongItem>.from(existing);
    for (final s in incoming) {
      if (seen.add(s.trackId)) merged.add(s);
    }
    return merged;
  }

  Future<void> _loadExploreDefaultOrFiltered({bool forceReload = false}) async {
    if (_seasonFilter != null || _yearFilter != null) {
      final reqId = ++_exploreRequestSeq;
      setState(() {
        _isLoadingExplore = true;
        _isLoadingMoreExplore = false;
        _exploreError = null;
        _isRankedTimeFallback = false;
        _exploreFilteredPage = 1;
        _exploreFilteredHasNextPage = false;
        _exploreFilteredSongs = const [];
      });
      try {
        final repo = ref.read(animeSongsRepositoryProvider);
        final titleLang = ref.read(titleLanguageProvider);
        final page = await repo.fetchExploreSongsByFilterPage(
          titleLanguage: titleLang,
          season: _seasonFilter,
          year: _yearFilter,
          page: 1,
        );
        if (!mounted || reqId != _exploreRequestSeq) return;
        setState(() {
          _exploreFilteredSongs = page.items;
          _exploreFilteredPage = page.currentPage;
          _exploreFilteredHasNextPage = page.hasNextPage;
          _isLoadingExplore = false;
        });
      } catch (e) {
        if (!mounted || reqId != _exploreRequestSeq) return;
        setState(() {
          _exploreError = _friendlyErrorMessage(e);
          _isLoadingExplore = false;
        });
      }
      return;
    }

    if (!forceReload && _trendingExploreSongs.isNotEmpty) return;
    final reqId = ++_exploreRequestSeq;
    setState(() {
      _isLoadingExplore = true;
      _isLoadingMoreExplore = false;
      _exploreError = null;
      _isRankedTimeFallback = false;
      _exploreTrendingPage = 1;
      _exploreTrendingHasNextPage = false;
    });
    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final page = await repo.fetchTrendingExploreSongsPage(
        titleLanguage: titleLang,
        page: 1,
      );
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _trendingExploreSongs = page.items;
        _exploreTrendingPage = page.currentPage;
        _exploreTrendingHasNextPage = page.hasNextPage;
        _isLoadingExplore = false;
      });
    } catch (e) {
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        _exploreError = _friendlyErrorMessage(e);
        _isLoadingExplore = false;
      });
    }
  }

  Future<void> _loadMoreExplore() async {
    if (_isLoadingExplore || _isLoadingMoreExplore) return;
    if (_searchQuery.trim().isNotEmpty) {
      setState(() => _exploreSearchVisibleLimit += _exploreSearchPageSize);
      return;
    }

    final isFiltered = _seasonFilter != null || _yearFilter != null;
    final hasMore =
        isFiltered ? _exploreFilteredHasNextPage : _exploreTrendingHasNextPage;
    if (!hasMore) return;

    final nextPage =
        (isFiltered ? _exploreFilteredPage : _exploreTrendingPage) + 1;
    final reqId = ++_exploreRequestSeq;
    setState(() => _isLoadingMoreExplore = true);

    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final page = isFiltered
          ? await repo.fetchExploreSongsByFilterPage(
              titleLanguage: titleLang,
              season: _seasonFilter,
              year: _yearFilter,
              page: nextPage,
            )
          : await repo.fetchTrendingExploreSongsPage(
              titleLanguage: titleLang,
              page: nextPage,
            );
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() {
        if (isFiltered) {
          _exploreFilteredSongs =
              _mergeUniqueSongs(_exploreFilteredSongs, page.items);
          _exploreFilteredPage = page.currentPage;
          _exploreFilteredHasNextPage = page.hasNextPage;
        } else {
          _trendingExploreSongs =
              _mergeUniqueSongs(_trendingExploreSongs, page.items);
          _exploreTrendingPage = page.currentPage;
          _exploreTrendingHasNextPage = page.hasNextPage;
        }
        _isLoadingMoreExplore = false;
      });
    } catch (e) {
      if (!mounted || reqId != _exploreRequestSeq) return;
      setState(() => _isLoadingMoreExplore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyErrorMessage(e))),
      );
    }
  }

  Future<void> _performExploreSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _exploreSearchResults = const [];
        _exploreSearchVisibleLimit = _exploreSearchPageSize;
        _isLoadingMoreExplore = false;
        _isRankedTimeFallback = false;
        _exploreError = null;
      });
      await _loadExploreDefaultOrFiltered();
      return;
    }

    final reqId = ++_exploreRequestSeq;
    setState(() {
      _isLoadingExplore = true;
      _isLoadingMoreExplore = false;
      _exploreSearchVisibleLimit = _exploreSearchPageSize;
      _exploreError = null;
    });

    try {
      final repo = ref.read(animeSongsRepositoryProvider);
      final titleLang = ref.read(titleLanguageProvider);
      final result = await repo.searchExploreSongs(
        query: trimmed,
        titleLanguage: titleLang,
        anisongFilter: _anisongFilter,
        seasonFilter: _seasonFilter,
        yearFilter: _yearFilter,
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
        _exploreError = _friendlyErrorMessage(e);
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
    } else {
      if (raw.trim().isEmpty) {
        _performMyListSearch('');
      } else {
        _searchDebounce = Timer(const Duration(milliseconds: 320), () {
          if (!mounted) return;
          _performMyListSearch(raw);
        });
      }
    }
  }

  void _switchTab(int tabIndex) {
    if (_selectedTab == tabIndex) return;
    HapticFeedback.selectionClick();
    _searchDebounce?.cancel();
    setState(() => _selectedTab = tabIndex);
    if (tabIndex == 0) {
      if (_targetIsMal && _foreignMalEntries != null) {
        if (_myListSongs.isEmpty ||
            _lastLoadedMyListKey != _currentMyListFilterKey()) {
          _loadForeignMalUserSongs().then((_) {
            if (mounted && _searchQuery.trim().isNotEmpty) {
              _performMyListSearch(_searchQuery);
            }
          });
        } else if (_searchQuery.trim().isNotEmpty &&
            _myListSearchResults.isEmpty) {
          _performMyListSearch(_searchQuery);
        }
        return;
      }
      final rawLists = _activeRawLists();
      final canReadList =
          _isViewingOtherUser || ref.read(authControllerProvider) is Authenticated;
      if (canReadList && rawLists != null) {
        if (_myListSongs.isEmpty ||
            _lastLoadedMyListKey != _currentMyListFilterKey()) {
          _loadMyListSongs(rawLists).then((_) {
            if (mounted && _searchQuery.trim().isNotEmpty) {
              _performMyListSearch(_searchQuery);
            }
          });
        } else if (_searchQuery.trim().isNotEmpty &&
            _myListSearchResults.isEmpty) {
          _performMyListSearch(_searchQuery);
        }
      }
    } else {
      if (_searchQuery.trim().isNotEmpty) {
        _performExploreSearch(_searchQuery);
      } else {
        _loadExploreDefaultOrFiltered();
      }
    }
  }

  void _applyFilterAndSort({
    required String? season,
    required int? year,
    required AnimeSongSort sort,
    AniSongDbFilter? anisongFilter,
  }) {
    setState(() {
      _seasonFilter = season;
      _yearFilter = year;
      _sortBy = sort;
      if (anisongFilter != null) _anisongFilter = anisongFilter;
      _myListAnimeLimit = 30;
    });
    if (_selectedTab == 0) {
      if (_targetIsMal) {
        _loadForeignMalUserSongs();
        if (_searchQuery.trim().isNotEmpty) {
          _performMyListSearch(_searchQuery);
        }
        return;
      }
      final rawLists = _activeRawLists();
      if (rawLists != null) {
        _loadMyListSongs(rawLists);
        if (_searchQuery.trim().isNotEmpty) {
          _performMyListSearch(_searchQuery);
        }
      }
    } else {
      if (_searchQuery.trim().isNotEmpty) {
        _performExploreSearch(_searchQuery);
      } else {
        _loadExploreDefaultOrFiltered();
      }
    }
  }

  List<AnimeSongItem> _visibleSongs() {
    if (_selectedTab == 0) {
      final List<AnimeSongItem> source;
      if (_searchQuery.trim().isNotEmpty) {
        final merged = <AnimeSongItem>[];
        final seen = <String>{};
        for (final item in _myListSearchResults) {
          if (seen.add(item.trackId)) merged.add(item);
        }
        for (final item in _myListSongs) {
          if (item.matchesQuery(_searchQuery, filter: _anisongFilter) &&
              seen.add(item.trackId)) {
            merged.add(item);
          }
        }
        source = merged;
      } else {
        source = _myListSongs;
      }

      final catAndStatus = source.where((item) {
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
        return true;
      }).toList();

      final bySeasonYear = AnimeSongsRepository.filterBySeasonAndYear(
        catAndStatus,
        seasonFilter: _seasonFilter,
        yearFilter: _yearFilter,
      );
      final byAniSong = AnimeSongsRepository.applyAniSongFilter(
        bySeasonYear,
        _anisongFilter,
      );
      return AnimeSongsRepository.sortSongs(byAniSong, _sortBy);
    }

    final base = _searchQuery.trim().isNotEmpty
        ? _exploreSearchResults
        : ((_seasonFilter != null || _yearFilter != null)
            ? _exploreFilteredSongs
            : _trendingExploreSongs);
    final byCategory = _categoryFilter == AnimeSongCategory.all
        ? base
        : base.where((item) => item.category == _categoryFilter).toList();
    final bySeasonYear = AnimeSongsRepository.filterBySeasonAndYear(
      byCategory,
      seasonFilter: _seasonFilter,
      yearFilter: _yearFilter,
    );
    final byAniSong = AnimeSongsRepository.applyAniSongFilter(
      bySeasonYear,
      _anisongFilter,
    );
    return AnimeSongsRepository.sortSongs(byAniSong, _sortBy);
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
      title: track.songName,
      artist: track.artist,
      animeTitle: track.animeTitle,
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

  void _copySongInfo(AnimeSongItem item) =>
      ThemeSongUtil.copySongInfoToClipboard(
        context,
        copyText:
            '${item.shortBadge} — ${item.songName} by ${item.artist} (${item.animeTitle})',
        songName: item.songName,
      );

  String _formatSeasonLabel(String? season) => TextUtil.formatSeasonLabel(season);

  String _formatSortShortLabel(AnimeSongSort sort) {
    switch (sort) {
      case AnimeSongSort.defaultOrder:
        return 'Default';
      case AnimeSongSort.seasonYearDesc:
        return 'Newest';
      case AnimeSongSort.seasonYearAsc:
        return 'Oldest';
      case AnimeSongSort.animeTitleAsc:
        return 'Anime A-Z';
      case AnimeSongSort.songTitleAsc:
        return 'Song A-Z';
      case AnimeSongSort.difficultyDesc:
        return 'Easiest';
      case AnimeSongSort.difficultyAsc:
        return 'Hardest';
    }
  }

  String _formatSeasonYearHeader() {
    final s = _formatSeasonLabel(_seasonFilter);
    final y = _yearFilter?.toString() ?? '';
    return [s, y].where((p) => p.isNotEmpty).join(' ');
  }

  Future<void> _showUserLookupDialog() async {
    final result = await showDialog<BrowseAccountResult>(
      context: context,
      builder: (_) => BrowseAccountDialog(
        songsRepo: ref.read(animeSongsRepositoryProvider),
        malClient: ref.read(malApiClientProvider),
      ),
    );

    if (result == null || !mounted) return;
    if (result.isMal) {
      _foreignListSeq++;
      setState(() {
        _targetUserId = null;
        _targetUserName = result.name;
        _targetIsMal = true;
        _foreignMalEntries = result.malEntries;
        _foreignRawLists = null;
        _foreignListError = null;
        _isLoadingForeignList = false;
        _myListSongs = const [];
        _myListSearchResults = const [];
        _myListError = null;
        _myListSearchError = null;
        _selectedTab = 0;
        _lastLoadedMyListKey = '';
      });
      await _loadForeignMalUserSongs(resetLimit: true);
      if (_searchQuery.trim().isNotEmpty) {
        await _performMyListSearch(_searchQuery);
      }
    } else {
      setState(() {
        _targetIsMal = false;
        _foreignMalEntries = null;
        _targetUserId = result.userId;
        _targetUserName = result.name;
        _selectedTab = 0;
      });
      await _loadForeignUserLists(result.userId!);
    }
  }

  Future<void> _showFilterSortSheet() => showAnimeSongsFilterSheet(
        context: context,
        initialSeason: _seasonFilter,
        initialYear: _yearFilter,
        initialSort: _sortBy,
        initialFilter: _anisongFilter,
        onApply: _applyFilterAndSort,
      );

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isAuthenticated = authState is Authenticated;

    ref.listen<AsyncValue<List<Map<String, dynamic>>>>(
      animeListControllerProvider,
      (prev, next) {
        final nextLists = next.valueOrNull;
        if (nextLists != null && isAuthenticated && !_isViewingOtherUser) {
          _loadMyListSongs(nextLists);
        }
      },
    );

    final visibleSongs = _visibleSongs();
    final playableVisible = visibleSongs.where((s) => s.hasAudio).toList();
    final activeAccent = _selectedTab == 0
        ? context.appAccent
        : (context.isYuYuYu ? YuYuYuAssets.shinjuGold : _opColor);
    final listTabLabel =
        _isViewingOtherUser ? "${_targetUserName ?? 'User'}'s List" : 'My List';

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            Icon(Icons.music_note_rounded, size: 20, color: activeAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _isViewingOtherUser
                    ? "${_targetUserName ?? 'User'}'s Songs"
                    : 'Anime Songs',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 38, height: 40),
            padding: EdgeInsets.zero,
            tooltip: 'Browse another account',
            icon: Icon(Icons.person_search_rounded, size: 20, color: context.appTextPrimary),
            onPressed: _showUserLookupDialog,
          ),
          if (playableVisible.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _playQueueAt(playableVisible, 0),
              icon: Icon(Icons.play_arrow_rounded, size: 18, color: activeAccent),
              label: Text(
                'Play All',
                style: TextStyle(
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
                    label: listTabLabel,
                    icon: _isViewingOtherUser
                        ? Icons.person_rounded
                        : Icons.bookmark_rounded,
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

          if (_isViewingOtherUser)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(AppSpacing.p16, 0, AppSpacing.p16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.appAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.appAccent.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.person_outline_rounded, size: 16, color: context.appAccent),
                  const SizedBox(width: 6),
                  if (_targetIsMal) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E51A2),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        'MAL',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      _targetIsMal
                          ? "Viewing ${_targetUserName ?? 'User'}'s MAL Anime List"
                          : "Viewing ${_targetUserName ?? 'User'}'s Anime List",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.appTextPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _resetToOwnList,
                    child: Text(
                      isAuthenticated ? 'Back to My List' : 'Reset',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.appAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 2. Search Input Bar + Filter & Sort Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
            child: Row(
              children: [
                Expanded(
                  child: MankaiSearchField(
                    controller: _searchController,
                    accentColor: activeAccent,
                    hintText: _selectedTab == 0
                        ? (_isViewingOtherUser
                            ? "Search anime, song, artist, or composer in ${_targetUserName ?? 'User'}'s List..."
                            : 'Search anime, song, artist, or composer in My List...')
                        : 'Search anime, song, artist, or composer globally...',
                    onChanged: _onSearchChanged,
                    onSubmitted: (val) {
                      _searchDebounce?.cancel();
                      setState(() => _searchQuery = val);
                      if (_selectedTab == 1) {
                        _performExploreSearch(val);
                      } else {
                        _performMyListSearch(val);
                      }
                    },
                    onClear: () {
                      _searchController.clear();
                      _searchDebounce?.cancel();
                      setState(() => _searchQuery = '');
                      if (_selectedTab == 1) {
                        _performExploreSearch('');
                      } else {
                        _performMyListSearch('');
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Filter & Sort',
                  child: Material(
                    color: _hasActiveFiltersOrSort
                        ? activeAccent.withValues(alpha: 0.16)
                        : context.appSurface,
                    borderRadius: AppSpacing.borderRadius12,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _showFilterSortSheet();
                      },
                      borderRadius: AppSpacing.borderRadius12,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: AppSpacing.borderRadius12,
                          border: Border.all(
                            color: _hasActiveFiltersOrSort
                                ? activeAccent
                                : context.appBorder,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 19,
                              color: _hasActiveFiltersOrSort
                                  ? activeAccent
                                  : context.appTextSecondary,
                            ),
                            if (_hasActiveFiltersOrSort)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: activeAccent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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
                if (_selectedTab == 0 && (isAuthenticated || _isViewingOtherUser)) ...[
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
                  const SizedBox(width: 6),
                  _buildStatusChip('PAUSED', 'Paused'),
                  const SizedBox(width: 6),
                  _buildStatusChip('DROPPED', 'Dropped'),
                ],
              ],
            ),
          ),

          if (_hasActiveFiltersOrSort)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 2, AppSpacing.p16, 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (_sortBy != AnimeSongSort.defaultOrder)
                      _buildRemovableChip(
                        'Sort: ${_formatSortShortLabel(_sortBy)}',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: AnimeSongSort.defaultOrder,
                        ),
                      ),
                    if (_seasonFilter != null)
                      _buildRemovableChip(
                        _formatSeasonLabel(_seasonFilter),
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: null,
                          year: _yearFilter,
                          sort: _sortBy,
                        ),
                      ),
                    if (_yearFilter != null)
                      _buildRemovableChip(
                        '$_yearFilter',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: null,
                          sort: _sortBy,
                        ),
                      ),
                    if (!_anisongFilter.includeDub)
                      _buildRemovableChip(
                        'No Dub',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(includeDub: true),
                        ),
                      ),
                    if (!_anisongFilter.includeNormal)
                      _buildRemovableChip(
                        'No Normal',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(includeNormal: true),
                        ),
                      ),
                    if (!_anisongFilter.includeRebroadcast)
                      _buildRemovableChip(
                        'No Rebroadcast',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter:
                              _anisongFilter.copyWith(includeRebroadcast: true),
                        ),
                      ),
                    for (final cat in (_anisongFilter.songCategories.toList()..sort()))
                      _buildRemovableChip(
                        'Cat: ${cat[0].toUpperCase()}${cat.substring(1)}',
                        activeAccent,
                        () {
                          final next = Set<String>.from(_anisongFilter.songCategories)
                            ..remove(cat);
                          _applyFilterAndSort(
                            season: _seasonFilter,
                            year: _yearFilter,
                            sort: _sortBy,
                            anisongFilter:
                                _anisongFilter.copyWith(songCategories: next),
                          );
                        },
                      ),
                    for (final type in (_anisongFilter.animeTypes.toList()..sort()))
                      _buildRemovableChip(
                        'Type: ${type.toUpperCase()}',
                        activeAccent,
                        () {
                          final next = Set<String>.from(_anisongFilter.animeTypes)
                            ..remove(type);
                          _applyFilterAndSort(
                            season: _seasonFilter,
                            year: _yearFilter,
                            sort: _sortBy,
                            anisongFilter: _anisongFilter.copyWith(animeTypes: next),
                          );
                        },
                      ),
                    if (!_anisongFilter.hasAllSearchFields)
                      _buildRemovableChip(
                        'Fields: ${[
                          if (_anisongFilter.searchAnime) 'Anime',
                          if (_anisongFilter.searchSong) 'Song',
                          if (_anisongFilter.searchArtist) 'Artist',
                          if (_anisongFilter.searchComposer) 'Composer',
                        ].join('+')}',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(
                            searchAnime: true,
                            searchSong: true,
                            searchArtist: true,
                            searchComposer: true,
                          ),
                        ),
                      ),
                    if (!_anisongFilter.partialMatch)
                      _buildRemovableChip(
                        'Exact Match',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(partialMatch: true),
                        ),
                      ),
                    if (_anisongFilter.matchCase)
                      _buildRemovableChip(
                        'Match Case',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(matchCase: false),
                        ),
                      ),
                    if (_anisongFilter.ignoreDuplicate)
                      _buildRemovableChip(
                        'Ignore Dup',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter:
                              _anisongFilter.copyWith(ignoreDuplicate: false),
                        ),
                      ),
                    if (_anisongFilter.hasDifficultyFilter)
                      _buildRemovableChip(
                        'Diff: ${_anisongFilter.minDifficulty ?? 0}–${_anisongFilter.maxDifficulty ?? 100}%',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter:
                              _anisongFilter.copyWith(clearDifficulty: true),
                        ),
                      ),
                    if (_anisongFilter.hasLengthFilter)
                      _buildRemovableChip(
                        'Len: ${_anisongFilter.minLengthSec ?? 0}–${_anisongFilter.maxLengthSec ?? 300}s',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter: _anisongFilter.copyWith(clearLength: true),
                        ),
                      ),
                    if (_anisongFilter.mediaFilter != 'any')
                      _buildRemovableChip(
                        _anisongFilter.mediaFilter == 'audio'
                            ? 'Audio Only'
                            : 'Video Only',
                        activeAccent,
                        () => _applyFilterAndSort(
                          season: _seasonFilter,
                          year: _yearFilter,
                          sort: _sortBy,
                          anisongFilter:
                              _anisongFilter.copyWith(mediaFilter: 'any'),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // 4. Ranked-Time Banner or Quick Seed Chips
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

          if (((_selectedTab == 1 && _isRankedTimeFallback) ||
                  (_selectedTab == 0 && _isMyListRankedTimeFallback)) &&
              _searchQuery.trim().isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 15, color: Colors.amberAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _selectedTab == 0
                          ? 'AMQ ranked time active — searching by anime title & cached tracks'
                          : 'AMQ ranked time active — searching by anime title',
                      style: const TextStyle(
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
          if (_activeQueue.isNotEmpty && _activeTrack != null)
            AnimeSongsMiniPlayer(
              track: _activeTrack!,
              queueLength: _activeQueue.length,
              queueIndex: _activeQueueIndex,
              activeAccent: activeAccent,
              badgeColor: _badgeColor(_activeTrack!.category),
              onPrev: _playPrevInQueue,
              onTogglePlayPause: _toggleMiniPlayerPlayPause,
              onNext: _playNextInQueue,
              onStop: _stopMiniPlayer,
            ),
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
        ? (AppColors.foregroundOn(color))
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
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemovableChip(String label, Color color, VoidCallback onRemove) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onRemove();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.65)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.close_rounded, size: 12, color: color),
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
        if (_myListStatusFilter == value) return;
        HapticFeedback.selectionClick();
        setState(() {
          _myListStatusFilter = value;
          _myListAnimeLimit = 30;
        });
        if (_targetIsMal) {
          _loadForeignMalUserSongs();
          if (_searchQuery.trim().isNotEmpty) {
            _performMyListSearch(_searchQuery);
          }
          return;
        }
        final rawLists = _activeRawLists();
        if (rawLists != null) {
          _loadMyListSongs(rawLists);
          if (_searchQuery.trim().isNotEmpty) {
            _performMyListSearch(_searchQuery);
          }
        }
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
      if (_isViewingOtherUser) {
        if (!_targetIsMal && _isLoadingForeignList && _foreignRawLists == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(
                  "Loading ${_targetUserName ?? 'User'}'s Anime List...",
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          );
        }
        if (!_targetIsMal && _foreignListError != null && _foreignRawLists == null) {
          return ErrorView(
            message: _foreignListError!,
            onRetry: () => _loadForeignUserLists(_targetUserId!),
          );
        }
      } else {
        if (!isAuthenticated) {
          return EmptyView(
            title: 'Sign in for My List Songs',
            subtitle:
                'Connect your AniList account to browse your Anime List songs, search another user, or switch to Explore.',
            icon: Icons.music_note_rounded,
            action: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appAccent,
                    foregroundColor: AppColors.foregroundOn(context.appAccent),
                  ),
                  child: const Text('Sign In'),
                ),
                OutlinedButton(
                  onPressed: _showUserLookupDialog,
                  child: const Text('Browse User'),
                ),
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
      }

      if ((_isLoadingMyList || _isSearchingMyList) && visibleSongs.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(
                _isSearchingMyList
                    ? 'Searching song titles & artists...'
                    : 'Loading anime songs...',
                style: const TextStyle(fontSize: 12.5),
              ),
            ],
          ),
        );
      }
      if ((_myListError != null || _myListSearchError != null) &&
          visibleSongs.isEmpty) {
        return ErrorView(
          message: (_searchQuery.trim().isNotEmpty ? _myListSearchError : _myListError) ??
              _myListError ??
              'Unable to load anime songs.',
          onRetry: () {
            if (_targetIsMal) {
              _loadForeignMalUserSongs();
              if (_searchQuery.trim().isNotEmpty) {
                _performMyListSearch(_searchQuery);
              }
              return;
            }
            final rawLists = _activeRawLists();
            if (rawLists != null) {
              _loadMyListSongs(rawLists);
              if (_searchQuery.trim().isNotEmpty) {
                _performMyListSearch(_searchQuery);
              }
            }
          },
        );
      }
      if (visibleSongs.isEmpty) {
        return EmptyView(
          title: 'No matching anime songs',
          subtitle: _searchQuery.trim().isNotEmpty
              ? 'Try another anime title, song name, artist, or check Explore.'
              : (_hasActiveFiltersOrSort
                  ? 'No theme songs matched this season/year filter.'
                  : 'No theme songs found for this filter yet.'),
          icon: Icons.queue_music_rounded,
          action: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (_hasActiveFiltersOrSort)
                OutlinedButton(
                  onPressed: () => _applyFilterAndSort(
                    season: null,
                    year: null,
                    sort: AnimeSongSort.defaultOrder,
                    anisongFilter: const AniSongDbFilter(),
                  ),
                  child: const Text('Clear Filters'),
                ),
              OutlinedButton(
                onPressed: () => _switchTab(1),
                child: const Text('Search in Explore'),
              ),
            ],
          ),
        );
      }

      final canLoadMore = _searchQuery.trim().isEmpty &&
          _loadedMyListAnimeCount < _totalMyListAnimeCount;

      return RefreshIndicator(
        onRefresh: () async {
          if (_targetIsMal) {
            await _loadForeignMalUserSongs();
            if (_searchQuery.trim().isNotEmpty) {
              await _performMyListSearch(_searchQuery);
            }
            return;
          }
          final rawLists = _activeRawLists();
          if (rawLists != null) {
            await _loadMyListSongs(rawLists);
            if (_searchQuery.trim().isNotEmpty) {
              await _performMyListSearch(_searchQuery);
            }
          }
        },
        child: _buildSongListView(
          visibleSongs: visibleSongs,
          header: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Text(
                  '${visibleSongs.length} song${visibleSongs.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: context.appTextSecondary,
                  ),
                ),
                const Spacer(),
                if (_isLoadingMyList || _isSearchingMyList)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          footer: _searchQuery.trim().isEmpty && _totalMyListAnimeCount > 0
              ? MankaiLoadMoreButton(
                  label:
                      'Load More Anime ($_loadedMyListAnimeCount/$_totalMyListAnimeCount)',
                  hasMore: canLoadMore,
                  isLoading: _isLoadingMyList,
                  endLabel: 'All $_totalMyListAnimeCount anime loaded ✨',
                  padding: const EdgeInsets.only(top: 6, bottom: 16),
                  onPressed: () {
                    setState(() => _myListAnimeLimit += 30);
                    if (_targetIsMal) {
                      _loadForeignMalUserSongs();
                      return;
                    }
                    final rawLists = _activeRawLists();
                    if (rawLists != null) _loadMyListSongs(rawLists);
                  },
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
            _loadExploreDefaultOrFiltered();
          }
        },
      );
    }
    if (visibleSongs.isEmpty) {
      return EmptyView(
        title: _searchQuery.trim().isNotEmpty
            ? 'No songs matched "$_searchQuery"'
            : 'Discover Anime Songs',
        subtitle: _hasActiveFiltersOrSort
            ? 'No songs matched this season/year filter. Try adjusting or clearing filters.'
            : 'Search by anime title, opening/ending name, or artist.',
        icon: Icons.music_off_rounded,
        action: _hasActiveFiltersOrSort
            ? OutlinedButton(
                onPressed: () => _applyFilterAndSort(
                  season: null,
                  year: null,
                  sort: AnimeSongSort.defaultOrder,
                  anisongFilter: const AniSongDbFilter(),
                ),
                child: const Text('Clear Filters'),
              )
            : null,
      );
    }

    final isSearchingExplore = _searchQuery.trim().isNotEmpty;
    final isFilteredExplore = _seasonFilter != null || _yearFilter != null;
    final displayedSongs =
        isSearchingExplore && visibleSongs.length > _exploreSearchVisibleLimit
            ? visibleSongs.take(_exploreSearchVisibleLimit).toList()
            : visibleSongs;

    final syHeader = _formatSeasonYearHeader();
    final exploreHeaderTitle = !isSearchingExplore
        ? (syHeader.isNotEmpty
            ? 'Popular $syHeader Songs'
            : 'Trending Anime Songs')
        : '${visibleSongs.length} song${visibleSongs.length == 1 ? '' : 's'} found';

    final bool exploreHasMore;
    final String exploreLoadMoreLabel;
    final String? exploreEndLabel;
    if (isSearchingExplore) {
      exploreHasMore = displayedSongs.length < visibleSongs.length;
      exploreLoadMoreLabel =
          'Load More Songs (${displayedSongs.length}/${visibleSongs.length})';
      exploreEndLabel = visibleSongs.length > _exploreSearchPageSize
          ? 'All ${visibleSongs.length} songs shown ✨'
          : null;
    } else if (isFilteredExplore) {
      exploreHasMore = _exploreFilteredHasNextPage;
      exploreLoadMoreLabel = 'Load More Songs';
      exploreEndLabel = 'No more songs for this filter ✨';
    } else {
      exploreHasMore = _exploreTrendingHasNextPage;
      exploreLoadMoreLabel = 'Load More Songs';
      exploreEndLabel = 'No more trending songs ✨';
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (isSearchingExplore) {
          await _performExploreSearch(_searchQuery);
        } else {
          await _loadExploreDefaultOrFiltered(forceReload: true);
        }
      },
      child: _buildSongListView(
        visibleSongs: displayedSongs,
        header: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  exploreHeaderTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: context.appTextSecondary,
                  ),
                ),
              ),
              if (_isLoadingExplore)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ),
        footer: MankaiLoadMoreButton(
          label: exploreLoadMoreLabel,
          hasMore: exploreHasMore,
          isLoading: _isLoadingMoreExplore,
          endLabel: exploreEndLabel,
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          onPressed: _loadMoreExplore,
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
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 8, AppSpacing.p16, 18),
          itemCount: visibleSongs.length + extraTop + extraBottom,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (header != null && index == 0) return header;
            final songIdx = index - extraTop;
            if (footer != null && songIdx >= visibleSongs.length) return footer;
            final song = visibleSongs[songIdx];
            return AnimeSongTile(
              item: song,
              audioState: audioState,
              badgeColor: _badgeColor(song.category),
              showComposerMeta: _anisongFilter.searchComposer,
              searchQuery: _searchQuery,
              onOpenAnimeDetail: () => _openSongAnimeDetail(song),
              onTogglePlayback: () => _toggleTrackPlayback(song, visibleSongs),
              onOpenVideoInApp: () => _openVideoInApp(song),
              onCopyInfo: () => _copySongInfo(song),
            );
          },
        );
      },
    );
  }
}
