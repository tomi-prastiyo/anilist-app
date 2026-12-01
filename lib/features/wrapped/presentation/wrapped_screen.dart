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
    with WidgetsBindingObserver {
  final PageController _pageController = PageController(initialPage: 0, keepPage: false);
  final GlobalKey _posterBoundaryKey = GlobalKey();
  final List<GlobalKey> _slideBoundaryKeys = List.generate(9, (_) => GlobalKey());

  static const List<String> _slideSlugs = [
    'cover',
    'totals',
    'pulse',
    'highlights',
    'monthly',
    'radar',
    'top5',
    'persona',
    'finale',
  ];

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
    _trackCompletedSub =
        ThemeAudioService.instance.onTrackCompleted.listen(_handleTrackCompleted);
    ThemeAudioService.instance.state.addListener(_handleAudioStateChanged);
    _loadData();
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
    _soundtrackRequestId++;
    ThemeAudioService.instance.stop();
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
        _isLoading = false;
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

  Future<void> _selectYear(int? year) async {
    if (_isLoadingYearActivity) return;
    final raw = _rawData;
    if (raw == null) return;
    HapticFeedback.selectionClick();
    final initialSummary = WrappedCalculator.compute(raw, year: year);
    setState(() {
      _selectedYear = year;
      _summary = initialSummary;
    });
    unawaited(_loadSoundtrackForSummary(initialSummary));

    final repo = ref.read(wrappedRepositoryProvider);
    if (year == null) {
      if (!repo.hasAllTimeActivitiesLoaded(widget.userId)) {
        setState(() {
          _isLoadingYearActivity = true;
          _activityLoadStatus = 'Loading All-Time activity history...';
        });
        try {
          final updated = await repo.ensureAllTimeActivitiesLoaded(
            widget.userId,
            onProgress: (count, page) {
              if (!mounted || _selectedYear != null) return;
              setState(() {
                _activityLoadStatus = 'Loading All-Time activity... $count items (p. $page)';
              });
            },
          );
          if (!mounted || _selectedYear != null) return;
          final updatedSummary = WrappedCalculator.compute(updated, year: null);
          setState(() {
            _rawData = updated;
            _summary = updatedSummary;
            _isLoadingYearActivity = false;
            _activityLoadStatus = null;
          });
          unawaited(_loadSoundtrackForSummary(updatedSummary));
        } catch (_) {
          if (mounted && _selectedYear == null) {
            setState(() {
              _isLoadingYearActivity = false;
              _activityLoadStatus = null;
            });
          }
        }
      }
      return;
    }

    final needsFetch = !repo.hasActivitiesForYear(widget.userId, year) ||
        !repo.hasActivitiesForYear(widget.userId, year - 1);
    if (needsFetch) {
      setState(() {
        _isLoadingYearActivity = true;
        _activityLoadStatus = 'Loading $year & ${year - 1} activity...';
      });
      try {
        final updated = await repo.ensureYearAndPrevLoaded(
          widget.userId,
          year,
          onProgress: (count, page) {
            if (!mounted || _selectedYear != year) return;
            setState(() {
              _activityLoadStatus = 'Loading $year & ${year - 1} activity... $count items (p. $page)';
            });
          },
        );
        if (!mounted || _selectedYear != year) return;
        final updatedSummary = WrappedCalculator.compute(updated, year: year);
        setState(() {
          _rawData = updated;
          _summary = updatedSummary;
          _isLoadingYearActivity = false;
          _activityLoadStatus = null;
        });
        unawaited(_loadSoundtrackForSummary(updatedSummary));
      } catch (_) {
        if (mounted && _selectedYear == year) {
          setState(() {
            _isLoadingYearActivity = false;
            _activityLoadStatus = null;
          });
        }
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

    final isPosterTarget = _showBentoView || _currentSlide == 8;
    final targetKey = isPosterTarget
        ? _posterBoundaryKey
        : _slideBoundaryKeys[_currentSlide];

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

      final heroId = _resolveHero(summary).id;
      final fileName = isPosterTarget
          ? 'Mankai_Wrapped_${summary.periodLabel}_Bento_${_bentoWidescreen ? 'Wide' : 'Portrait'}_$heroId.png'
          : 'Mankai_Wrapped_${summary.periodLabel}_S${_currentSlide + 1}_${_slideSlugs[_currentSlide]}_$heroId.png';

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
          final label = isPosterTarget ? 'Poster' : 'Slide ${_currentSlide + 1}';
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
                                    'Partner Persona: ${YuYuYuAssets.byId(summary.matchedHeroId).name}',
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
                                  'Auto Sync',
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
                                      h.chapterGroup,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Overpass',
                                        fontSize: 10,
                                        color: YuYuYuAssets.blossomTextSecondary,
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

    return PopScope(
      canPop: !_isLoadingYearActivity,
      child: Scaffold(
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
                    : Stack(
                        children: [
                          AbsorbPointer(
                            absorbing: _isLoadingYearActivity,
                            child: Column(
                              children: [
                                _buildTopBar(summary, hero),
                                Expanded(
                                  child: _showBentoView
                                      ? _buildBentoWorkspace(summary, hero, titleLanguage)
                                      : _buildStoryMode(summary, hero, titleLanguage),
                                ),
                              ],
                            ),
                          ),
                          if (_isLoadingYearActivity)
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {},
                                child: Container(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(horizontal: 28),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 310),
                                    child: Container(
                                      padding: const EdgeInsets.all(22),
                                      decoration: BoxDecoration(
                                        color: YuYuYuAssets.twilightCard,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: accent.withValues(alpha: 0.45),
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.45),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircularProgressIndicator(color: accent),
                                          const SizedBox(height: 16),
                                          const Text(
                                            'Please wait...',
                                            style: TextStyle(
                                              fontFamily: 'Overpass',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            _activityLoadStatus ?? 'Loading activity data...',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontFamily: 'Overpass',
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Fetching your full activity history for accurate stats. Please wait until loading finishes.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontFamily: 'Overpass',
                                              fontSize: 11.5,
                                              height: 1.35,
                                              color: YuYuYuAssets.blossomTextSecondary,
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
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
                        'Mankai Wrapped ${summary.periodLabel}',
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
                onTap: () => setState(() {
                  final nextBento = !_showBentoView;
                  _showBentoView = nextBento;
                  if (!nextBento) {
                    _currentSlide = 0;
                  }
                }),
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
                  child: Text(
                    y?.toString() ?? 'All-Time',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? const Color(0xFF160824) : YuYuYuAssets.blossomTextSecondary,
                    ),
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

  Widget _buildStoryMode(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    return Column(
      children: [
        // 9-segment progress bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: List.generate(9, (i) {
              final active = i <= _currentSlide;
              return Expanded(
                child: GestureDetector(
                  onTap: () => _pageController.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOut,
                  ),
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: i == 8 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: active ? hero.accentColor : Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pageController,
            onPageChanged: (idx) => setState(() => _currentSlide = idx),
            children: [
              _wrapSlide(0, _buildSlide1Cover(summary, hero), summary, hero),
              _wrapSlide(1, _buildSlide2Totals(summary, hero), summary, hero),
              _wrapSlide(2, _buildSlide3Pulse(summary, hero), summary, hero),
              _wrapSlide(3, _buildSlide4FirstLastHotTake(summary, hero, titleLanguage), summary, hero),
              _wrapSlide(4, _buildSlide5Monthly(summary, hero), summary, hero),
              _wrapSlide(5, _buildSlide6RadarFormatsTags(summary, hero), summary, hero),
              _wrapSlide(6, _buildSlide7Top5AndScores(summary, hero, titleLanguage), summary, hero),
              _wrapSlide(7, _buildSlide8Persona(summary, hero), summary, hero),
              _wrapSlide(8, _buildSlide9FinalePoster(summary, hero, titleLanguage), summary, hero),
            ],
          ),
        ),
        // Bottom Nav Bar (with Save PNG & Share directly on every slide)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: _currentSlide == 0
                    ? null
                    : () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: const Text('← Prev'),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${_currentSlide + 1} / 9',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: YuYuYuAssets.blossomTextSecondary,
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
              const SizedBox(width: 6),
              _storyExportIconButton(
                icon: Icons.share_rounded,
                tooltip: 'Share Slide',
                fillColor: hero.accentColor,
                iconColor: const Color(0xFF160824),
                onTap: _isExporting ? null : () => _handleExport(share: true),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  if (_currentSlide < 8) {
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(
                  _currentSlide < 8 ? 'Next →' : 'Full Bento →',
                  style: const TextStyle(fontWeight: FontWeight.w900),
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
            width: 36,
            height: 36,
            child: _isExporting
                ? Padding(
                    padding: const EdgeInsets.all(9),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                : Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }

  Widget _wrapSlide(
    int index,
    Widget child,
    WrappedSummary summary,
    YuYuYuHeroine hero,
  ) {
    if (index == 8) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: child,
      );
    }

    final accent = hero.accentColor;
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
              key: _slideBoundaryKeys[index],
              child: Container(
                width: 400,
                constraints: const BoxConstraints(minHeight: 520),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.3),
                  gradient: RadialGradient(
                    center: const Alignment(0.75, -0.8),
                    radius: 1.4,
                    colors: [
                      accent.withValues(alpha: 0.22),
                      YuYuYuAssets.twilightSurface,
                      YuYuYuAssets.twilightBg,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    child,
                    const SizedBox(height: 14),
                    Text(
                      '🌸 Mankai Wrapped ${summary.periodLabel}  •  ${summary.userName}  •  ${hero.shortName}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: YuYuYuAssets.blossomTextSecondary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _slideCard(Color accent, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: YuYuYuAssets.twilightCard.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: child,
    );
  }

  Widget _buildSlide1Cover(WrappedSummary summary, YuYuYuHeroine hero) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: YuYuYuAssets.twilightCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.5)),
          ),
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
        const SizedBox(height: 10),
        Text(
          'Mankai Wrapped ${summary.periodLabel}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Overpass',
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        Text(
          'Partner Theme: ${hero.name} (${hero.chapterGroup})',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: hero.accentColor,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: 182,
          height: 182,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.28),
            border: Border.all(color: YuYuYuAssets.shinjuGold, width: 2.5),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Image.asset(hero.chibiAsset, width: 152, height: 152, fit: BoxFit.contain),
              Positioned(
                right: -6,
                top: -6,
                child: Image.asset(hero.fairyAsset, width: 58, height: 58, fit: BoxFit.contain),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _slideCard(
          hero.accentColor,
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
      ],
    );
  }

  Widget _buildSlide2Totals(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'MEGA TOTALS • ${summary.periodLabel}',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: accent,
          ),
        ),
        const Text(
          'Your Journey Totals',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _statTile('Anime Done', '${summary.animeCompleted}', accent)),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Manga Done', '${summary.mangaCompleted}', YuYuYuAssets.shinjuGold)),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Volumes', '${summary.volumesRead}', Colors.white)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _statTile('Episodes Watched', '${summary.episodesWatched}', accent)),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Chapters Read', '${summary.chaptersRead}', YuYuYuAssets.shinjuGold)),
          ],
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Time & Fun Conversions',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.daysWatched.toStringAsFixed(1)} Days (${summary.hoursWatched.round()} Hours) • ↻ ${summary.animeRewatches + summary.mangaRereads}× Rewatch',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '🍜 Equal to ${summary.udonBowlsEquivalent} bowls of Sanuki Udon or ${summary.udonFlightsEquivalent}× flights!',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12.5,
                  color: YuYuYuAssets.blossomTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statTile(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: YuYuYuAssets.twilightCard.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: YuYuYuAssets.blossomTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide3Pulse(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    final rows = <(String, String)>[
      ('Days Active', '${summary.daysActive} / ${summary.totalDaysInPeriod} days'),
      ('Most Active Day', summary.mostActiveDayLabel),
      ('Status Posts', '${summary.statusPostsCount}'),
      ('Messages Received', '${summary.messagesReceivedCount}'),
      ('List Activity', '${summary.listActivityCount}'),
      ('Biggest Fan', summary.biggestFanName),
      ('Hero Club Vibe', summary.sociabilityLabel),
      ('Purification Meter', summary.purificationLabel),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ACTIVITY & SOCIAL PULSE',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'Your Activity Footprint',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 12),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: _slideCard(
              accent,
              child: Row(
                children: [
                  Text(
                    r.$1,
                    style: const TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: YuYuYuAssets.blossomTextSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          r.$2,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSlide4FirstLastHotTake(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final accent = hero.accentColor;
    final ht = summary.hottestTake;
    final diffTxt = ht != null ? '${ht.scoreDiff >= 0 ? '+' : ''}${ht.scoreDiff} Diff' : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'MILESTONES & HOT TAKES',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'First, Last & Boldest Take',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _entryHighlightCard('First Completed', summary.firstCompleted, titleLanguage, accent)),
            const SizedBox(width: 10),
            Expanded(child: _entryHighlightCard('Last Completed', summary.lastCompleted, titleLanguage, YuYuYuAssets.shinjuGold)),
          ],
        ),
        const SizedBox(height: 10),
        _slideCard(
          YuYuYuAssets.shinjuGold,
          child: ht == null
              ? const Text('Rate a few titles to unlock your Hottest Take!', style: TextStyle(color: Colors.white70))
              : Row(
                  children: [
                    SizedBox(
                      width: 62,
                      height: 86,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ht.entry.coverUrl != null
                            ? AppNetworkImage(imageUrl: ht.entry.coverUrl!, fit: BoxFit.cover)
                            : Container(color: YuYuYuAssets.twilightInput),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🔥 HOTTEST TAKE ($diffTxt)',
                            style: TextStyle(fontFamily: 'Overpass', fontSize: 12, fontWeight: FontWeight.w900, color: accent),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ht.entry.preferredTitle(titleLanguage),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Overpass', fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                          Text(
                            'Your Score ${ht.entry.normalizedScore.round()}% vs Global ${ht.entry.globalAverageScore}%',
                            style: const TextStyle(fontFamily: 'Overpass', fontSize: 11.5, color: YuYuYuAssets.blossomTextSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _entryHighlightCard(
    String label,
    WrappedMediaEntry? entry,
    String titleLanguage,
    Color accent,
  ) {
    return _slideCard(
      accent,
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w800, color: accent),
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 0.72,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: entry?.coverUrl != null
                  ? AppNetworkImage(imageUrl: entry!.coverUrl!, fit: BoxFit.cover)
                  : Container(color: YuYuYuAssets.twilightInput, child: const Icon(Icons.movie_rounded, color: Colors.white38)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entry?.preferredTitle(titleLanguage) ?? '-',
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide5Monthly(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'MONTHLY RHYTHM & BINGE',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'Monthly Rhythm & Speed Records',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 12),
        _slideCard(
          accent,
          child: WrappedDualLineChart(
            current: summary.monthlyActivityCurrent,
            previous: summary.monthlyActivityPrev,
            accentColor: accent,
            currentLabel: summary.periodLabel,
            previousLabel: summary.prevPeriodLabel,
            height: 175,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _statTile('Peak Month', '${summary.peakMonthLabel} (${summary.peakMonthCount})', YuYuYuAssets.shinjuGold)),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Quietest Month', '${summary.quietMonthLabel} (${summary.quietMonthCount})', accent)),
          ],
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('⚡ Fastest Binge: ${summary.fastestBingeLabel}', style: const TextStyle(fontSize: 12.5, color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('🐢 Backlog Survivor: ${summary.backlogSurvivorLabel}', style: const TextStyle(fontSize: 12.5, color: YuYuYuAssets.blossomTextSecondary, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlide6RadarFormatsTags(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'GENRE SPIDER, FORMATS & TAGS',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'Your Taste Map',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: WrappedGenreRadarChart(
            axes: summary.radarAxes,
            current: summary.genreRadarCurrent,
            previous: summary.genreRadarPrev,
            accentColor: accent,
            currentLabel: summary.periodLabel,
            previousLabel: summary.prevPeriodLabel,
            height: 205,
          ),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: WrappedFormatDonutChart(
            slices: summary.formatBreakdown,
            accentColor: accent,
          ),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: summary.topTags.map((t) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '#${t.name}',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: t.tier == 3 ? 13 : 11.5,
                    fontWeight: FontWeight.w700,
                    color: t.tier == 3 ? YuYuYuAssets.shinjuGold : Colors.white,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSlide7Top5AndScores(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final accent = hero.accentColor;
    Widget rankedCard(String heading, List<WrappedMediaEntry> items, Color cardAccent) {
      return _slideCard(
        cardAccent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: const TextStyle(
                fontFamily: 'Overpass',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            for (int i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '#${i + 1}',
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: i == 0 ? YuYuYuAssets.shinjuGold : cardAccent,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        items[i].preferredTitle(titleLanguage),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11.5,
                          fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w600,
                          color: i == 0 ? YuYuYuAssets.shinjuGold : YuYuYuAssets.blossomTextPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${items[i].normalizedScore.round()}%',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cardAccent,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'HALL OF FAME & SCORE PROFILE',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'Top 5 & Scoring Profile',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: WrappedScoreHistogram(
            bins: summary.scoreHistogram,
            accentColor: accent,
            height: 94,
          ),
        ),
        const SizedBox(height: 10),
        if (summary.topAnime.isNotEmpty)
          rankedCard('🎬 Top Anime', summary.topAnime, accent),
        if (summary.topManga.isNotEmpty) ...[
          const SizedBox(height: 10),
          rankedCard('📚 Top Manga', summary.topManga, YuYuYuAssets.shinjuGold),
        ],
        const SizedBox(height: 10),
        if (summary.topStudios.isNotEmpty)
          _slideCard(
            accent,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: summary.topStudios.take(4).map((s) {
                return Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(s, style: const TextStyle(fontSize: 11, color: Colors.white)),
                  backgroundColor: YuYuYuAssets.twilightInput,
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildSlide8Persona(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'HERO CLUB PERSONA • 22 CHARACTERS',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const SizedBox(height: 4),
        Text(
          summary.personaTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'Overpass', fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 12),
        _slideCard(
          accent,
          child: Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Image.asset(hero.chibiAsset, width: 92, height: 92, fit: BoxFit.contain),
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
                      style: const TextStyle(fontFamily: 'Overpass', fontSize: 14, fontWeight: FontWeight.w900, color: YuYuYuAssets.shinjuGold),
                    ),
                    Text(
                      '${hero.chapterLabel} • ${hero.flowerMotif}',
                      style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w700, color: accent),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.personaQuote,
                      style: const TextStyle(fontFamily: 'Overpass', fontSize: 12, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: Column(
            children: summary.rpgStats.map((st) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(st.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                        Text('${st.value}/100', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: accent)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: st.value / 100.0,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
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

  Widget _buildSlide9FinalePoster(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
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
      ],
    );
  }

  Widget _buildBentoWorkspace(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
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
        // Controls strip: Layout toggle + Save + Share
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
              const SizedBox(width: 6),
              Expanded(
                flex: 6,
                child: _modeChip(
                  label: 'Widescreen Bento',
                  selected: _bentoWidescreen,
                  accent: hero.accentColor,
                  onTap: () => setState(() => _bentoWidescreen = true),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Save PNG',
                child: SizedBox(
                  width: 36,
                  height: 36,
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
                        : const Icon(Icons.download_rounded, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Share',
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: ElevatedButton(
                    onPressed: _isExporting ? null : () => _handleExport(share: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hero.accentColor,
                      foregroundColor: const Color(0xFF160824),
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Icon(Icons.share_rounded, size: 17),
                  ),
                ),
              ),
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
