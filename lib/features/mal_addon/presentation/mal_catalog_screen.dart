import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/image/app_network_image.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_list/data/media_list_repository.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/mal_api_client.dart';
import '../data/mal_models.dart';
import '../data/mal_sync_mapper.dart';
import 'mal_addon_controller.dart';
import 'mal_media_detail_screen.dart';
import 'widgets/mal_entry_editor_sheet.dart';

/// Dedicated MyAnimeList library & catalog search screen (supports MAL-only
/// titles such as Gensou Mangekyou without polluting AniList primary lists).
class MalCatalogScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final int initialTab; // 0 = My MAL List, 1 = Search MAL
  final bool initialIsManga;

  const MalCatalogScreen({
    super.key,
    this.initialQuery,
    this.initialTab = 0,
    this.initialIsManga = false,
  });

  @override
  ConsumerState<MalCatalogScreen> createState() => _MalCatalogScreenState();
}

class _MalCatalogScreenState extends ConsumerState<MalCatalogScreen>
    with SingleTickerProviderStateMixin {
  static const Color _malBlue = Color(0xFF2E51A2);

  late TabController _tabController;
  late final TextEditingController _searchCtrl;
  Timer? _debounce;

  late bool _isManga;
  bool _isLoadingList = false;
  String? _listError;
  List<MalListEntry> _myMalList = const [];
  String _statusFilter = 'all';
  bool _malOnlyFilter = false;

  bool _isSearching = false;
  String? _searchError;
  List<MalListEntry> _searchResults = const [];
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    _isManga = widget.initialIsManga;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _searchCtrl = TextEditingController(text: widget.initialQuery ?? '');

    Future.microtask(() {
      if (!mounted) return;
      final connected = ref.read(malAddonControllerProvider).isConnected;
      if (connected) {
        _loadMyMalList();
      }
      if ((widget.initialQuery ?? '').trim().length >= 3) {
        _performSearch(widget.initialQuery!.trim());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Set<int> _collectAniListMalIds() {
    final asyncGroups = _isManga
        ? ref.watch(mangaListControllerProvider)
        : ref.watch(animeListControllerProvider);
    final groups = asyncGroups.valueOrNull ?? const [];
    final ids = <int>{};
    for (final group in groups) {
      final entries = (group['entries'] as List?) ?? const [];
      for (final raw in entries) {
        if (raw is Map) {
          final media = raw['media'];
          if (media is Map) {
            final malId = (media['idMal'] as num?)?.toInt();
            if (malId != null && malId > 0) ids.add(malId);
          }
        }
      }
    }
    return ids;
  }

  Future<void> _loadMyMalList() async {
    setState(() {
      _isLoadingList = true;
      _listError = null;
    });
    try {
      final items = await ref
          .read(malApiClientProvider)
          .fetchUserMediaList(isManga: _isManga);
      if (!mounted) return;
      setState(() {
        _myMalList = items;
        _isLoadingList = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _listError = '$e';
        _isLoadingList = false;
      });
    }
  }

  void _onSearchChanged(String raw) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(raw.trim());
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.length < 3) {
      setState(() {
        _searchResults = const [];
        _searchError = null;
        _isSearching = false;
      });
      return;
    }

    final seq = ++_searchSeq;
    setState(() {
      _isSearching = true;
      _searchError = null;
    });
    try {
      final results = await ref
          .read(malApiClientProvider)
          .searchCatalog(isManga: _isManga, query: query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _searchError = '$e';
        _isSearching = false;
      });
    }
  }

  Future<void> _quickIncrement(MalListEntry entry) async {
    if (!ref.read(malAddonControllerProvider).isConnected) return;
    final maxProg = entry.maxProgress;
    if (maxProg != null && maxProg > 0 && entry.progress >= maxProg) return;

    final nextProg = entry.progress + 1;
    final shouldComplete =
        maxProg != null && maxProg > 0 && nextProg >= maxProg && !entry.isRepeating;
    final nextStatus = shouldComplete
        ? 'completed'
        : (entry.listStatus == null ||
                entry.listStatus == 'plan_to_watch' ||
                entry.listStatus == 'plan_to_read'
            ? (entry.isManga ? 'reading' : 'watching')
            : entry.listStatus!);

    try {
      await ref.read(malApiClientProvider).updateMediaListStatus(
        isManga: entry.isManga,
        malId: entry.malId,
        fields: {
          'status': nextStatus,
          entry.isManga ? 'num_chapters_read' : 'num_watched_episodes': nextProg,
        },
      );
      if (!mounted) return;
      final updated = entry.copyWith(
        progress: nextProg,
        listStatus: nextStatus,
      );
      _applyLocalEntryChange(updated, deleted: false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Updated "${entry.title}" on MAL (+1 ${entry.isManga ? 'Ch' : 'Ep'})',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('MAL update failed: $e'),
            backgroundColor: AppColors.statusDropped,
          ),
        );
    }
  }

  Future<void> _openEditor(MalListEntry entry) async {
    if (!ref.read(malAddonControllerProvider).isConnected) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Connect your MyAnimeList account first to edit lists.'),
          ),
        );
      return;
    }

    final res = await showMalEntryEditorSheet(context, entry: entry);
    if (!mounted || res == null) return;
    if (res.deleted) {
      _applyLocalEntryChange(entry, deleted: true);
    } else if (res.savedEntry != null) {
      _applyLocalEntryChange(res.savedEntry!, deleted: false);
    }
  }

  void _applyLocalEntryChange(MalListEntry entry, {required bool deleted}) {
    setState(() {
      if (deleted) {
        _myMalList = _myMalList.where((e) => e.malId != entry.malId).toList();
        _searchResults = _searchResults
            .map(
              (e) => e.malId == entry.malId
                  ? e.copyWith(clearListStatus: true, progress: 0, score: 0)
                  : e,
            )
            .toList();
      } else {
        final idx = _myMalList.indexWhere((e) => e.malId == entry.malId);
        if (idx >= 0) {
          final next = List<MalListEntry>.from(_myMalList);
          next[idx] = entry;
          _myMalList = next;
        } else {
          _myMalList = [entry, ..._myMalList];
        }
        _searchResults = _searchResults
            .map((e) => e.malId == entry.malId ? entry : e)
            .toList();
      }
    });
  }

  Future<void> _openDetail(MalListEntry entry) async {
    final updated = await Navigator.of(context).push<MalListEntry?>(
      MaterialPageRoute(
        builder: (_) => MalMediaDetailScreen(
          malId: entry.malId,
          isManga: entry.isManga,
          previewEntry: entry,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    _applyLocalEntryChange(updated, deleted: !updated.isInList);
  }

  Future<void> _lookupAniList(MalListEntry entry) async {
    try {
      final resolved =
          await ref.read(mediaListRepositoryProvider).resolveMediaByMalIds(
                malIds: [entry.malId],
                type: entry.isManga ? 'MANGA' : 'ANIME',
              );
      if (!mounted) return;
      final media = resolved[entry.malId];
      final aniId = (media?['id'] as num?)?.toInt();
      if (aniId != null && aniId > 0) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MediaDetailScreen(mediaId: aniId),
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Not on AniList — tracked directly on MyAnimeList.'),
            ),
          );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('AniList lookup failed: $e')),
        );
    }
  }

  void _switchMediaType(bool isManga) {
    if (_isManga == isManga) return;
    setState(() {
      _isManga = isManga;
      _statusFilter = 'all';
      _myMalList = const [];
      _searchResults = const [];
    });
    if (ref.read(malAddonControllerProvider).isConnected) {
      _loadMyMalList();
    }
    if (_searchCtrl.text.trim().length >= 3) {
      _performSearch(_searchCtrl.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final malState = ref.watch(malAddonControllerProvider);
    final aniMalIds = _collectAniListMalIds();

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        title: Text(
          'MAL Library & Search',
          style: AppTypography.style(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.appTextPrimary,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: _malBlue,
          labelColor: context.appTextPrimary,
          unselectedLabelColor: context.appTextMuted,
          labelStyle: AppTypography.style(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
          tabs: const [
            Tab(text: 'My MAL List'),
            Tab(text: 'Search MAL'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.tv_rounded, size: 16),
                        label: Text('Anime'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.menu_book_rounded, size: 16),
                        label: Text('Manga'),
                      ),
                    ],
                    selected: {_isManga},
                    onSelectionChanged: (sel) => _switchMediaType(sel.first),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMyListTab(malState, aniMalIds),
                _buildSearchTab(aniMalIds),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyListTab(MalAddonState malState, Set<int> aniMalIds) {
    if (!malState.isConnected) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Connect your MyAnimeList account in Add-on Settings to browse and track your MAL library.',
            textAlign: TextAlign.center,
            style: AppTypography.style(
              fontSize: 13.5,
              color: context.appTextSecondary,
            ),
          ),
        ),
      );
    }

    if (_isLoadingList) {
      return const Center(child: CircularProgressIndicator(color: _malBlue));
    }

    if (_listError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Failed to load MAL list: $_listError',
                textAlign: TextAlign.center,
                style: AppTypography.style(
                  fontSize: 13,
                  color: context.appTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadMyMalList,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final statusFilters = _isManga
        ? const [
            (key: 'all', label: 'All'),
            (key: 'reading', label: 'Reading'),
            (key: 'completed', label: 'Completed'),
            (key: 'on_hold', label: 'On Hold'),
            (key: 'dropped', label: 'Dropped'),
            (key: 'plan_to_read', label: 'Plan to Read'),
          ]
        : const [
            (key: 'all', label: 'All'),
            (key: 'watching', label: 'Watching'),
            (key: 'completed', label: 'Completed'),
            (key: 'on_hold', label: 'On Hold'),
            (key: 'dropped', label: 'Dropped'),
            (key: 'plan_to_watch', label: 'Plan to Watch'),
          ];

    final filtered = _myMalList.where((e) {
      if (_statusFilter != 'all' && e.listStatus != _statusFilter) {
        return false;
      }
      if (_malOnlyFilter && aniMalIds.contains(e.malId)) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: [
              FilterChip(
                key: const ValueKey('mal_catalog_only_chip'),
                label: const Text('MAL-Only'),
                selected: _malOnlyFilter,
                selectedColor: _malBlue.withValues(alpha: 0.24),
                onSelected: (v) => setState(() => _malOnlyFilter = v),
              ),
              const SizedBox(width: 8),
              ...statusFilters.map((f) {
                final sel = _statusFilter == f.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.label),
                    selected: sel,
                    onSelected: (_) => setState(() => _statusFilter = f.key),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    _malOnlyFilter
                        ? 'No MAL-only entries found in this filter.'
                        : 'No entries in this MAL filter.',
                    style: AppTypography.style(
                      fontSize: 13,
                      color: context.appTextMuted,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadMyMalList,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      final isMalOnly = !aniMalIds.contains(item.malId);
                      return _MalMediaTile(
                        entry: item,
                        showMalOnlyBadge: isMalOnly,
                        onOpenDetail: () => _openDetail(item),
                        onEdit: () => _openEditor(item),
                        onQuickIncrement: (item.maxProgress == null ||
                                item.maxProgress == 0 ||
                                item.progress < item.maxProgress!)
                            ? () => _quickIncrement(item)
                            : null,
                        onLookupAniList: () => _lookupAniList(item),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSearchTab(Set<int> aniMalIds) {
    final trimmed = _searchCtrl.text.trim();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: context.appInputSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.appBorder),
            ),
            child: TextField(
              key: const ValueKey('mal_catalog_search_input'),
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (q) => _performSearch(q.trim()),
              style: TextStyle(fontSize: 13, color: context.appTextPrimary),
              decoration: InputDecoration(
                hintText: 'Search MAL (min 3 chars, e.g. Gensou Mangekyou)...',
                hintStyle: TextStyle(fontSize: 12.5, color: context.appTextMuted),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        Expanded(
          child: _isSearching
              ? const Center(child: CircularProgressIndicator(color: _malBlue))
              : _searchError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'MAL search failed: $_searchError',
                          textAlign: TextAlign.center,
                          style: AppTypography.style(
                            fontSize: 13,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ),
                    )
                  : trimmed.length < 3
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Type at least 3 characters to search MyAnimeList directly — ideal for titles missing from AniList.',
                              textAlign: TextAlign.center,
                              style: AppTypography.style(
                                fontSize: 13,
                                color: context.appTextMuted,
                              ),
                            ),
                          ),
                        )
                      : _searchResults.isEmpty
                          ? Center(
                              child: Text(
                                'No MyAnimeList results for "$trimmed".',
                                style: AppTypography.style(
                                  fontSize: 13,
                                  color: context.appTextMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _searchResults.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final item = _searchResults[i];
                                final inAniList =
                                    aniMalIds.contains(item.malId);
                                return _MalMediaTile(
                                  entry: item,
                                  showMalOnlyBadge: !inAniList,
                                  onOpenDetail: () => _openDetail(item),
                                  onEdit: () => _openEditor(item),
                                  onQuickIncrement: item.isInList &&
                                          (item.maxProgress == null ||
                                              item.maxProgress == 0 ||
                                              item.progress < item.maxProgress!)
                                      ? () => _quickIncrement(item)
                                      : null,
                                  onLookupAniList: () => _lookupAniList(item),
                                );
                              },
                            ),
        ),
      ],
    );
  }
}

class _MalMediaTile extends StatelessWidget {
  final MalListEntry entry;
  final bool showMalOnlyBadge;
  final VoidCallback onOpenDetail;
  final VoidCallback onEdit;
  final VoidCallback? onQuickIncrement;
  final VoidCallback onLookupAniList;

  const _MalMediaTile({
    required this.entry,
    required this.showMalOnlyBadge,
    required this.onOpenDetail,
    required this.onEdit,
    required this.onLookupAniList,
    this.onQuickIncrement,
  });

  static const Color _malBlue = Color(0xFF2E51A2);

  @override
  Widget build(BuildContext context) {
    final unit = entry.isManga ? 'Ch' : 'Ep';
    final total = entry.maxProgress;
    final statusLabel = entry.isInList
        ? MalSyncMapper.formatMalStatusLabel(
            entry.listStatus,
            isManga: entry.isManga,
            isRepeating: entry.isRepeating,
          )
        : 'Not in MAL List';

    return InkWell(
      onTap: onOpenDetail,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.appBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppNetworkImage(
              imageUrl: entry.pictureUrl,
              width: 58,
              height: 82,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (entry.mediaType != null)
                        _SmallTag(
                          text: entry.mediaType!.toUpperCase(),
                          color: context.appTextSecondary,
                        ),
                      if (entry.meanScore != null)
                        _SmallTag(
                          text: '★ ${entry.meanScore!.toStringAsFixed(2)}',
                          color: _malBlue,
                        ),
                      if (showMalOnlyBadge)
                        const _SmallTag(
                          text: 'MAL',
                          color: AppColors.statusRepeating,
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entry.isInList
                        ? '$statusLabel • $unit ${entry.progress}${total != null && total > 0 ? '/$total' : ''}${entry.score > 0 ? ' • ★ ${entry.score}' : ''}'
                        : '$statusLabel${total != null && total > 0 ? ' • $total $unit' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 11.5,
                      color: context.appTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      InkWell(
                        onTap: onEdit,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _malBlue.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            entry.isInList ? 'Edit MAL' : 'Add to MAL',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF7CA4FF),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: onLookupAniList,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.appInputSurface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Text(
                            'AniList',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (onQuickIncrement != null)
                        InkWell(
                          onTap: onQuickIncrement,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.appAccent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '+1 $unit',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: context.appAccent,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  final String text;
  final Color color;

  const _SmallTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
