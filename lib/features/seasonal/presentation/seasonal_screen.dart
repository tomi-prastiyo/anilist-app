import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../shared/cards/media_card.dart';
import '../../../shared/feedback/empty_view.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/feedback/shimmer_loading.dart';
import '../../home/data/home_repository.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/seasonal_repository.dart';

class SeasonalScreen extends ConsumerStatefulWidget {
  const SeasonalScreen({super.key});

  @override
  ConsumerState<SeasonalScreen> createState() => _SeasonalScreenState();
}

class _SeasonalScreenState extends ConsumerState<SeasonalScreen> {
  final ScrollController _scrollController = ScrollController();
  late String _selectedSeason;
  late int _selectedYear;
  List<Map<String, dynamic>> _mediaList = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 1;
  bool _hasNextPage = true;

  final List<String> _seasons = ['WINTER', 'SPRING', 'SUMMER', 'FALL'];
  late final List<int> _years;

  String _formatSeasonLabel(String season) {
    switch (season.toUpperCase()) {
      case 'WINTER':
        return 'Winter';
      case 'SPRING':
        return 'Spring';
      case 'SUMMER':
        return 'Summer';
      case 'FALL':
        return 'Fall';
      default:
        return season;
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedSeason = HomeRepository.getCurrentSeason();
    _selectedYear = HomeRepository.getCurrentYear();

    final currentYear = _selectedYear;
    _years = List.generate(10, (i) => currentYear + 1 - i);

    _scrollController.addListener(_onScroll);
    _loadSeasonalMedia(reset: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    // Trigger load more at 80% scroll depth with strict sentinel guard
    if (maxScroll > 0 && currentScroll >= maxScroll * 0.8) {
      if (!_isLoading && !_isLoadingMore && _hasNextPage) {
        _loadSeasonalMedia(reset: false);
      }
    }
  }

  Future<void> _loadSeasonalMedia({bool reset = false}) async {
    if (reset) {
      setState(() {
        _currentPage = 1;
        _hasNextPage = true;
        _isLoading = true;
        _isLoadingMore = false;
        _error = null;
        _mediaList = [];
      });
    } else {
      if (_isLoading || _isLoadingMore || !_hasNextPage) return;
      setState(() {
        _isLoadingMore = true;
        _currentPage++;
      });
    }

    try {
      final repo = ref.read(seasonalRepositoryProvider);
      final data = await repo.fetchSeasonalAnime(
        page: _currentPage,
        season: _selectedSeason,
        year: _selectedYear,
        includeAdult: ref.read(adultContentProvider),
      );

      final pageInfo = data['pageInfo'] as Map<String, dynamic>?;
      final hasNext = pageInfo?['hasNextPage'] as bool? ?? false;
      final media = (data['media'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      if (mounted) {
        setState(() {
          _hasNextPage = hasNext;
          if (reset) {
            _mediaList = media;
          } else {
            _mediaList.addAll(media);
          }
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

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(adultContentProvider, (_, _) {
      _loadSeasonalMedia(reset: true);
    });
    final titleLang = ref.watch(titleLanguageProvider);
    final animeLists = ref.watch(animeListControllerProvider).valueOrNull ?? const [];
    final inListMap = <int, String>{};
    for (final group in animeLists) {
      final st = (group['status'] as String?) ?? '';
      final entries = (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final e in entries) {
        final mid = e['media']?['id'] as int?;
        if (mid != null && st.isNotEmpty) {
          inListMap[mid] = st;
        }
      }
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        titleSpacing: AppSpacing.p16,
        title: Text(
          'Seasonal Chart',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontWeight: FontWeight.w900,
            fontSize: 18.5,
            color: context.appTextPrimary,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 10),
            child: Row(
              children: [
                // Season Selector
                Expanded(
                  flex: 3,
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: context.appInputSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedSeason,
                        dropdownColor: context.appSurface,
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down_rounded, color: context.appTextSecondary),
                        items: _seasons.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Text(
                              _formatSeasonLabel(s),
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.appTextPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedSeason = val);
                            if (_scrollController.hasClients) {
                              _scrollController.jumpTo(0);
                            }
                            _loadSeasonalMedia(reset: true);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Year Selector
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: context.appInputSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedYear,
                        dropdownColor: context.appSurface,
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down_rounded, color: context.appTextSecondary),
                        items: _years.map((y) {
                          return DropdownMenuItem(
                            value: y,
                            child: Text(
                              '$y',
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.appTextPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedYear = val);
                            if (_scrollController.hasClients) {
                              _scrollController.jumpTo(0);
                            }
                            _loadSeasonalMedia(reset: true);
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const ShimmerMediaGrid(count: 9)
          : (_error != null && _mediaList.isEmpty)
              ? ErrorView(
                  message: _error!,
                  onRetry: () => _loadSeasonalMedia(reset: true),
                )
              : _mediaList.isEmpty
              ? const EmptyView(
                  title: 'No Anime Found',
                  subtitle: 'No seasonal anime found for this season and year.',
                  icon: Icons.movie_filter_outlined,
                )
              : RefreshIndicator(
                  onRefresh: () => _loadSeasonalMedia(reset: true),
                  color: context.appAccent,
                  backgroundColor: context.appSurface,
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(AppSpacing.p16),
                        sliver: SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount:
                                MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
                            childAspectRatio: 0.67,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final media = _mediaList[index];
                              final id = media['id'] as int?;
                              return MediaCard(
                                media: media,
                                mode: MediaCardMode.grid,
                                accentColor: context.appAccent,
                                titlePreference: titleLang,
                                inListBadge: id != null ? inListMap[id] : null,
                                onTap: () {
                                  if (id != null) {
                                    Navigator.of(context).push(
                                      AppPageRoute(page: MediaDetailScreen(mediaId: id)),
                                    );
                                  }
                                },
                              ).animateEntrance(index: index);
                            },
                            childCount: _mediaList.length,
                          ),
                        ),
                      ),
                      if (_isLoadingMore)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(context.appAccent),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 60),
                      ),
                    ],
                  ),
                ),
    );
  }
}
