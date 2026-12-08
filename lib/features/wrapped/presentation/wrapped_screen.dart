import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_detail/data/theme_audio_service.dart';
import '../data/wrapped_export_service.dart';
import '../data/wrapped_models.dart';
import '../data/wrapped_repository.dart';
import '../data/wrapped_soundtrack_service.dart';
import 'widgets/wrapped_bento_poster.dart';
import 'widgets/wrapped_charts.dart';
import 'widgets/wrapped_motion.dart';
import 'widgets/wrapped_post_to_anilist_sheet.dart';

class _WrappedChapter {
  final String slug;
  final String hookText;
  final String? artworkUrl;
  final Color secondaryColor;
  final Widget Function(bool snap) builder;

  const _WrappedChapter({
    required this.slug,
    required this.hookText,
    required this.builder,
    this.artworkUrl,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
  });
}

class WrappedScreen extends ConsumerStatefulWidget {
  final int userId;
  final String? userName;
  final String? userAvatar;
  final String? userBanner;

  const WrappedScreen({
    super.key,
    required this.userId,
    this.userName,
    this.userAvatar,
    this.userBanner,
  });

  @override
  ConsumerState<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends ConsumerState<WrappedScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final PageController _pageController = PageController(initialPage: 0, keepPage: false);
  final GlobalKey _posterBoundaryKey = GlobalKey();
  final Map<String, GlobalKey> _slideBoundaryKeys = {};

  late final AnimationController _slideAnimController;
  late final AnimationController _storyTimerController;
  late final AnimationController _ambientController;

  bool _storyAutoPlay = true;
  bool _isStoryHoldPaused = false;
  int _lastChapterCount = 1;

  bool _isLoading = true;
  String? _error;
  WrappedRawData? _rawData;
  WrappedSummary? _summary;
  int? _selectedYear; // null => All-Time once initialized
  bool _yearInitialized = false;
  bool _showBentoView = false;
  bool _bentoWidescreen = false;
  int _currentSlide = 0;
  String? _heroOverrideId; // null => Auto sync Persona matchedHeroId
  bool _isExporting = false;
  bool _isLoadingYearActivity = false;
  String? _activityLoadStatus;
  int _yearLoadRequestId = 0;
  int? _previousYear;
  bool _hasPreviousYear = false;

  List<WrappedSoundtrackTrack> _playlist = const [];
  int _currentTrackIndex = 0;
  bool _userPausedSoundtrack = false;
  bool _pausedByLifecycle = false;
  int _soundtrackRequestId = 0;
  String? _lastSoundtrackKey;
  int _consecutiveAudioErrors = 0;
  StreamSubscription<String>? _trackCompletedSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _slideAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    _storyTimerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener(_handleStoryTimerStatus);
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
    _trackCompletedSub =
        ThemeAudioService.instance.onTrackCompleted.listen(_handleTrackCompleted);
    ThemeAudioService.instance.state.addListener(_handleAudioStateChanged);
    _loadData();
  }

  void _handleStoryTimerStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (!_storyAutoPlay || _showBentoView || _isStoryHoldPaused) return;
    if (_currentSlide >= _lastChapterCount - 1) return;
    if (!_pageController.hasClients) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  int _chapterCountFor(WrappedSummary summary) {
    var count = 12;
    if (summary.firstCompleted != null || summary.lastCompleted != null) count++;
    if (summary.hottestTake != null || summary.guiltyPleasure != null) count++;
    if (summary.year != null && summary.topNewAnime.isNotEmpty) count++;
    if (summary.year != null && summary.topRewatchAnime.isNotEmpty) count++;
    if (summary.topAnime.isNotEmpty) count++;
    if (summary.chaptersRead > 0 ||
        summary.mangaCompleted > 0 ||
        summary.topManga.isNotEmpty) {
      count++;
    }
    if (summary.year != null && summary.topNewManga.isNotEmpty) count++;
    if (summary.year != null && summary.topRereadManga.isNotEmpty) count++;
    if (summary.topManga.isNotEmpty) count++;
    return count;
  }

  void _triggerSlideAnimations({bool restartStoryTimer = true}) {
    _slideAnimController.forward(from: 0.0);
    if (!restartStoryTimer) return;
    if (_isLoadingYearActivity) {
      _storyTimerController.stop();
      _storyTimerController.value = 0.0;
      return;
    }
    final isFinale = _currentSlide >= _lastChapterCount - 1;
    if (_showBentoView || isFinale) {
      _storyTimerController.stop();
      _storyTimerController.value = 1.0;
      return;
    }
    if (_storyAutoPlay && !_isStoryHoldPaused) {
      _storyTimerController.forward(from: 0.0);
    } else {
      _storyTimerController.value = 0.0;
    }
  }

  void _toggleStoryAutoPlay() {
    setState(() {
      _storyAutoPlay = !_storyAutoPlay;
      if (_storyAutoPlay &&
          !_showBentoView &&
          !_isLoadingYearActivity &&
          _currentSlide < _lastChapterCount - 1) {
        if (_storyTimerController.value >= 1.0) {
          _storyTimerController.forward(from: 0.0);
        } else {
          _storyTimerController.forward();
        }
      } else {
        _storyTimerController.stop();
      }
    });
  }

  GlobalKey _boundaryKeyForSlug(String slug) {
    return _slideBoundaryKeys.putIfAbsent(slug, () => GlobalKey());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = ThemeAudioService.instance;
    final currentTrack = _currentTrack;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (currentTrack != null &&
          audio.state.value.trackId == currentTrack.trackId &&
          audio.state.value.status == ThemeAudioStatus.playing) {
        _pausedByLifecycle = true;
        audio.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedByLifecycle && !_userPausedSoundtrack && _playlist.isNotEmpty) {
        _pausedByLifecycle = false;
        audio.resume(fadeInMs: 500);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trackCompletedSub?.cancel();
    ThemeAudioService.instance.state.removeListener(_handleAudioStateChanged);
    _yearLoadRequestId++;
    _soundtrackRequestId++;
    ThemeAudioService.instance.stop();
    _slideAnimController.dispose();
    _storyTimerController.dispose();
    _ambientController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(wrappedRepositoryProvider);
      final raw = await repo.fetchWrappedData(
        userId: widget.userId,
        fallbackUserName: widget.userName,
        fallbackAvatarUrl: widget.userAvatar,
        fallbackBannerUrl: widget.userBanner,
        forceRefresh: forceRefresh,
      );

      final defaultYear = _yearInitialized
          ? _selectedYear
          : WrappedCalculator.pickDefaultYear(raw);
      final summary = WrappedCalculator.compute(raw, year: defaultYear);

      if (!mounted) return;
      setState(() {
        _rawData = raw;
        _selectedYear = defaultYear;
        _yearInitialized = true;
        _summary = summary;
        _lastChapterCount = _chapterCountFor(summary);
        _currentSlide = 0;
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isLoading || _isLoadingYearActivity) return;
        _triggerSlideAnimations();
      });
      unawaited(_loadSoundtrackForSummary(summary));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _cancelYearLoad() {
    HapticFeedback.selectionClick();
    _yearLoadRequestId++;
    setState(() {
      if (_hasPreviousYear) {
        _selectedYear = _previousYear;
      }
      _currentSlide = 0;
      _isLoadingYearActivity = false;
      _activityLoadStatus = null;
      _hasPreviousYear = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isLoadingYearActivity || _showBentoView) return;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _triggerSlideAnimations();
    });
  }

  Future<void> _selectYear(int? year) async {
    if (_selectedYear == year) return;
    final raw = _rawData;
    if (raw == null) return;
    HapticFeedback.selectionClick();

    final repo = ref.read(wrappedRepositoryProvider);
    final bool needsFetch = year == null
        ? !repo.hasAllTimeActivitiesLoaded(widget.userId)
        : (!repo.hasActivitiesForYear(widget.userId, year) ||
            !repo.hasActivitiesForYear(widget.userId, year - 1));

    if (!needsFetch) {
      _yearLoadRequestId++;
      final nextSummary = WrappedCalculator.compute(raw, year: year);
      setState(() {
        _selectedYear = year;
        _summary = nextSummary;
        _lastChapterCount = _chapterCountFor(nextSummary);
        _currentSlide = 0;
        _isLoadingYearActivity = false;
        _activityLoadStatus = null;
        _hasPreviousYear = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isLoadingYearActivity) return;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
        _triggerSlideAnimations();
      });
      unawaited(_loadSoundtrackForSummary(nextSummary));
      return;
    }

    if (!_isLoadingYearActivity) {
      _previousYear = _selectedYear;
      _hasPreviousYear = true;
    }
    final reqId = ++_yearLoadRequestId;
    _storyTimerController.stop();
    _storyTimerController.value = 0.0;
    setState(() {
      _selectedYear = year;
      _isLoadingYearActivity = true;
      _activityLoadStatus = year == null
          ? 'Fetching All-Time activity history...'
          : 'Fetching $year & ${year - 1} activity...';
    });

    try {
      final label = year?.toString() ?? 'All-Time';
      final updated = year == null
          ? await repo.ensureAllTimeActivitiesLoaded(
              widget.userId,
              isCancelled: () => !mounted || reqId != _yearLoadRequestId,
              onProgress: (count, page) {
                if (!mounted || reqId != _yearLoadRequestId) return;
                setState(() {
                  _activityLoadStatus = '$label • $count activities (p. $page)';
                });
              },
            )
          : await repo.ensureYearAndPrevLoaded(
              widget.userId,
              year,
              isCancelled: () => !mounted || reqId != _yearLoadRequestId,
              onProgress: (count, page) {
                if (!mounted || reqId != _yearLoadRequestId) return;
                setState(() {
                  _activityLoadStatus = '$label • $count activities (p. $page)';
                });
              },
            );
      if (!mounted || reqId != _yearLoadRequestId) return;
      final updatedSummary = WrappedCalculator.compute(updated, year: year);
      setState(() {
        _rawData = updated;
        _summary = updatedSummary;
        _lastChapterCount = _chapterCountFor(updatedSummary);
        _currentSlide = 0;
        _isLoadingYearActivity = false;
        _activityLoadStatus = null;
        _hasPreviousYear = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || reqId != _yearLoadRequestId) return;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
        _triggerSlideAnimations();
      });
      unawaited(_loadSoundtrackForSummary(updatedSummary));
    } catch (_) {
      if (mounted && reqId == _yearLoadRequestId) {
        _cancelYearLoad();
      }
    }
  }

  WrappedSoundtrackTrack? get _currentTrack {
    if (_playlist.isEmpty) return null;
    final idx = _currentTrackIndex.clamp(0, _playlist.length - 1);
    return _playlist[idx];
  }

  String _buildSoundtrackKey(WrappedSummary summary) {
    final newIds = summary.topNewAnime.take(5).map((e) => e.mediaId).join(',');
    final topIds = summary.topAnime.take(5).map((e) => e.mediaId).join(',');
    return '${summary.year ?? 'all'}|$newIds|$topIds';
  }

  Future<void> _loadSoundtrackForSummary(WrappedSummary summary) async {
    final key = _buildSoundtrackKey(summary);
    if (key == _lastSoundtrackKey) return;
    _lastSoundtrackKey = key;

    final reqId = ++_soundtrackRequestId;
    _consecutiveAudioErrors = 0;
    _pausedByLifecycle = false;

    final prevActiveId = ThemeAudioService.instance.state.value.trackId;
    if (prevActiveId != null && prevActiveId.startsWith('wrapped:')) {
      await ThemeAudioService.instance.stop();
    }
    if (!mounted || reqId != _soundtrackRequestId) return;

    if (_playlist.isNotEmpty) {
      setState(() {
        _playlist = const [];
        _currentTrackIndex = 0;
      });
    }

    final tracks = await ref.read(wrappedSoundtrackServiceProvider).fetchPlaylist(
          summary,
          titleLanguage: ref.read(titleLanguageProvider),
        );
    if (!mounted || reqId != _soundtrackRequestId) return;

    setState(() {
      _playlist = tracks;
      _currentTrackIndex = 0;
    });

    if (tracks.isNotEmpty && !_userPausedSoundtrack) {
      await _playTrackAt(0, fadeInMs: 1600);
    }
  }

  Future<void> _playTrackAt(int index, {int fadeInMs = 1500}) async {
    if (_playlist.isEmpty) return;
    final safeIdx = index % _playlist.length;
    final track = _playlist[safeIdx];
    setState(() {
      _currentTrackIndex = safeIdx;
      _userPausedSoundtrack = false;
      _pausedByLifecycle = false;
    });
    await ThemeAudioService.instance.play(
      track.trackId,
      track.audioUrls,
      fadeInMs: fadeInMs,
      volume: 0.65,
    );
  }

  Future<void> _toggleSoundtrackPlayPause() async {
    final track = _currentTrack;
    if (track == null) return;
    HapticFeedback.lightImpact();

    final audioState = ThemeAudioService.instance.state.value;
    if (audioState.trackId == track.trackId) {
      if (audioState.status == ThemeAudioStatus.playing) {
        setState(() {
          _userPausedSoundtrack = true;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.pause();
        return;
      }
      if (audioState.status == ThemeAudioStatus.loading) {
        setState(() {
          _userPausedSoundtrack = true;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.stop();
        return;
      }
      if (audioState.status == ThemeAudioStatus.paused) {
        setState(() {
          _userPausedSoundtrack = false;
          _pausedByLifecycle = false;
        });
        await ThemeAudioService.instance.resume(fadeInMs: 500);
        return;
      }
    }

    _consecutiveAudioErrors = 0;
    await _playTrackAt(_currentTrackIndex, fadeInMs: 1200);
  }

  Future<void> _playNextTrack() async {
    if (_playlist.isEmpty) return;
    HapticFeedback.selectionClick();
    _consecutiveAudioErrors = 0;
    final nextIndex = (_currentTrackIndex + 1) % _playlist.length;
    await _playTrackAt(nextIndex, fadeInMs: 1200);
  }

  void _handleTrackCompleted(String completedId) {
    if (!mounted || _userPausedSoundtrack || _playlist.isEmpty) return;
    final current = _currentTrack;
    if (current == null || current.trackId != completedId) return;
    _consecutiveAudioErrors = 0;
    final nextIndex = (_currentTrackIndex + 1) % _playlist.length;
    unawaited(_playTrackAt(nextIndex, fadeInMs: 1200));
  }

  void _handleAudioStateChanged() {
    if (!mounted || _playlist.isEmpty) return;
    final current = _currentTrack;
    if (current == null) return;
    final audioState = ThemeAudioService.instance.state.value;
    if (audioState.trackId != current.trackId) return;
    if (audioState.status == ThemeAudioStatus.playing) {
      _consecutiveAudioErrors = 0;
      return;
    }
    if (audioState.status == ThemeAudioStatus.error && !_userPausedSoundtrack) {
      _consecutiveAudioErrors++;
      if (_consecutiveAudioErrors < _playlist.length) {
        final nextIndex = (_currentTrackIndex + 1) % _playlist.length;
        unawaited(_playTrackAt(nextIndex, fadeInMs: 1200));
      }
    }
  }

  YuYuYuHeroine _resolveHero(WrappedSummary summary) {
    final id = _heroOverrideId ?? summary.matchedHeroId;
    return YuYuYuAssets.byId(id);
  }

  Future<void> _handleExport({required bool share}) async {
    final summary = _summary;
    if (summary == null || _isExporting) return;

    final hero = _resolveHero(summary);
    final titleLanguage = ref.read(titleLanguageProvider);
    final chapters = _buildChapters(summary, hero, titleLanguage);
    final safeIdx = _currentSlide.clamp(0, chapters.length - 1);
    final activeChapter = chapters[safeIdx];
    final isPosterTarget = _showBentoView || activeChapter.slug == 'finale';
    final targetKey = isPosterTarget
        ? _posterBoundaryKey
        : _boundaryKeyForSlug(activeChapter.slug);

    setState(() => _isExporting = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final bytes = await WrappedExportService.captureBoundaryPng(targetKey);
      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image is still preparing, please try again in a moment.')),
          );
        }
        return;
      }

      final heroId = hero.id;
      final fileName = isPosterTarget
          ? 'Mankai_Wrapped_${summary.periodLabel}_Bento_${_bentoWidescreen ? 'Wide' : 'Portrait'}_$heroId.png'
          : 'Mankai_Wrapped_${summary.periodLabel}_S${safeIdx + 1}_${activeChapter.slug}_$heroId.png';

      if (share) {
        await WrappedExportService.sharePng(
          bytes: bytes,
          fileName: fileName,
          caption: 'My ${summary.periodLabel} Mankai AniList Wrapped 🌸',
        );
      } else {
        final savedPath = await WrappedExportService.savePngToGallery(
          bytes: bytes,
          fileName: fileName,
        );
        if (mounted) {
          final label = isPosterTarget ? 'Poster' : 'Slide ${safeIdx + 1}';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label saved to ${savedPath ?? "Pictures/Mankai"}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to process image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showHeroThemeSheet(WrappedSummary summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: YuYuYuAssets.twilightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String chapter = 'All';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = YuYuYuAssets.byChapter(chapter);
            final currentHero = _resolveHero(summary);
            return SafeArea(
              child: DraggableScrollableSheet(
                initialChildSize: 0.72,
                minChildSize: 0.45,
                maxChildSize: 0.90,
                expand: false,
                builder: (_, scrollCtrl) {
                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '22 YuYuYu Hero Themes',
                                    style: TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Auto-Synced: ${YuYuYuAssets.byId(summary.matchedHeroId).name}',
                                    style: const TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 12,
                                      color: YuYuYuAssets.blossomTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _heroOverrideId = null);
                                Navigator.pop(ctx);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _heroOverrideId == null
                                      ? YuYuYuAssets.shinjuGold
                                      : YuYuYuAssets.twilightCard,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  '✨ Auto Sync',
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _heroOverrideId == null
                                        ? const Color(0xFF160824)
                                        : YuYuYuAssets.shinjuGold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: YuYuYuAssets.chapterFilters.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) {
                            final ch = YuYuYuAssets.chapterFilters[idx];
                            final active = ch == chapter;
                            return GestureDetector(
                              onTap: () => setSheetState(() => chapter = ch),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: active
                                      ? currentHero.accentColor
                                      : YuYuYuAssets.twilightCard,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: active
                                        ? Colors.transparent
                                        : Colors.white.withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Text(
                                  ch,
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: active
                                        ? const Color(0xFF160824)
                                        : YuYuYuAssets.blossomTextSecondary,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: GridView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.86,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final h = filtered[idx];
                            final selected = currentHero.id == h.id;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _heroOverrideId = h.id);
                                Navigator.pop(ctx);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: YuYuYuAssets.twilightCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selected
                                        ? h.accentColor
                                        : Colors.white.withValues(alpha: 0.12),
                                    width: selected ? 2.2 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Image.asset(
                                        h.chibiAsset,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      h.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Overpass',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: selected ? h.accentColor : Colors.white,
                                      ),
                                    ),
                                    Text(
                                      '${h.chapterGroup}${h.id == summary.matchedHeroId ? ' • Match' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Overpass',
                                        fontSize: 10,
                                        fontWeight: h.id == summary.matchedHeroId
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: h.id == summary.matchedHeroId
                                            ? YuYuYuAssets.shinjuGold
                                            : YuYuYuAssets.blossomTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleLanguage = ref.watch(titleLanguageProvider);
    final authState = ref.watch(authControllerProvider);
    final scoreFormat =
        authState is Authenticated ? authState.user.scoreFormat : 'POINT_100';
    final _ = scoreFormat;

    final summary = _summary;
    final hero = summary != null ? _resolveHero(summary) : YuYuYuAssets.heroines.first;
    final accent = hero.accentColor;

    return Scaffold(
      backgroundColor: YuYuYuAssets.twilightBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.75, -0.75),
            radius: 1.35,
            colors: [
              accent.withValues(alpha: 0.22),
              YuYuYuAssets.twilightSurface,
              YuYuYuAssets.twilightBg,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: accent),
                      const SizedBox(height: 14),
                      const Text(
                        'Crafting your Mankai Wrapped...',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              : _error != null || summary == null
                  ? ErrorView(
                      message: _error ?? 'Failed to load Wrapped data.',
                      onRetry: () => _loadData(forceRefresh: true),
                    )
                  : Column(
                      children: [
                        _buildTopBar(summary, hero),
                        Expanded(
                          child: _isLoadingYearActivity
                              ? _buildYearLoadingCanvas(hero)
                              : (_showBentoView
                                  ? _buildBentoWorkspace(summary, hero, titleLanguage)
                                  : _buildStoryMode(summary, hero, titleLanguage)),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildYearLoadingCanvas(YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    final targetLabel = _selectedYear?.toString() ?? 'All-Time';
    final backLabel = _previousYear?.toString() ?? 'All-Time';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              color: YuYuYuAssets.twilightCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: accent.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                    border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Image.asset(
                    hero.chibiAsset,
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Crafting $targetLabel Wrapped...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _activityLoadStatus ?? 'Syncing activity history...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'You can switch years or go back anytime.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    height: 1.35,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
                if (_hasPreviousYear) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _cancelYearLoad,
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: Text(
                      'Back to $backLabel',
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(WrappedSummary summary, YuYuYuHeroine hero) {
    final yearsList = <int?>[...summary.availableYears, null];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 10, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                tooltip: 'Back',
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Mankai Wrapped ${_selectedYear?.toString() ?? 'All-Time'}',
                        maxLines: 1,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${summary.userName} • ${hero.shortName}',
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: hero.accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => _showHeroThemeSheet(summary),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: YuYuYuAssets.twilightCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: hero.accentColor.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(hero.chibiAsset, width: 20, height: 20),
                      const SizedBox(width: 4),
                      const Text(
                        'Heroes',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: () {
                  setState(() {
                    final nextBento = !_showBentoView;
                    _showBentoView = nextBento;
                    if (!nextBento) {
                      _currentSlide = 0;
                    }
                  });
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || _isLoadingYearActivity) return;
                    _triggerSlideAnimations();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: _showBentoView ? hero.accentColor : YuYuYuAssets.twilightCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: hero.accentColor.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    _showBentoView ? 'Story' : 'Bento',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _showBentoView ? const Color(0xFF160824) : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Year Filter Strip
        SizedBox(
          height: 34,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: yearsList.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final y = yearsList[idx];
              final isSelected = _selectedYear == y;
              return GestureDetector(
                onTap: () => _selectYear(y),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? hero.accentColor : YuYuYuAssets.twilightCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected && _isLoadingYearActivity) ...[
                        const SizedBox(
                          width: 11,
                          height: 11,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: Color(0xFF160824),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        y?.toString() ?? 'All-Time',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? const Color(0xFF160824)
                              : YuYuYuAssets.blossomTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        _buildSoundtrackBar(summary, hero),
      ],
    );
  }

  Widget _buildSoundtrackBar(WrappedSummary summary, YuYuYuHeroine hero) {
    final track = _currentTrack;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: track == null
          ? const SizedBox.shrink()
          : ValueListenableBuilder<ThemeAudioState>(
              valueListenable: ThemeAudioService.instance.state,
              builder: (context, audioState, _) {
                final isCurrent = audioState.trackId == track.trackId;
                final isLoading = isCurrent && audioState.status == ThemeAudioStatus.loading;
                final isPlaying = isCurrent && audioState.status == ThemeAudioStatus.playing;
                final badgeColor =
                    track.isOpening ? const Color(0xFF00B4D8) : const Color(0xFFE040FB);
                final safeIdx = _currentTrackIndex.clamp(0, _playlist.length - 1);

                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: YuYuYuAssets.twilightCard.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isPlaying
                          ? hero.accentColor.withValues(alpha: 0.65)
                          : Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _toggleSoundtrackPlayPause,
                        tooltip: (isPlaying || isLoading)
                            ? 'Pause soundtrack'
                            : 'Play soundtrack',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                        icon: isLoading
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: hero.accentColor,
                                ),
                              )
                            : Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: hero.accentColor.withValues(
                                    alpha: isPlaying ? 0.24 : 0.14,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 18,
                                  color: hero.accentColor,
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showPlaylistSheet(summary, hero),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: badgeColor.withValues(alpha: 0.5),
                                        width: 0.7,
                                      ),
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
                                  WrappedSoundtrackEqualizer(
                                    ambient: _ambientController,
                                    isPlaying: isPlaying,
                                    color: hero.accentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      track.songName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Overpass',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${track.artist} · ${track.animeTitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w600,
                                  color: YuYuYuAssets.blossomTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _showPlaylistSheet(summary, hero),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.queue_music_rounded,
                                size: 12,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${safeIdx + 1}/${_playlist.length}',
                                style: const TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _playlist.length > 1 ? _playNextTrack : null,
                        tooltip: 'Next track',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                        icon: Icon(
                          Icons.skip_next_rounded,
                          size: 20,
                          color: _playlist.length > 1
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showPlaylistSheet(WrappedSummary summary, YuYuYuHeroine hero) {
    if (_playlist.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: YuYuYuAssets.twilightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: ValueListenableBuilder<ThemeAudioState>(
            valueListenable: ThemeAudioService.instance.state,
            builder: (ctx, audioState, _) {
              final subtitle = summary.year == null
                  ? 'All-Time Top Anime Themes (AniSongDB)'
                  : '${summary.periodLabel} New Anime OP/ED · Top Anime Fallback';
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.music_note_rounded, color: hero.accentColor, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Wrapped Soundtrack',
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${_playlist.length} tracks',
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: YuYuYuAssets.blossomTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11.5,
                        color: YuYuYuAssets.blossomTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(ctx).height * 0.48,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _playlist.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = _playlist[idx];
                          final isSelected = idx == _currentTrackIndex;
                          final isPlaying = isSelected &&
                              audioState.trackId == item.trackId &&
                              audioState.status == ThemeAudioStatus.playing;
                          final isLoading = isSelected &&
                              audioState.trackId == item.trackId &&
                              audioState.status == ThemeAudioStatus.loading;
                          final badgeColor = item.isOpening
                              ? const Color(0xFF00B4D8)
                              : const Color(0xFFE040FB);
                          final sourceColor = item.fromNewAnime
                              ? YuYuYuAssets.shinjuGold
                              : hero.accentColor;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.pop(ctx);
                              _consecutiveAudioErrors = 0;
                              _playTrackAt(idx, fadeInMs: 1200);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? hero.accentColor.withValues(alpha: 0.14)
                                    : YuYuYuAssets.twilightCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? hero.accentColor.withValues(alpha: 0.7)
                                      : Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  AppNetworkImage(
                                    imageUrl: item.coverUrl,
                                    width: 38,
                                    height: 52,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: badgeColor.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                item.shortBadge,
                                                style: TextStyle(
                                                  fontFamily: 'Overpass',
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: badgeColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: sourceColor.withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                item.fromNewAnime ? 'NEW' : 'TOP',
                                                style: TextStyle(
                                                  fontFamily: 'Overpass',
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: sourceColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                item.songName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily: 'Overpass',
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Overpass',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: YuYuYuAssets.blossomTextSecondary,
                                          ),
                                        ),
                                        Text(
                                          item.animeTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Overpass',
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: hero.accentColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isLoading)
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: hero.accentColor,
                                      ),
                                    )
                                  else
                                    Icon(
                                      isPlaying
                                          ? Icons.graphic_eq_rounded
                                          : Icons.play_circle_outline_rounded,
                                      color: isSelected
                                          ? hero.accentColor
                                          : Colors.white54,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  List<_WrappedChapter> _buildChapters(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final accent = hero.accentColor;
    final chapters = <_WrappedChapter>[];

    chapters.add(
      _WrappedChapter(
        slug: 'cover',
        hookText: 'Your ${summary.periodLabel} anime & manga film is ready.',
        artworkUrl: summary.topAnime.firstOrNull?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildCoverChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'totals',
        hookText:
            'You pressed play ${summary.episodesWatched} times across ${summary.animeCompleted} anime.',
        artworkUrl: summary.topAnime.elementAtOrNull(1)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildAnimeTotalsChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'udon',
        hookText: 'What does ${summary.hoursWatched.round()} hours of anime look like?',
        artworkUrl: summary.topAnime.elementAtOrNull(2)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildUdonLoreChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'calendar',
        hookText: 'Your watchlist pulsed across ${summary.daysActive} days.',
        artworkUrl: summary.topAnime.elementAtOrNull(3)?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: const Color(0xFF38BDF8),
        builder: (snap) => _buildCalendarChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'social',
        hookText: summary.biggestFanLikes > 0
            ? '${summary.biggestFanName} cheered loudest in your Hero Club.'
            : 'Your Hero Club journey in ${summary.periodLabel}.',
        artworkUrl: summary.topAnime.elementAtOrNull(4)?.coverUrl ??
            summary.bannerUrl ??
            summary.topAnime.firstOrNull?.coverUrl,
        builder: (snap) => _buildSocialPulseChapter(summary, hero, snap),
      ),
    );

    if (summary.firstCompleted != null || summary.lastCompleted != null) {
      chapters.add(
        _WrappedChapter(
          slug: 'bookends',
          hookText: 'Where your ${summary.periodLabel} opened, and where it closed.',
          artworkUrl: summary.firstCompleted?.coverUrl ??
              summary.lastCompleted?.coverUrl ??
              summary.topAnime.firstOrNull?.coverUrl,
          builder: (snap) => _buildBookendsChapter(summary, hero, titleLanguage, snap),
        ),
      );
    }

    if (summary.hottestTake != null || summary.guiltyPleasure != null) {
      chapters.add(
        _WrappedChapter(
          slug: 'hottake',
          hookText: 'One series sparked your boldest rating gap.',
          artworkUrl: summary.hottestTake?.entry.coverUrl ??
              summary.guiltyPleasure?.coverUrl ??
              summary.topAnime.firstOrNull?.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildHotTakeChapter(summary, hero, titleLanguage, snap),
        ),
      );
    }

    chapters.add(
      _WrappedChapter(
        slug: 'monthly',
        hookText: 'Month by month, ${summary.peakMonthLabel} crowned your pace.',
        artworkUrl: summary.topAnime.elementAtOrNull(2)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildMonthlyChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'pace',
        hookText: 'Instant 1-day sprints meet patient backlog gems.',
        artworkUrl: summary.topAnime.elementAtOrNull(3)?.coverUrl ??
            summary.topAnime.elementAtOrNull(1)?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: const Color(0xFF67E8F9),
        builder: (snap) => _buildPaceAndDecadesChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'radar',
        hookText: 'Twelve genres shaped your signature taste aura.',
        artworkUrl: summary.topAnime.elementAtOrNull(1)?.coverUrl ??
            summary.bannerUrl ??
            summary.topAnime.firstOrNull?.coverUrl,
        builder: (snap) => _buildRadarChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'formats',
        hookText: 'Formats & story themes woven through your year.',
        artworkUrl: summary.topAnime.firstOrNull?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildFormatsAndTagsChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'scores',
        hookText: 'Your strictness—and the studios behind every score.',
        artworkUrl: summary.topAnime.elementAtOrNull(4)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: YuYuYuAssets.shinjuGold,
        builder: (snap) => _buildScoresAndStudiosChapter(summary, hero, snap),
      ),
    );

    if (summary.year != null && summary.topNewAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'best_new_anime',
          hookText: 'Brand-new ${summary.year} releases that hooked you.',
          artworkUrl: summary.topNewAnime.first.coverUrl,
          secondaryColor: const Color(0xFF67E8F9),
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'NEW RELEASES • ${summary.year}',
            title: 'Best New Anime ${summary.year}',
            items: summary.topNewAnime,
            accent: const Color(0xFF67E8F9),
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.year != null && summary.topRewatchAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'rewatch_anime',
          hookText: 'Beloved worlds you came back to in ${summary.year}.',
          artworkUrl: summary.topRewatchAnime.first.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'COMFORT REWATCHES • ${summary.year}',
            title: 'Top Rewatches ${summary.year}',
            items: summary.topRewatchAnime,
            accent: YuYuYuAssets.shinjuGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.topAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'top5_anime',
          hookText: 'Out of ${summary.animeCompleted} anime, one wore the crown.',
          artworkUrl: summary.topAnime.first.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildTop5CrownChapter(
            eyebrow: 'HALL OF FAME • ANIME',
            title: 'Top 5 Anime',
            items: summary.topAnime,
            accent: accent,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.chaptersRead > 0 ||
        summary.mangaCompleted > 0 ||
        summary.topManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'manga_totals',
          hookText: 'Beyond anime, your ${summary.periodLabel} Manga chapter.',
          artworkUrl: summary.topManga.firstOrNull?.coverUrl ?? summary.bannerUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildMangaTotalsChapter(summary, snap),
        ),
      );
    }

    if (summary.year != null && summary.topNewManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'new_manga',
          hookText: 'Fresh ${summary.year} manga pages discovered.',
          artworkUrl: summary.topNewManga.first.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'NEW MANGA DISCOVERIES • ${summary.year}',
            title: 'New Manga ${summary.year}',
            items: summary.topNewManga,
            accent: YuYuYuAssets.shinjuGoldSoft,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.year != null && summary.topRereadManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'reread_manga',
          hookText: 'Favorite manga volumes reread in ${summary.year}.',
          artworkUrl: summary.topRereadManga.first.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'MANGA REREADS • ${summary.year}',
            title: 'Reread Manga ${summary.year}',
            items: summary.topRereadManga,
            accent: YuYuYuAssets.shinjuGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.topManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'top5_manga',
          hookText: 'Your highest-rated manga stories of ${summary.periodLabel}.',
          artworkUrl: summary.topManga.first.coverUrl,
          secondaryColor: YuYuYuAssets.shinjuGold,
          builder: (snap) => _buildTop5CrownChapter(
            eyebrow: 'HALL OF FAME • MANGA',
            title: 'Top 5 Manga',
            items: summary.topManga,
            accent: YuYuYuAssets.shinjuGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    chapters.add(
      _WrappedChapter(
        slug: 'persona',
        hookText: 'Your Hero Club spirit awakens at Rank ${summary.heroRank}.',
        artworkUrl: summary.bannerUrl,
        builder: (snap) => _buildPersonaChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'finale',
        hookText: 'Your complete Mankai Bento archive.',
        builder: (snap) => _buildFinalePosterChapter(summary, hero, titleLanguage, snap),
      ),
    );

    _lastChapterCount = chapters.length;
    return chapters;
  }

  Widget _buildStoryMode(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final chapters = _buildChapters(summary, hero, titleLanguage);
    final safeSlide = _currentSlide.clamp(0, chapters.length - 1);
    final snap = _isExporting;
    final count = chapters.length;

    return Column(
      children: [
        // Dynamic segmented Stories progress bar + compact Auto-Story toggle
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(count, (i) {
                    final isPast = i < safeSlide;
                    final isCurrent = i == safeSlide;
                    final segMargin = i == count - 1 ? 0.0 : (count > 12 ? 2.5 : 4.0);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (!_pageController.hasClients) return;
                          _pageController.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOut,
                          );
                        },
                        child: Container(
                          height: 3.5,
                          margin: EdgeInsets.only(right: segMargin),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AnimatedBuilder(
                            animation: _storyTimerController,
                            builder: (context, _) {
                              final fill = isPast
                                  ? 1.0
                                  : isCurrent
                                      ? ((!_storyAutoPlay || safeSlide >= count - 1)
                                          ? 1.0
                                          : _storyTimerController.value)
                                      : 0.0;
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill.clamp(0.0, 1.0),
                                child: Container(color: hero.accentColor),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: _storyAutoPlay ? 'Pause auto-story' : 'Play auto-story',
                child: InkWell(
                  onTap: _toggleStoryAutoPlay,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      _storyAutoPlay
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 16,
                      color: hero.accentColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (_) {
              if (!_storyAutoPlay || safeSlide >= count - 1) return;
              setState(() => _isStoryHoldPaused = true);
              _storyTimerController.stop();
            },
            onLongPressEnd: (_) {
              if (!_isStoryHoldPaused) return;
              setState(() => _isStoryHoldPaused = false);
              if (_storyAutoPlay && safeSlide < count - 1) {
                _storyTimerController.forward();
              }
            },
            onLongPressCancel: () {
              if (!_isStoryHoldPaused) return;
              setState(() => _isStoryHoldPaused = false);
              if (_storyAutoPlay && safeSlide < count - 1) {
                _storyTimerController.forward();
              }
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: count,
              onPageChanged: (idx) {
                setState(() => _currentSlide = idx);
                _triggerSlideAnimations();
              },
              itemBuilder: (context, idx) {
                final ch = chapters[idx];
                return _wrapChapter(
                  chapter: ch,
                  hero: hero,
                  summary: summary,
                  snap: snap,
                );
              },
            ),
          ),
        ),
        // Narrow-safe Bottom Nav Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: safeSlide == 0
                    ? null
                    : () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text(
                  '← Prev',
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${safeSlide + 1} / $count',
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: YuYuYuAssets.blossomTextSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              _storyExportIconButton(
                icon: Icons.download_rounded,
                tooltip: 'Save Slide PNG',
                fillColor: YuYuYuAssets.shinjuGold,
                iconColor: const Color(0xFF160824),
                onTap: _isExporting ? null : () => _handleExport(share: false),
              ),
              const SizedBox(width: 5),
              _storyExportIconButton(
                icon: Icons.share_rounded,
                tooltip: 'Share Slide',
                fillColor: hero.accentColor,
                iconColor: const Color(0xFF160824),
                onTap: _isExporting ? null : () => _handleExport(share: true),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () {
                  if (safeSlide < count - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  } else {
                    setState(() => _showBentoView = true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: hero.accentColor,
                  foregroundColor: const Color(0xFF160824),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  minimumSize: const Size(0, 34),
                ),
                child: Text(
                  safeSlide < count - 1 ? 'Next →' : 'Full Bento →',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _storyExportIconButton({
    required IconData icon,
    required String tooltip,
    required Color fillColor,
    required Color iconColor,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onTap == null ? fillColor.withValues(alpha: 0.45) : fillColor,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 34,
            height: 34,
            child: _isExporting
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                : Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }

  Widget _wrapChapter({
    required _WrappedChapter chapter,
    required YuYuYuHeroine hero,
    required WrappedSummary summary,
    required bool snap,
  }) {
    if (chapter.slug == 'finale') {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: chapter.builder(snap),
      );
    }

    final accent = hero.accentColor;
    final body = chapter.builder(snap);
    final stagedBody = chapter.slug == 'cover'
        ? body
        : YtmTwoPhaseReveal(
            animation: _slideAnimController,
            hookText: chapter.hookText,
            snap: snap,
            climaxChild: body,
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: _boundaryKeyForSlug(chapter.slug),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 400,
                  constraints: const BoxConstraints(minHeight: 540),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.42),
                      width: 1.25,
                    ),
                  ),
                  child: YtmGlassFilmStage(
                    ambient: _ambientController,
                    artworkUrl: chapter.artworkUrl,
                    fallbackAsset: hero.chibiAsset,
                    accentColor: accent,
                    secondaryColor: chapter.secondaryColor,
                    snap: snap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          stagedBody,
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: YtmGlassSurface(
                                  borderColor: accent,
                                  borderRadius: 999,
                                  fillAlpha: 0.08,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    '🌸 Mankai Wrapped ${summary.periodLabel} • ${summary.userName} • ${hero.shortName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: YuYuYuAssets.blossomTextPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chapterEyebrow(String label, Color color) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'Overpass',
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        color: color,
      ),
    );
  }

  Widget _buildCoverChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    return Column(
      children: [
        const SizedBox(height: 6),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.0,
          end: 0.45,
          snap: snap,
          child: YtmGlassSurface(
            borderColor: YuYuYuAssets.shinjuGold,
            borderRadius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: const Text(
              '🌸 PERSONAL ANILIST WRAPPED',
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: YuYuYuAssets.shinjuGold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.12,
          end: 0.58,
          snap: snap,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Mankai Wrapped ${summary.periodLabel}',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Partner Theme: ${hero.name} (${hero.chapterGroup})',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: hero.accentColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.22,
          end: 0.72,
          beginScale: 0.85,
          snap: snap,
          child: Container(
            width: 178,
            height: 178,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(color: YuYuYuAssets.shinjuGold, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: hero.accentColor.withValues(alpha: 0.35),
                  blurRadius: 28,
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Image.asset(hero.chibiAsset, width: 144, height: 144, fit: BoxFit.contain),
                Positioned(
                  right: -6,
                  top: -6,
                  child: Image.asset(hero.fairyAsset, width: 56, height: 56, fit: BoxFit.contain),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        WrappedStaggerItem(
          animation: _slideAnimController,
          start: 0.38,
          end: 0.85,
          snap: snap,
          child: YtmGlassSurface(
            borderColor: hero.accentColor,
            child: Text(
              '💬 "${hero.cuteGreeting}"\n${hero.clubTenet}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Overpass',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimeTotalsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final deltaPrefix = summary.episodesDelta >= 0 ? '+' : '';
    final animeDeltaPrefix = summary.animeCompletedDelta >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('ANIME TOTALS • ${summary.periodLabel}', accent),
        const Text(
          'Your Journey Totals',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: WrappedCountUpText(
                  animation: _slideAnimController,
                  value: summary.episodesWatched,
                  snap: snap,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 64,
                    height: 0.95,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'EPISODES WATCHED',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
              if (summary.year != null) ...[
                const SizedBox(height: 8),
                YtmGlassSurface(
                  borderColor: accent,
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    '$deltaPrefix${summary.episodesDelta} vs ${summary.prevPeriodLabel}',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Anime Done',
                '${summary.animeCompleted}',
                summary.year != null
                    ? '$animeDeltaPrefix${summary.animeCompletedDelta} vs ${summary.prevPeriodLabel}'
                    : '${summary.animeDropped}D · ${summary.animePaused}P',
                accent,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Watch Time',
                '${summary.hoursWatched.round()}h',
                '${summary.daysWatched.toStringAsFixed(1)} Days',
                YuYuYuAssets.shinjuGold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Mean Score',
                summary.animeMeanScore > 0
                    ? '${summary.animeMeanScore.toStringAsFixed(1)}%'
                    : '-',
                '${summary.animeDropped} Dropped',
                const Color(0xFF67E8F9),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _glassMetricTile(String label, String value, String sub, Color color) {
    return YtmGlassSurface(
      borderColor: color,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Overpass',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              sub,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Overpass',
                fontSize: 9.5,
                color: YuYuYuAssets.blossomTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUdonLoreChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final totalRewatches = summary.animeRewatches + summary.mangaRereads;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('UDON ENERGY & REWATCH LORE', YuYuYuAssets.shinjuGold),
        const Text(
          'Your Marathon in Hero Units',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        YtmGlassSurface(
          borderColor: YuYuYuAssets.shinjuGold,
          child: Row(
            children: [
              const Text('🍜', style: TextStyle(fontSize: 40)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: WrappedCountUpText(
                        animation: _slideAnimController,
                        value: summary.udonBowlsEquivalent,
                        suffix: ' Bowls',
                        snap: snap,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: YuYuYuAssets.shinjuGold,
                        ),
                      ),
                    ),
                    const Text(
                      'Equivalent bowls of Sanshu Sanuki Udon cooked!',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Tokyo–Osaka',
                '${summary.udonFlightsEquivalent}×',
                'Flights Worth ✈️',
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'Rewatch Lore',
                '$totalRewatches×',
                'Completed Loops 🔁',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final pct = summary.totalDaysInPeriod > 0
        ? (summary.daysActive / summary.totalDaysInPeriod).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('CALENDAR RHYTHM', const Color(0xFF67E8F9)),
        const Text(
          'Your Active Footprint',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final gaugeProg = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.50).clamp(0.0, 1.0),
                    );
              return WrappedCircularGauge(
                progress: pct,
                animationProgress: gaugeProg,
                accentColor: accent,
                size: 170,
                centerChild: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WrappedCountUpText(
                          animation: _slideAnimController,
                          value: summary.daysActive,
                          snap: snap,
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '/ ${summary.totalDaysInPeriod} DAYS',
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: YuYuYuAssets.shinjuGoldSoft,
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
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Peak Day',
                summary.mostActiveDayLabel,
                'Highest Progress',
                YuYuYuAssets.shinjuGold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'List Activity',
                '${summary.listActivityCount}',
                'Logged Updates',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSocialPulseChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('HERO CLUB SOCIAL PULSE', accent),
        const Text(
          'Your Community Aura',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            children: [
              const Text(
                'TOP FAN & SUPPORTER',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  summary.biggestFanName,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${summary.biggestFanLikes}♥ Likes Given',
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF160824),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Club Vibe',
                summary.sociabilityLabel,
                '${summary.statusPostsCount} Posts',
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'Purification',
                summary.purificationLabel,
                '${summary.messagesReceivedCount} Messages',
                YuYuYuAssets.shinjuGold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBookendsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('BOOKENDS • ${summary.periodLabel}', accent),
        const Text(
          'First & Last Completed',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _glassPosterCard(
                'FIRST COMPLETED',
                summary.firstCompleted,
                titleLanguage,
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _glassPosterCard(
                'LAST COMPLETED',
                summary.lastCompleted,
                titleLanguage,
                YuYuYuAssets.shinjuGold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _glassPosterCard(
    String label,
    WrappedMediaEntry? entry,
    String titleLanguage,
    Color color,
  ) {
    return YtmGlassSurface(
      borderColor: color,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 0.70,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: entry?.coverUrl != null
                  ? AppNetworkImage(imageUrl: entry!.coverUrl!, fit: BoxFit.cover)
                  : Container(
                      color: Colors.white.withValues(alpha: 0.08),
                      child: const Icon(Icons.movie_rounded, color: Colors.white54),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Center(
              child: Text(
                entry?.preferredTitle(titleLanguage) ?? '-',
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotTakeChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final ht = summary.hottestTake;
    final gp = summary.guiltyPleasure;
    final diffTxt =
        ht != null ? '${ht.scoreDiff >= 0 ? '+' : ''}${ht.scoreDiff} Diff' : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('UNAPOLOGETIC TASTE', YuYuYuAssets.shinjuGold),
        const Text(
          'Your Boldest Hottest Take',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        if (ht != null)
          YtmGlassSurface(
            borderColor: YuYuYuAssets.shinjuGold,
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 82,
                      height: 116,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ht.entry.coverUrl != null
                            ? AppNetworkImage(imageUrl: ht.entry.coverUrl!, fit: BoxFit.cover)
                            : Container(color: Colors.white10),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: YuYuYuAssets.shinjuGold,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '🔥 $diffTxt',
                              style: const TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF160824),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ht.entry.preferredTitle(titleLanguage),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _scoreBarRow('You', ht.entry.normalizedScore.round(), accent),
                const SizedBox(height: 6),
                _scoreBarRow('Global', ht.entry.globalAverageScore, Colors.white54),
              ],
            ),
          ),
        if (gp != null) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: accent,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Text('💎', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Guilty Pleasure: ${gp.preferredTitle(titleLanguage)} (${gp.normalizedScore.round()}%)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _scoreBarRow(String label, int score, Color color) {
    final frac = (score / 100.0).clamp(0.05, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$score%',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('MONTHLY RHYTHM', accent),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Peak Month: ${summary.peakMonthLabel} (${summary.peakMonthCount})',
            maxLines: 1,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        YtmGlassSurface(
          borderColor: accent,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.56).clamp(0.0, 1.0),
                    );
              return WrappedDualLineChart(
                current: summary.monthlyActivityCurrent,
                previous: summary.monthlyActivityPrev,
                accentColor: accent,
                currentLabel: summary.periodLabel,
                previousLabel: summary.prevPeriodLabel,
                height: 186,
                animationProgress: prog,
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Peak Month',
                summary.peakMonthLabel,
                '${summary.peakMonthCount} Activity',
                YuYuYuAssets.shinjuGold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassMetricTile(
                'Quietest Month',
                summary.quietMonthLabel,
                '${summary.quietMonthCount} Activity',
                accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaceAndDecadesChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final decEntries = summary.releaseDecades.entries.toList();
    final maxDec = decEntries.isEmpty
        ? 1
        : decEntries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('SPEED, PATIENCE & ERAS', const Color(0xFF67E8F9)),
        const Text(
          'Pace & Time Capsule',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '⚡ Fastest Binge: ${summary.fastestBingeLabel}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '🐢 Backlog Survivor: ${summary.backlogSurvivorLabel}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: YuYuYuAssets.shinjuGoldSoft,
                ),
              ),
              if (summary.oldestTitleLabel != '-') ...[
                const SizedBox(height: 6),
                Text(
                  '🕰️ Classic: ${summary.oldestTitleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ],
              if (summary.newestTitleLabel != '-') ...[
                const SizedBox(height: 4),
                Text(
                  '✨ Latest: ${summary.newestTitleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (decEntries.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: YuYuYuAssets.shinjuGold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RELEASE DECADES',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: YuYuYuAssets.shinjuGold,
                  ),
                ),
                const SizedBox(height: 8),
                for (final e in decEntries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 46,
                          child: Text(
                            e.key,
                            style: const TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: maxDec > 0 ? (e.value / maxDec).clamp(0.0, 1.0) : 0.0,
                              minHeight: 7,
                              backgroundColor: Colors.white.withValues(alpha: 0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.value}',
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRadarChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final topPairs = <({String axis, double val})>[
      for (int i = 0; i < summary.radarAxes.length && i < summary.genreRadarCurrent.length; i++)
        (axis: summary.radarAxes[i], val: summary.genreRadarCurrent[i]),
    ]..sort((a, b) => b.val.compareTo(a.val));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('12-AXIS GENRE AURA', accent),
        const Text(
          'Your Taste Constellation',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.56).clamp(0.0, 1.0),
                    );
              return WrappedGenreRadarChart(
                axes: summary.radarAxes,
                current: summary.genreRadarCurrent,
                previous: summary.genreRadarPrev,
                accentColor: accent,
                currentLabel: summary.periodLabel,
                previousLabel: summary.prevPeriodLabel,
                height: 215,
                animationProgress: prog,
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: topPairs.take(3).map((p) {
            return YtmGlassSurface(
              borderColor: YuYuYuAssets.shinjuGold,
              borderRadius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                '${p.axis} ${p.val.round()}%',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFormatsAndTagsChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('FORMATS & TOP TAGS', accent),
        const Text(
          'What Defined Your Picks',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        YtmGlassSurface(
          borderColor: accent,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.52).clamp(0.0, 1.0),
                    );
              return WrappedFormatDonutChart(
                slices: summary.formatBreakdown,
                accentColor: accent,
                animationProgress: prog,
              );
            },
          ),
        ),
        if (summary.topTags.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: YuYuYuAssets.shinjuGold,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: summary.topTags.take(10).map((t) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: t.tier == 3
                          ? YuYuYuAssets.shinjuGold.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    '#${t.name}',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: t.tier == 3 ? 12.5 : 11,
                      fontWeight: FontWeight.w700,
                      color: t.tier == 3 ? YuYuYuAssets.shinjuGold : Colors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScoresAndStudiosChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    final tensCount = summary.scoreHistogram.length == 10 ? summary.scoreHistogram[9] : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('SCORES & STUDIOS', YuYuYuAssets.shinjuGold),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            summary.animeMeanScore > 0
                ? '$tensCount× Score 10 • Mean ${summary.animeMeanScore.toStringAsFixed(1)}%'
                : 'Score Distribution',
            maxLines: 1,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 14),
        YtmGlassSurface(
          borderColor: YuYuYuAssets.shinjuGold,
          child: AnimatedBuilder(
            animation: _slideAnimController,
            builder: (context, _) {
              final prog = snap
                  ? 1.0
                  : Curves.easeOutCubic.transform(
                      ((_slideAnimController.value - 0.34) / 0.56).clamp(0.0, 1.0),
                    );
              return WrappedScoreHistogram(
                bins: summary.scoreHistogram,
                accentColor: accent,
                height: 132,
                animationProgress: prog,
              );
            },
          ),
        ),
        if (summary.topStudios.isNotEmpty) ...[
          const SizedBox(height: 12),
          YtmGlassSurface(
            borderColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOP STUDIOS & PUBLISHERS',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: summary.topStudios.take(5).map((st) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: accent.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        st,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCollectionShowcaseChapter({
    required String eyebrow,
    required String title,
    required List<WrappedMediaEntry> items,
    required Color accent,
    required String titleLanguage,
    required bool snap,
  }) {
    final showcase = items.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(eyebrow, accent),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < showcase.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: YtmGlassSurface(
              borderColor: i == 0 ? YuYuYuAssets.shinjuGold : accent,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      i == 0 ? '★1' : '#${i + 1}',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: i == 0 ? YuYuYuAssets.shinjuGold : accent,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 62,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: showcase[i].coverUrl != null
                          ? AppNetworkImage(imageUrl: showcase[i].coverUrl!, fit: BoxFit.cover)
                          : Container(color: Colors.white10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showcase[i].preferredTitle(titleLanguage),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (showcase[i].studios.isNotEmpty)
                          Text(
                            showcase[i].studios.first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 11,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${showcase[i].normalizedScore.round()}%',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: i == 0 ? YuYuYuAssets.shinjuGold : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTop5CrownChapter({
    required String eyebrow,
    required String title,
    required List<WrappedMediaEntry> items,
    required Color accent,
    required String titleLanguage,
    required bool snap,
  }) {
    final crown = items.first;
    final runners = items.skip(1).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow(eyebrow, accent),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        WrappedGoldShimmer(
          ambient: _ambientController,
          shimmerColor: YuYuYuAssets.shinjuGold,
          borderRadius: BorderRadius.circular(20),
          snap: snap,
          child: YtmGlassSurface(
            borderColor: YuYuYuAssets.shinjuGold,
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 112,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: crown.coverUrl != null
                        ? AppNetworkImage(imageUrl: crown.coverUrl!, fit: BoxFit.cover)
                        : Container(color: Colors.white10),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: YuYuYuAssets.shinjuGold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '👑 #1 CROWN',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF160824),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        crown.preferredTitle(titleLanguage),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${crown.normalizedScore.round()}% • ${crown.studios.firstOrNull ?? crown.format}',
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: YuYuYuAssets.shinjuGoldSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (runners.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: List.generate(4, (i) {
              if (i >= runners.length) {
                return const Expanded(child: SizedBox.shrink());
              }
              final r = runners[i];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 3 ? 0 : 8),
                  child: Column(
                    children: [
                      Text(
                        '#${i + 2}',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AspectRatio(
                        aspectRatio: 0.70,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: r.coverUrl != null
                              ? AppNetworkImage(imageUrl: r.coverUrl!, fit: BoxFit.cover)
                              : Container(color: Colors.white10),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.preferredTitle(titleLanguage),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildMangaTotalsChapter(WrappedSummary summary, bool snap) {
    const gold = YuYuYuAssets.shinjuGold;
    final chDeltaPrefix = summary.chaptersDelta >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chapterEyebrow('MANGA READING JOURNEY • ${summary.periodLabel}', gold),
        const Text(
          'Your Manga Chapter',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: WrappedCountUpText(
                  animation: _slideAnimController,
                  value: summary.chaptersRead,
                  snap: snap,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 64,
                    height: 0.95,
                    fontWeight: FontWeight.w900,
                    color: gold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'CHAPTERS READ',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: Colors.white,
                ),
              ),
              if (summary.year != null) ...[
                const SizedBox(height: 8),
                YtmGlassSurface(
                  borderColor: gold,
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    '$chDeltaPrefix${summary.chaptersDelta} vs ${summary.prevPeriodLabel}',
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: gold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _glassMetricTile(
                'Manga Done',
                '${summary.mangaCompleted}',
                '${summary.mangaRereads}× Reread',
                gold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Volumes',
                '${summary.volumesRead}',
                'Collected',
                const Color(0xFF67E8F9),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _glassMetricTile(
                'Mean Score',
                summary.mangaMeanScore > 0
                    ? '${summary.mangaMeanScore.toStringAsFixed(1)}%'
                    : '-',
                '${summary.mangaDropped} Dropped',
                const Color(0xFFF4A9C8),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPersonaChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    bool snap,
  ) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _chapterEyebrow('HERO CLUB PERSONA • 22 CHARACTERS', accent),
                  Text(
                    summary.personaTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: YuYuYuAssets.shinjuGold,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                summary.heroRank,
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF160824),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        YtmGlassSurface(
          borderColor: accent,
          child: Row(
            children: [
              SizedBox(
                width: 94,
                height: 94,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Image.asset(hero.chibiAsset, width: 90, height: 90, fit: BoxFit.contain),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Image.asset(hero.fairyAsset, width: 38, height: 38, fit: BoxFit.contain),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hero.name,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: YuYuYuAssets.shinjuGold,
                      ),
                    ),
                    Text(
                      '${hero.chapterLabel} • ${hero.flowerMotif}',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.personaQuote,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        YtmGlassSurface(
          borderColor: accent,
          child: Column(
            children: [
              for (int i = 0; i < summary.rpgStats.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == summary.rpgStats.length - 1 ? 0 : 8,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              summary.rpgStats[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${summary.rpgStats[i].value}/100',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: summary.rpgStats[i].value / 100.0,
                          minHeight: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _showHeroThemeSheet(summary),
          icon: const Icon(Icons.palette_rounded),
          label: const Text('Switch Theme (22 YuYuYu Heroes)'),
          style: OutlinedButton.styleFrom(
            foregroundColor: YuYuYuAssets.shinjuGold,
            side: BorderSide(color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.6)),
          ),
        ),
      ],
    );
  }

  int? _ownAuthenticatedUserId() {
    final authState = ref.watch(authControllerProvider);
    if (authState is Authenticated && authState.user.id == widget.userId) {
      return authState.user.id;
    }
    return null;
  }

  void _openPostToAniListSheet(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    int currentUserId,
  ) {
    HapticFeedback.selectionClick();
    if (_storyTimerController.isAnimating) {
      _storyTimerController.stop();
    }
    showWrappedPostToAniListSheet(
      context,
      summary: summary,
      hero: hero,
      titleLanguage: titleLanguage,
      currentUserId: currentUserId,
    );
  }

  Widget _buildFinalePosterChapter(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
    bool snap,
  ) {
    final ownUserId = _ownAuthenticatedUserId();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrappedGoldShimmer(
          ambient: _ambientController,
          shimmerColor: YuYuYuAssets.shinjuGold,
          borderRadius: BorderRadius.circular(24),
          snap: snap,
          child: SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: _showBentoView ? null : _posterBoundaryKey,
                child: WrappedBentoPoster(
                  summary: summary,
                  hero: hero,
                  isWidescreen: false,
                  titleLanguage: titleLanguage,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting ? null : () => _handleExport(share: false),
                icon: const Icon(Icons.download_rounded),
                label: Text(_isExporting ? 'Saving...' : 'Save PNG'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: YuYuYuAssets.shinjuGold,
                  side: BorderSide(color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.6)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isExporting ? null : () => _handleExport(share: true),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: hero.accentColor,
                  foregroundColor: const Color(0xFF160824),
                ),
              ),
            ),
          ],
        ),
        if (ownUserId != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isExporting
                ? null
                : () => _openPostToAniListSheet(
                      summary,
                      hero,
                      titleLanguage,
                      ownUserId,
                    ),
            icon: const Icon(Icons.campaign_rounded, size: 18),
            label: const Text('Post to AniList'),
            style: OutlinedButton.styleFrom(
              foregroundColor: hero.accentColor,
              side: BorderSide(color: hero.accentColor.withValues(alpha: 0.65)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBentoWorkspace(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final ownUserId = _ownAuthenticatedUserId();
    final poster = RepaintBoundary(
      key: _showBentoView ? _posterBoundaryKey : null,
      child: WrappedBentoPoster(
        summary: summary,
        hero: hero,
        isWidescreen: _bentoWidescreen,
        titleLanguage: titleLanguage,
      ),
    );

    return Column(
      children: [
        // Controls strip: Layout toggle + Save + Share (+ Post to AniList)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: _modeChip(
                  label: 'Portrait (9:16)',
                  selected: !_bentoWidescreen,
                  accent: hero.accentColor,
                  onTap: () => setState(() => _bentoWidescreen = false),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                flex: 6,
                child: _modeChip(
                  label: 'Widescreen Bento',
                  selected: _bentoWidescreen,
                  accent: hero.accentColor,
                  onTap: () => setState(() => _bentoWidescreen = true),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Save PNG',
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: ElevatedButton(
                    onPressed: _isExporting ? null : () => _handleExport(share: false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: YuYuYuAssets.shinjuGold,
                      foregroundColor: const Color(0xFF160824),
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: _isExporting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF160824),
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 17),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Tooltip(
                message: 'Share',
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: ElevatedButton(
                    onPressed: _isExporting ? null : () => _handleExport(share: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hero.accentColor,
                      foregroundColor: const Color(0xFF160824),
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Icon(Icons.share_rounded, size: 16),
                  ),
                ),
              ),
              if (ownUserId != null) ...[
                const SizedBox(width: 5),
                Tooltip(
                  message: 'Post to AniList',
                  child: SizedBox(
                    width: 34,
                    height: 34,
                    child: ElevatedButton(
                      onPressed: _isExporting
                          ? null
                          : () => _openPostToAniListSheet(
                                summary,
                                hero,
                                titleLanguage,
                                ownUserId,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: YuYuYuAssets.twilightCard,
                        foregroundColor: hero.accentColor,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: hero.accentColor.withValues(alpha: 0.7),
                          ),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Icon(Icons.campaign_rounded, size: 17),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Quick horizontal strip of all 22 Chibi Heroes
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: YuYuYuAssets.heroines.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final h = YuYuYuAssets.heroines[idx];
              final selected = h.id == hero.id;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _heroOverrideId = h.id);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected
                        ? h.accentColor.withValues(alpha: 0.22)
                        : YuYuYuAssets.twilightCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? h.accentColor
                          : Colors.white.withValues(alpha: 0.12),
                      width: selected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(h.chibiAsset, width: 32, height: 32, fit: BoxFit.contain),
                      const SizedBox(width: 5),
                      Text(
                        h.shortName,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: selected ? h.accentColor : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _bentoWidescreen
              ? InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 3.5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(10),
                    child: SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        child: poster,
                      ),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      child: poster,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _modeChip({
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : YuYuYuAssets.twilightCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? const Color(0xFF160824) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
