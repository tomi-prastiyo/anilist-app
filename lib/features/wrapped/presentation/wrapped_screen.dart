import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/madoka_assets.dart';
import '../../../core/constants/pripri_assets.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/widgets/mankai_motifs.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_detail/data/theme_audio_service.dart';
import '../data/wrapped_export_service.dart';
import '../data/wrapped_models.dart';
import '../data/wrapped_repository.dart';
import '../data/wrapped_soundtrack_service.dart';
import '../data/wrapped_theme_profile.dart';
import 'widgets/wrapped_bento_poster.dart';
import 'widgets/wrapped_charts.dart';
import 'widgets/wrapped_motion.dart';
import 'widgets/wrapped_post_to_anilist_sheet.dart';

part 'parts/wrapped_screen_chrome.dart';
part 'parts/wrapped_screen_chapters_part1.dart';
part 'parts/wrapped_screen_chapters_part2.dart';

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
  final GlobalKey _batchBoundaryKey = GlobalKey();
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
  WrappedMediaScope _selectedScope = WrappedMediaScope.both;
  bool _yearInitialized = false;
  bool _showBentoView = false;
  bool _bentoWidescreen = false;
  int _currentSlide = 0;
  String? _heroOverrideId; // null => Auto sync Persona matchedHeroId
  String? _agentOverrideId; // null => Auto sync PriPri matched agent
  String? _madokaOverrideId; // null => Auto sync Madoka matched character
  bool _isExporting = false;
  bool _isBatchExporting = false;
  bool _cancelBatchExport = false;
  int _batchCompleted = 0;
  int _batchTotal = 0;
  String _batchStatusLabel = '';
  Widget? _batchStageWidget;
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
    var count = 11; // cover, udon, calendar, social, monthly, pace, radar, formats, scores, persona, finale
    if (summary.mediaScope.includesAnime) count++; // totals
    if (summary.mediaScope.isMangaOnly) count++; // manga_totals promoted to slide 2
    if (summary.firstCompleted != null || summary.lastCompleted != null) count++;
    if (summary.hottestTake != null || summary.guiltyPleasure != null) count++;
    if (summary.mediaScope.includesAnime) {
      if (summary.year != null && summary.topNewAnime.isNotEmpty) count++;
      if (summary.year != null && summary.topRewatchAnime.isNotEmpty) count++;
      if (summary.topAnime.isNotEmpty) count++;
    }
    if (summary.mediaScope == WrappedMediaScope.both &&
        (summary.chaptersRead > 0 ||
            summary.mangaCompleted > 0 ||
            summary.topManga.isNotEmpty)) {
      count++;
    }
    if (summary.mediaScope.includesManga) {
      if (summary.year != null && summary.topNewManga.isNotEmpty) count++;
      if (summary.year != null && summary.topRereadManga.isNotEmpty) count++;
      if (summary.topManga.isNotEmpty) count++;
    }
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
      final summary = WrappedCalculator.compute(
        raw,
        year: defaultYear,
        scope: _selectedScope,
      );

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

  void _selectMediaScope(WrappedMediaScope scope) {
    if (_selectedScope == scope || _isBatchExporting || _isExporting) return;
    final raw = _rawData;
    if (raw == null) return;
    HapticFeedback.selectionClick();
    final nextSummary = WrappedCalculator.compute(
      raw,
      year: _selectedYear,
      scope: scope,
    );
    setState(() {
      _selectedScope = scope;
      _summary = nextSummary;
      _lastChapterCount = _chapterCountFor(nextSummary);
      _currentSlide = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isLoadingYearActivity) return;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _triggerSlideAnimations();
    });
    unawaited(_loadSoundtrackForSummary(nextSummary));
  }

  Future<void> _selectYear(int? year) async {
    if (_selectedYear == year || _isBatchExporting) return;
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
      final nextSummary = WrappedCalculator.compute(
        raw,
        year: year,
        scope: _selectedScope,
      );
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
      final updatedSummary = WrappedCalculator.compute(
        updated,
        year: year,
        scope: _selectedScope,
      );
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
    return '${summary.year ?? 'all'}|${summary.mediaScope.name}|$newIds|$topIds';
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

    if (summary.mediaScope.isMangaOnly) return;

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
      title: track.songName,
      artist: track.artist,
      animeTitle: track.animeTitle,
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

  PriPriAgent _resolveAutoPriPriAgent(WrappedSummary summary) {
    return PriPriAssets.matchWrappedAgent(
      topGenres: summary.rankedTopGenres,
      rewatches: summary.animeRewatches + summary.mangaRereads,
      episodesWatched: summary.episodesWatched,
    );
  }

  PriPriAgent _resolvePriPriAgent(WrappedSummary summary) {
    if (_agentOverrideId != null) {
      return PriPriAssets.byId(_agentOverrideId);
    }
    return _resolveAutoPriPriAgent(summary);
  }

  MadokaCharacter _resolveAutoMadokaCharacter(WrappedSummary summary) {
    return MadokaAssets.matchWrappedCharacter(
      topGenres: summary.rankedTopGenres,
      rewatches: summary.animeRewatches + summary.mangaRereads,
      episodesWatched: summary.episodesWatched,
    );
  }

  MadokaCharacter _resolveMadokaCharacter(WrappedSummary summary) {
    if (_madokaOverrideId != null) {
      return MadokaAssets.byId(_madokaOverrideId);
    }
    return _resolveAutoMadokaCharacter(summary);
  }

  Color get _pGold => switch (context.animeThemeStyle) {
        AnimeThemeStyle.madoka => MadokaAssets.baroqueGold,
        AnimeThemeStyle.princessPrincipal => PriPriAssets.antiqueBrass,
        _ => YuYuYuAssets.shinjuGold,
      };
  Color get _pGoldSoft => switch (context.animeThemeStyle) {
        AnimeThemeStyle.madoka => MadokaAssets.baroqueGoldSoft,
        AnimeThemeStyle.princessPrincipal => PriPriAssets.antiqueBrassSoft,
        _ => YuYuYuAssets.shinjuGoldSoft,
      };
  Color get _pSurface => switch (context.animeThemeStyle) {
        AnimeThemeStyle.madoka => MadokaAssets.kaitenSurface,
        AnimeThemeStyle.princessPrincipal => PriPriAssets.albionSurface,
        _ => YuYuYuAssets.twilightSurface,
      };
  Color get _pCard => switch (context.animeThemeStyle) {
        AnimeThemeStyle.madoka => MadokaAssets.kaitenCard,
        AnimeThemeStyle.princessPrincipal => PriPriAssets.albionCard,
        _ => YuYuYuAssets.twilightCard,
      };
  Color get _pTextSecondary => switch (context.animeThemeStyle) {
        AnimeThemeStyle.madoka => MadokaAssets.velvetSecondary,
        AnimeThemeStyle.princessPrincipal => PriPriAssets.parchmentSecondary,
        _ => YuYuYuAssets.blossomTextSecondary,
      };

  WrappedThemeProfile _resolveProfile(WrappedSummary? summary) {
    if (context.isPrincessPrincipal) {
      final agent = summary != null
          ? _resolvePriPriAgent(summary)
          : ref.read(pripriAgentProvider);
      return WrappedThemeProfile.fromPriPri(agent);
    }
    if (context.isMadoka) {
      final character = summary != null
          ? _resolveMadokaCharacter(summary)
          : ref.read(madokaCharacterProvider);
      return WrappedThemeProfile.fromMadoka(character);
    }
    final hero = summary != null
        ? _resolveHero(summary)
        : YuYuYuAssets.heroines.first;
    return WrappedThemeProfile.fromYuYuYu(hero);
  }

  Future<void> _handleExport({required bool share}) async {
    final summary = _summary;
    if (summary == null || _isExporting) return;

    final hero = _resolveHero(summary);
    final profile = _resolveProfile(summary);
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

      final fileName = WrappedExportService.buildExportFileName(
        prefix: profile.filePrefix,
        periodLabel: summary.periodLabel,
        scopeSlug: summary.mediaScope.fileSlug,
        partnerId: profile.id,
        itemSlug: isPosterTarget
            ? 'Bento_${_bentoWidescreen ? 'Wide' : 'Portrait'}'
            : 'S${safeIdx + 1}_${activeChapter.slug}',
      );

      if (share) {
        await WrappedExportService.sharePng(
          bytes: bytes,
          fileName: fileName,
          caption: 'My ${summary.periodLabel} ${profile.titlePrefix} ${profile.shareEmoji}',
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


  Future<void> _precacheWrappedImages(WrappedSummary summary) async {
    final urls = <String>{
      if (summary.bannerUrl != null && summary.bannerUrl!.trim().isNotEmpty)
        summary.bannerUrl!.trim(),
      if (summary.avatarUrl != null && summary.avatarUrl!.trim().isNotEmpty)
        summary.avatarUrl!.trim(),
      for (final e in [
        ...summary.topAnime,
        ...summary.topNewAnime,
        ...summary.topRewatchAnime,
        ...summary.topManga,
        ...summary.topNewManga,
        ...summary.topRereadManga,
        if (summary.firstCompleted != null) summary.firstCompleted!,
        if (summary.lastCompleted != null) summary.lastCompleted!,
        if (summary.hottestTake != null) summary.hottestTake!.entry,
        if (summary.guiltyPleasure != null) summary.guiltyPleasure!,
      ])
        if (e.coverUrl != null && e.coverUrl!.trim().isNotEmpty)
          e.coverUrl!.trim(),
    };
    if (urls.isEmpty || !mounted) return;
    await Future.wait(
      urls.map((url) {
        return precacheImage(CachedNetworkImageProvider(url), context)
            .timeout(const Duration(seconds: 4))
            .catchError((_) {});
      }),
    );
  }

  Future<void> _handleBatchExport({
    required bool includeStorySlides,
    required bool includePortraitBento,
    required bool includeWidescreenBento,
  }) async {
    final summary = _summary;
    if (summary == null || _isExporting || _isBatchExporting) return;

    final hero = _resolveHero(summary);
    final profile = _resolveProfile(summary);
    final titleLanguage = ref.read(titleLanguageProvider);
    final chapters = _buildChapters(summary, hero, titleLanguage);

    final items = <({String label, String fileName, Widget widget})>[];
    var batchIdx = 1;

    if (includeStorySlides) {
      for (final ch in chapters) {
        if (ch.slug == 'finale') continue;
        final label = ch.slug.replaceAll('_', ' ');
        final fileName = WrappedExportService.buildExportFileName(
          prefix: profile.filePrefix,
          periodLabel: summary.periodLabel,
          scopeSlug: summary.mediaScope.fileSlug,
          partnerId: profile.id,
          itemSlug: ch.slug,
          batchIndex: batchIdx++,
        );
        items.add((
          label: label,
          fileName: fileName,
          widget: _buildStoryStageCard(
            chapter: ch,
            hero: hero,
            summary: summary,
            snap: true,
          ),
        ));
      }
    }

    if (includePortraitBento) {
      final fileName = WrappedExportService.buildExportFileName(
        prefix: profile.filePrefix,
        periodLabel: summary.periodLabel,
        scopeSlug: summary.mediaScope.fileSlug,
        partnerId: profile.id,
        itemSlug: 'bento_portrait',
        batchIndex: includeStorySlides ? batchIdx++ : null,
      );
      items.add((
        label: 'Portrait Bento',
        fileName: fileName,
        widget: WrappedBentoPoster(
          summary: summary,
          hero: hero,
          themeProfile: profile,
          isWidescreen: false,
          titleLanguage: titleLanguage,
        ),
      ));
    }

    if (includeWidescreenBento) {
      final fileName = WrappedExportService.buildExportFileName(
        prefix: profile.filePrefix,
        periodLabel: summary.periodLabel,
        scopeSlug: summary.mediaScope.fileSlug,
        partnerId: profile.id,
        itemSlug: 'bento_wide',
        batchIndex: includeStorySlides ? batchIdx++ : null,
      );
      items.add((
        label: 'Widescreen Bento',
        fileName: fileName,
        widget: WrappedBentoPoster(
          summary: summary,
          hero: hero,
          themeProfile: profile,
          isWidescreen: true,
          titleLanguage: titleLanguage,
        ),
      ));
    }

    if (items.isEmpty) return;

    _storyTimerController.stop();
    setState(() {
      _isExporting = true;
      _isBatchExporting = true;
      _cancelBatchExport = false;
      _batchCompleted = 0;
      _batchTotal = items.length;
      _batchStatusLabel = 'Preparing cover art...';
      _batchStageWidget = null;
    });

    var savedCount = 0;
    var wasCancelled = false;
    try {
      await _precacheWrappedImages(summary);
      for (int i = 0; i < items.length; i++) {
        if (!mounted || _cancelBatchExport) {
          wasCancelled = true;
          break;
        }
        final item = items[i];
        setState(() {
          _batchStatusLabel = 'Saving ${i + 1}/${items.length} • ${item.label}';
          _batchStageWidget = item.widget;
        });
        await WidgetsBinding.instance.endOfFrame;
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || _cancelBatchExport) {
          wasCancelled = true;
          break;
        }
        final bytes = await WrappedExportService.captureBoundaryPng(
          _batchBoundaryKey,
          pixelRatio: 2.0,
        );
        if (bytes != null) {
          await WrappedExportService.savePngToGallery(
            bytes: bytes,
            fileName: item.fileName,
          );
          savedCount++;
        }
        if (mounted) {
          setState(() => _batchCompleted = i + 1);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Batch save interrupted: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _batchStageWidget = null;
          _isBatchExporting = false;
          _isExporting = false;
          _cancelBatchExport = false;
        });
        final msg = wasCancelled
            ? 'Cancelled — saved $savedCount/${items.length} images to Pictures/Mankai'
            : 'Saved $savedCount/${items.length} images to Pictures/Mankai';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        if (!_showBentoView && !_isLoadingYearActivity) {
          _triggerSlideAnimations();
        }
      }
    }
  }

  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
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
    final profile = _resolveProfile(summary);
    final accent = profile.accent;

    return PopScope(
      canPop: !_isBatchExporting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isBatchExporting) {
          setState(() => _cancelBatchExport = true);
        }
      },
      child: Scaffold(
        backgroundColor: profile.bg,
        body: Stack(
          children: [
            // Hidden active staging tree (painted behind opaque background, never Offstage)
            if (_batchStageWidget != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      child: MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(textScaler: TextScaler.noScaling),
                        child: RepaintBoundary(
                          key: _batchBoundaryKey,
                          child: _batchStageWidget!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.75, -0.75),
                    radius: 1.35,
                    colors: [
                      accent.withValues(alpha: 0.22),
                      profile.surface,
                      profile.bg,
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
                              Text(
                                'Crafting your ${profile.titlePrefix}...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: profile.textPrimary,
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
                                          ? _buildBentoWorkspace(
                                              summary, hero, titleLanguage)
                                          : _buildStoryMode(
                                              summary, hero, titleLanguage)),
                                ),
                              ],
                            ),
                ),
              ),
            ),
            if (_isBatchExporting) _buildBatchProgressOverlay(profile),
          ],
        ),
      ),
    );
  }

}
