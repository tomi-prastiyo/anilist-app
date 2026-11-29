import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/wrapped_export_service.dart';
import '../data/wrapped_models.dart';
import '../data/wrapped_repository.dart';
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

class _WrappedScreenState extends ConsumerState<WrappedScreen> {
  final PageController _pageController = PageController();
  final GlobalKey _posterBoundaryKey = GlobalKey();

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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _selectYear(int? year) {
    final raw = _rawData;
    if (raw == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedYear = year;
      _summary = WrappedCalculator.compute(raw, year: year);
    });
  }

  YuYuYuHeroine _resolveHero(WrappedSummary summary) {
    final id = _heroOverrideId ?? summary.matchedHeroId;
    return YuYuYuAssets.byId(id);
  }

  Future<void> _handleExport({required bool share}) async {
    final summary = _summary;
    if (summary == null || _isExporting) return;

    // Ensure Bento Poster view is mounted so RepaintBoundary is attached
    if (!_showBentoView && _currentSlide != 8) {
      setState(() => _showBentoView = true);
      await WidgetsBinding.instance.endOfFrame;
    }

    setState(() => _isExporting = true);
    try {
      final bytes = await WrappedExportService.captureBoundaryPng(_posterBoundaryKey);
      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Poster sedang disiapkan, coba lagi sebentar.')),
          );
        }
        return;
      }

      final fileName =
          'Mankai_Wrapped_${summary.periodLabel}_${_resolveHero(summary).id}.png';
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Poster tersimpan ke ${savedPath ?? "Pictures/Mankai"}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses gambar: $e')),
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
                        'Merangkai Mankai Wrapped kamu...',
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
                      message: _error ?? 'Gagal memuat data Wrapped.',
                      onRetry: () => _loadData(forceRefresh: true),
                    )
                  : Column(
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
                    Text(
                      'Mankai Wrapped ${summary.periodLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${summary.userName} • ${hero.shortName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: hero.accentColor,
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
                onTap: () => setState(() => _showBentoView = !_showBentoView),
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
      ],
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
              _wrapSlide(_buildSlide1Cover(summary, hero)),
              _wrapSlide(_buildSlide2Totals(summary, hero)),
              _wrapSlide(_buildSlide3Pulse(summary, hero)),
              _wrapSlide(_buildSlide4FirstLastHotTake(summary, hero, titleLanguage)),
              _wrapSlide(_buildSlide5Monthly(summary, hero)),
              _wrapSlide(_buildSlide6RadarFormatsTags(summary, hero)),
              _wrapSlide(_buildSlide7Top5AndScores(summary, hero, titleLanguage)),
              _wrapSlide(_buildSlide8Persona(summary, hero)),
              _wrapSlide(_buildSlide9FinalePoster(summary, hero, titleLanguage)),
            ],
          ),
        ),
        // Bottom Nav Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: const Text('← Prev'),
              ),
              Flexible(
                child: Text(
                  '${_currentSlide + 1} / 9',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ),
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

  Widget _wrapSlide(Widget child) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: child,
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
          'Total Petualanganmu',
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
                'Waktu & Konversi Lucu',
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: YuYuYuAssets.shinjuGold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.daysWatched.toStringAsFixed(1)} Hari (${summary.hoursWatched.round()} Jam) • ↻ ${summary.animeRewatches + summary.mangaRereads}× Rewatch',
                style: const TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '🍜 Setara energi ${summary.udonBowlsEquivalent} mangkuk Sanuki Udon atau ${summary.udonFlightsEquivalent}× penerbangan!',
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
          Text(
            val,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: YuYuYuAssets.blossomTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide3Pulse(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = hero.accentColor;
    final rows = <(String, String)>[
      ('Days Active', '${summary.daysActive} / ${summary.totalDaysInPeriod} hari'),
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
          'Jejak Aktivitasmu',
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
                  Expanded(
                    child: Text(
                      r.$1,
                      style: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: YuYuYuAssets.blossomTextSecondary,
                      ),
                    ),
                  ),
                  Text(
                    r.$2,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: accent,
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
          'Pembuka, Penutup & Opini Berani',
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
              ? const Text('Beri rating beberapa judul untuk melihat Hottest Take kamu!', style: TextStyle(color: Colors.white70))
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
                            'Skormu ${ht.entry.normalizedScore.round()}% vs Global ${ht.entry.globalAverageScore}%',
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
          'Ritme Bulanan & Rekor Ngebut',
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
          'Peta Selera Kamu',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'HALL OF FAME & SCORE PROFILE',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
        ),
        const Text(
          'Top 5 & Cara Memberi Nilai',
          style: TextStyle(fontFamily: 'Overpass', fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        const SizedBox(height: 10),
        _slideCard(
          accent,
          child: WrappedScoreHistogram(
            bins: summary.scoreHistogram,
            accentColor: accent,
            height: 100,
          ),
        ),
        const SizedBox(height: 10),
        if (summary.topAnime.isNotEmpty)
          _slideCard(
            accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🎬 Top Anime', style: TextStyle(fontFamily: 'Overpass', fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 6),
                for (int i = 0; i < summary.topAnime.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '#${i + 1}  ${summary.topAnime[i].preferredTitle(titleLanguage)} (${summary.topAnime[i].normalizedScore.round()}%)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12,
                        fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w600,
                        color: i == 0 ? YuYuYuAssets.shinjuGold : YuYuYuAssets.blossomTextPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        if (summary.topStudios.isNotEmpty)
          _slideCard(
            accent,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: summary.topStudios.map((s) {
                return Chip(
                  label: Text(s, style: const TextStyle(fontSize: 11.5, color: Colors.white)),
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
          label: const Text('Ganti Tema dari 22 Karakter YuYuYu'),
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
        RepaintBoundary(
          key: _showBentoView ? null : _posterBoundaryKey,
          child: WrappedBentoPoster(
            summary: summary,
            hero: hero,
            isWidescreen: false,
            titleLanguage: titleLanguage,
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
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _modeChip(
                  label: 'Portrait (9:16)',
                  selected: !_bentoWidescreen,
                  accent: hero.accentColor,
                  onTap: () => setState(() => _bentoWidescreen = false),
                ),
                const SizedBox(width: 6),
                _modeChip(
                  label: 'Widescreen Bento',
                  selected: _bentoWidescreen,
                  accent: hero.accentColor,
                  onTap: () => setState(() => _bentoWidescreen = true),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _isExporting ? null : () => _handleExport(share: false),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(_isExporting ? 'Saving...' : 'Save PNG'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: YuYuYuAssets.shinjuGold,
                    foregroundColor: const Color(0xFF160824),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton.icon(
                  onPressed: _isExporting ? null : () => _handleExport(share: true),
                  icon: const Icon(Icons.share_rounded, size: 16),
                  label: const Text('Share'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hero.accentColor,
                    foregroundColor: const Color(0xFF160824),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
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
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: poster,
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  child: poster,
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : YuYuYuAssets.twilightCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? const Color(0xFF160824) : Colors.white,
          ),
        ),
      ),
    );
  }
}
