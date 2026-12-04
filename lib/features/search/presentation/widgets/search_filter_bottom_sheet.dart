import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../data/search_repository.dart';

enum GenreFilterState { neutral, included, excluded }

class SearchFilterData {
  final Map<String, GenreFilterState> genres;
  final Map<String, GenreFilterState> tags;
  final List<String> formats;
  final List<String> statuses;
  final int? seasonYear;
  final String? season;
  final String sortBy;

  SearchFilterData({
    Map<String, GenreFilterState>? genres,
    Map<String, GenreFilterState>? tags,
    List<String>? formats,
    List<String>? statuses,
    this.seasonYear,
    this.season,
    this.sortBy = 'POPULARITY_DESC',
  })  : genres = genres ?? {},
        tags = tags ?? {},
        formats = formats ?? [],
        statuses = statuses ?? [];

  SearchFilterData copyWith({
    Map<String, GenreFilterState>? genres,
    Map<String, GenreFilterState>? tags,
    List<String>? formats,
    List<String>? statuses,
    int? seasonYear,
    bool clearSeasonYear = false,
    String? season,
    bool clearSeason = false,
    String? sortBy,
  }) {
    return SearchFilterData(
      genres: genres ?? this.genres,
      tags: tags ?? this.tags,
      formats: formats ?? this.formats,
      statuses: statuses ?? this.statuses,
      seasonYear: clearSeasonYear ? null : (seasonYear ?? this.seasonYear),
      season: clearSeason ? null : (season ?? this.season),
      sortBy: sortBy ?? this.sortBy,
    );
  }

  int activeFilterCountFor({required bool isAnime}) {
    int count = 0;
    count += genres.values.where((s) => s != GenreFilterState.neutral).length;
    count += tags.values.where((s) => s != GenreFilterState.neutral).length;
    count += formats.length;
    count += statuses.length;
    if (isAnime && seasonYear != null) count++;
    if (isAnime && season != null && season!.isNotEmpty) count++;
    if (sortBy != 'POPULARITY_DESC') count++;
    return count;
  }

  int get activeFilterCount => activeFilterCountFor(isAnime: true);

  List<String> get includedGenres => genres.entries
      .where((e) => e.value == GenreFilterState.included)
      .map((e) => e.key)
      .toList();

  List<String> get excludedGenres => genres.entries
      .where((e) => e.value == GenreFilterState.excluded)
      .map((e) => e.key)
      .toList();

  List<String> get includedTags => tags.entries
      .where((e) => e.value == GenreFilterState.included)
      .map((e) => e.key)
      .toList();

  List<String> get excludedTags => tags.entries
      .where((e) => e.value == GenreFilterState.excluded)
      .map((e) => e.key)
      .toList();
}

class SearchFilterBottomSheet extends StatefulWidget {
  final SearchFilterData initialFilter;
  final Function(SearchFilterData filter) onApply;
  final bool includeAdult;
  final bool isAnime;
  final List<Map<String, dynamic>>? availableTags;

  const SearchFilterBottomSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
    this.includeAdult = false,
    this.isAnime = true,
    this.availableTags,
  });

  @override
  State<SearchFilterBottomSheet> createState() => _SearchFilterBottomSheetState();
}

class _SearchFilterBottomSheetState extends State<SearchFilterBottomSheet> {
  late Map<String, GenreFilterState> _genres;
  late Map<String, GenreFilterState> _tags;
  late List<String> _formats;
  late List<String> _statuses;
  int? _seasonYear;
  String? _season;
  late String _sortBy;
  final TextEditingController _tagSearchController = TextEditingController();
  String _tagQuery = '';
  bool _showAllTags = false;

  static const List<String> _baseGenres = [
    'Action',
    'Adventure',
    'Comedy',
    'Drama',
    'Ecchi',
    'Fantasy',
    'Horror',
    'Mahou Shoujo',
    'Mecha',
    'Music',
    'Mystery',
    'Psychological',
    'Romance',
    'Sci-Fi',
    'Slice of Life',
    'Sports',
    'Supernatural',
    'Thriller',
  ];

  List<String> get _allGenres =>
      widget.includeAdult ? [..._baseGenres, 'Hentai'] : _baseGenres;

  List<String> get _allFormats => widget.isAnime
      ? const ['TV', 'MOVIE', 'OVA', 'ONA', 'SPECIAL']
      : const ['MANGA', 'NOVEL', 'ONE_SHOT'];
  final List<String> _allStatuses = ['RELEASING', 'FINISHED', 'NOT_YET_RELEASED', 'CANCELLED'];

  final Map<String, String> _sortOptions = {
    'POPULARITY_DESC': 'Most Popular',
    'SCORE_DESC': 'Highest Rated',
    'TRENDING_DESC': 'Trending Now',
    'START_DATE_DESC': 'Release Date (Newest)',
    'START_DATE': 'Release Date (Oldest)',
    'TITLE_ROMAJI': 'Title (A-Z)',
  };

  static const List<(String, String)> _seasonOptions = [
    ('WINTER', 'Winter'),
    ('SPRING', 'Spring'),
    ('SUMMER', 'Summer'),
    ('FALL', 'Fall'),
  ];

  List<int> get _yearOptions {
    final maxYear = DateTime.now().year + 1;
    final years = [for (int y = maxYear; y >= 1940; y--) y];
    if (_seasonYear != null && !years.contains(_seasonYear)) {
      years.add(_seasonYear!);
    }
    return years;
  }

  @override
  void initState() {
    super.initState();
    _genres = Map.from(widget.initialFilter.genres);
    _tags = Map.from(widget.initialFilter.tags);
    _formats = List.from(widget.initialFilter.formats);
    _statuses = List.from(widget.initialFilter.statuses);
    _seasonYear = widget.initialFilter.seasonYear;
    _season = widget.initialFilter.season;
    _sortBy = widget.initialFilter.sortBy;
  }

  @override
  void dispose() {
    _tagSearchController.dispose();
    super.dispose();
  }

  GenreFilterState _nextTriState(GenreFilterState current) {
    if (current == GenreFilterState.neutral) return GenreFilterState.included;
    if (current == GenreFilterState.included) return GenreFilterState.excluded;
    return GenreFilterState.neutral;
  }

  void _cycleGenre(String genre) {
    setState(() {
      final next = _nextTriState(_genres[genre] ?? GenreFilterState.neutral);
      if (next == GenreFilterState.neutral) {
        _genres.remove(genre);
      } else {
        _genres[genre] = next;
      }
    });
  }

  void _cycleTag(String tag) {
    setState(() {
      final next = _nextTriState(_tags[tag] ?? GenreFilterState.neutral);
      if (next == GenreFilterState.neutral) {
        _tags.remove(tag);
      } else {
        _tags[tag] = next;
      }
    });
  }

  List<String> _resolveVisibleTags() {
    final source = (widget.availableTags != null && widget.availableTags!.isNotEmpty)
        ? widget.availableTags!
        : SearchRepository.defaultMediaTags;
    final allNames = <String>[];
    final seen = <String>{};
    for (final raw in source) {
      final isAdult = raw['isAdult'] == true;
      if (!widget.includeAdult && isAdult) continue;
      final name = (raw['name'] as String?)?.trim() ?? '';
      if (name.isEmpty || !seen.add(name)) continue;
      allNames.add(name);
    }
    for (final selected in _tags.keys) {
      if (seen.add(selected)) {
        allNames.insert(0, selected);
      }
    }

    final q = _tagQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allNames
        : allNames.where((t) => t.toLowerCase().contains(q)).toList();

    // Always float selected tags first for quick toggling
    filtered.sort((a, b) {
      final aSel = _tags.containsKey(a) && _tags[a] != GenreFilterState.neutral ? 0 : 1;
      final bSel = _tags.containsKey(b) && _tags[b] != GenreFilterState.neutral ? 0 : 1;
      return aSel.compareTo(bSel);
    });

    if (q.isNotEmpty) {
      return filtered.length > 40 ? filtered.sublist(0, 40) : filtered;
    }
    if (_showAllTags) return filtered;
    return filtered.length > 24 ? filtered.sublist(0, 24) : filtered;
  }

  int _totalAvailableTagCount() {
    final source = (widget.availableTags != null && widget.availableTags!.isNotEmpty)
        ? widget.availableTags!
        : SearchRepository.defaultMediaTags;
    return source
        .where((t) =>
            (widget.includeAdult || t['isAdult'] != true) &&
            (t['name'] as String?)?.trim().isNotEmpty == true)
        .length;
  }

  Widget _buildTriStateChip({
    required String label,
    required GenreFilterState state,
    required VoidCallback onTap,
  }) {
    final accent = context.appAccent;
    Color bgColor = context.appCard;
    Color borderColor = context.appBorder;
    Color textColor = context.appTextSecondary;
    IconData? icon;

    if (state == GenreFilterState.included) {
      bgColor = accent.withValues(alpha: 0.2);
      borderColor = accent;
      textColor = accent;
      icon = Icons.check_rounded;
    } else if (state == GenreFilterState.excluded) {
      bgColor = AppColors.statusDropped.withValues(alpha: 0.2);
      borderColor = AppColors.statusDropped;
      textColor = AppColors.statusDropped;
      icon = Icons.close_rounded;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadius8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppSpacing.borderRadius8,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: textColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _reset() {
    setState(() {
      _genres.clear();
      _tags.clear();
      _tagSearchController.clear();
      _tagQuery = '';
      _showAllTags = false;
      _formats.clear();
      _statuses.clear();
      _seasonYear = null;
      _season = null;
      _sortBy = 'POPULARITY_DESC';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.r24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
          // Drag Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.appBorder,
              borderRadius: AppSpacing.borderRadiusFull,
            ),
          ),
          const SizedBox(height: 16),
          // Title Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Filter & Sort', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              TextButton(
                onPressed: _reset,
                child: const Text('Reset', style: TextStyle(color: AppColors.statusDropped, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const Divider(height: 16),

          // Scrollable Filter Sections
          Expanded(
            child: ListView(
              children: [
                // 1. Sort Option
                Text('Sort By', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: AppSpacing.borderRadius8,
                    border: Border.all(color: context.appBorder),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortBy,
                      dropdownColor: context.appSurface,
                      isExpanded: true,
                      items: _sortOptions.entries.map((e) {
                        return DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Year & Season (Anime only)
                if (widget.isAnime) ...[
                  Text('Year & Season', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: AppSpacing.borderRadius8,
                      border: Border.all(color: context.appBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int?>(
                        value: _seasonYear,
                        dropdownColor: context.appSurface,
                        isExpanded: true,
                        hint: const Text('Any Year', style: TextStyle(fontSize: 13)),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Any Year', style: TextStyle(fontSize: 13)),
                          ),
                          ..._yearOptions.map((y) {
                            return DropdownMenuItem<int?>(
                              value: y,
                              child: Text('$y', style: const TextStyle(fontSize: 13)),
                            );
                          }),
                        ],
                        onChanged: (val) => setState(() => _seasonYear = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _seasonOptions.map((entry) {
                      final code = entry.$1;
                      final label = entry.$2;
                      final isSelected = _season == code;
                      final accent = context.appAccent;
                      final fg = accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;
                      return ChoiceChip(
                        label: Text(label),
                        selected: isSelected,
                        selectedColor: accent,
                        labelStyle: TextStyle(
                          color: isSelected ? fg : context.appTextSecondary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        onSelected: (selected) {
                          setState(() => _season = selected ? code : null);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],

                // 3. Genres with 3-state chips (Neutral, Include, Exclude)
                Row(
                  children: [
                    Text('Genres', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                    const Spacer(),
                    Text(
                      'Tap: Include ✓ / Exclude ✕',
                      style: TextStyle(fontSize: 11, color: context.appTextMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _allGenres.map((genre) {
                    return _buildTriStateChip(
                      label: genre,
                      state: _genres[genre] ?? GenreFilterState.neutral,
                      onTap: () => _cycleGenre(genre),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // 4. Tags with inline search & 3-state chips (Neutral, Include, Exclude)
                Row(
                  children: [
                    Text('Tags', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                    const Spacer(),
                    Text(
                      'Tap: Include ✓ / Exclude ✕',
                      style: TextStyle(fontSize: 11, color: context.appTextMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: AppSpacing.borderRadius8,
                    border: Border.all(color: context.appBorder),
                  ),
                  child: TextField(
                    controller: _tagSearchController,
                    onChanged: (v) => setState(() => _tagQuery = v),
                    style: TextStyle(fontSize: 12.5, color: context.appTextPrimary),
                    decoration: InputDecoration(
                      hintText: 'Filter tags (e.g. Isekai, School, Yuri)...',
                      hintStyle: TextStyle(fontSize: 12, color: context.appTextMuted),
                      prefixIcon: Icon(Icons.tag_rounded, size: 16, color: context.appTextMuted),
                      suffixIcon: _tagQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.close_rounded, size: 15, color: context.appTextMuted),
                              onPressed: () {
                                _tagSearchController.clear();
                                setState(() => _tagQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final visibleTags = _resolveVisibleTags();
                    final totalTags = _totalAvailableTagCount();
                    if (visibleTags.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'No matching tags found.',
                          style: TextStyle(fontSize: 11.5, color: context.appTextMuted),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: visibleTags.map((tag) {
                            return _buildTriStateChip(
                              label: tag,
                              state: _tags[tag] ?? GenreFilterState.neutral,
                              onTap: () => _cycleTag(tag),
                            );
                          }).toList(),
                        ),
                        if (_tagQuery.trim().isEmpty && totalTags > 24)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => setState(() => _showAllTags = !_showAllTags),
                              icon: Icon(
                                _showAllTags ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                size: 16,
                                color: context.appAccent,
                              ),
                              label: Text(
                                _showAllTags ? 'Show fewer tags' : 'Show all tags ($totalTags)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.appAccent,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),

                // 3. Format Multi-select
                Text('Format', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allFormats.map((format) {
                    final isSelected = _formats.contains(format);
                    final accent = context.appAccent;
                    final fg = accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;
                    return FilterChip(
                      label: Text(format.replaceAll('_', ' ')),
                      selected: isSelected,
                      selectedColor: accent,
                      checkmarkColor: fg,
                      labelStyle: TextStyle(
                        color: isSelected ? fg : context.appTextSecondary,
                        fontSize: 12,
                      ),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _formats.add(format);
                          } else {
                            _formats.remove(format);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // 4. Status Multi-select
                Text('Airing Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.appTextSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allStatuses.map((status) {
                    final isSelected = _statuses.contains(status);
                    final accent = context.appAccent;
                    final fg = accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;
                    return FilterChip(
                      label: Text(status.replaceAll('_', ' ')),
                      selected: isSelected,
                      selectedColor: accent,
                      checkmarkColor: fg,
                      labelStyle: TextStyle(
                        color: isSelected ? fg : context.appTextSecondary,
                        fontSize: 12,
                      ),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _statuses.add(status);
                          } else {
                            _statuses.remove(status);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // Apply Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                widget.onApply(
                  SearchFilterData(
                    genres: _genres,
                    tags: _tags,
                    formats: _formats,
                    statuses: _statuses,
                    seasonYear: _seasonYear,
                    season: _season,
                    sortBy: _sortBy,
                  ),
                );
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appAccent,
                foregroundColor: context.appAccent.computeLuminance() > 0.55
                    ? Colors.black
                    : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadius12),
              ),
              child: const Text('Apply Filters', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    ),
    );
  }
}
