import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/image/app_network_image.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media_list/data/media_list_repository.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../data/mal_api_client.dart';
import '../data/mal_models.dart';
import '../data/mal_sync_diff_engine.dart';
import '../data/mal_sync_mapper.dart';
import 'mal_addon_controller.dart';
import 'mal_media_detail_screen.dart';
import 'widgets/mal_entry_editor_sheet.dart';

enum _ConflictFilter { all, progressOrStatus, scoreOnly }

/// Bi-directional diff & manual Import/Export center between AniList and MAL.
class MalSyncCenterScreen extends ConsumerStatefulWidget {
  final bool initialIsManga;

  const MalSyncCenterScreen({super.key, this.initialIsManga = false});

  @override
  ConsumerState<MalSyncCenterScreen> createState() =>
      _MalSyncCenterScreenState();
}

class _MalSyncCenterScreenState extends ConsumerState<MalSyncCenterScreen>
    with SingleTickerProviderStateMixin {
  static const Color _malBlue = Color(0xFF2E51A2);
  static const int _batchSize = 25;

  late TabController _tabController;
  final TextEditingController _filterCtrl = TextEditingController();
  late bool _isManga;

  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  MalSyncDiffReport _report = const MalSyncDiffReport();
  final Set<int> _busyMalIds = {};
  final Map<int, String> _itemErrors = {};

  String _searchQuery = '';
  _ConflictFilter _conflictFilter = _ConflictFilter.all;

  bool _isBulkRunning = false;
  bool _cancelBulk = false;
  int _bulkDone = 0;
  int _bulkTotal = 0;
  int _bulkSucceeded = 0;
  int _bulkFailed = 0;
  String? _lastBulkError;
  String? _bulkStatusNote;

  @override
  void initState() {
    super.initState();
    _isManga = widget.initialIsManga;
    _tabController = TabController(length: 4, vsync: this);
    Future.microtask(() => _loadDiff(forceRefresh: false));
  }

  @override
  void dispose() {
    _cancelBulk = true;
    _tabController.dispose();
    _filterCtrl.dispose();
    super.dispose();
  }

  String get _scoreFormat {
    final auth = ref.read(authControllerProvider);
    return auth is Authenticated ? auth.user.scoreFormat : 'POINT_100';
  }

  Future<void> _loadDiff({bool forceRefresh = true}) async {
    setState(() {
      _isLoading = !_hasLoadedOnce;
      _errorMessage = null;
    });
    try {
      final auth = ref.read(authControllerProvider);
      if (auth is! Authenticated) {
        throw StateError('Sign in to AniList to compare lists');
      }

      final mediaRepo = ref.read(mediaListRepositoryProvider);
      final malClient = ref.read(malApiClientProvider);
      final type = _isManga ? 'MANGA' : 'ANIME';

      // Reuse already-hydrated AniList controller lists on initial open to avoid
      // redundant heavy GraphQL payloads on large libraries.
      List<Map<String, dynamic>>? aniGroups;
      if (!forceRefresh) {
        aniGroups = _isManga
            ? ref.read(mangaListControllerProvider).valueOrNull
            : ref.read(animeListControllerProvider).valueOrNull;
      }

      final aniFuture = aniGroups != null && aniGroups.isNotEmpty
          ? Future.value(aniGroups)
          : mediaRepo.fetchUserMediaLists(userId: auth.user.id, type: type);
      final malFuture = malClient.fetchUserMediaList(isManga: _isManga);

      final fetched = await Future.wait([aniFuture, malFuture]);
      final resolvedAniGroups = fetched[0] as List<Map<String, dynamic>>;
      final malEntries = fetched[1] as List<MalListEntry>;

      final initial = MalSyncDiffEngine.compute(
        anilistGroups: resolvedAniGroups,
        malEntries: malEntries,
        isManga: _isManga,
        scoreFormat: _scoreFormat,
        compareScores: ref.read(malAddonControllerProvider).syncScoresEnabled,
      );

      final malOnlyIds =
          initial.malOnlyExclusive.map((item) => item.malId).toList();
      Map<int, Map<String, dynamic>> resolved = const {};
      if (malOnlyIds.isNotEmpty) {
        resolved = await mediaRepo.resolveMediaByMalIds(
          malIds: malOnlyIds,
          type: type,
        );
      }

      final finalReport = MalSyncDiffEngine.compute(
        anilistGroups: resolvedAniGroups,
        malEntries: malEntries,
        isManga: _isManga,
        scoreFormat: _scoreFormat,
        compareScores: ref.read(malAddonControllerProvider).syncScoresEnabled,
        resolvedAniListByMalId: resolved,
      );

      if (!mounted) return;
      setState(() {
        _report = finalReport;
        _hasLoadedOnce = true;
        _isLoading = false;
        _itemErrors.clear();
      });
    } catch (e) {
      if (!mounted) return;
      final readable = MalApiClient.formatError(e);
      if (_hasLoadedOnce) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text('Refresh failed: $readable'),
              backgroundColor: AppColors.statusDropped,
            ),
          );
      } else {
        setState(() {
          _errorMessage = readable;
          _isLoading = false;
        });
      }
    }
  }

  void _refreshAniListController() {
    if (_isManga) {
      unawaited(ref.read(mangaListControllerProvider.notifier).loadLists());
    } else {
      unawaited(ref.read(animeListControllerProvider.notifier).loadLists());
    }
  }

  void _markItemSyncedInMemory(MalSyncDiffItem item) {
    setState(() {
      _itemErrors.remove(item.malId);
      _report = MalSyncDiffReport(
        conflicts: item.kind == MalDiffKind.conflict
            ? _report.conflicts.where((e) => e.malId != item.malId).toList()
            : _report.conflicts,
        anilistOnly: item.kind == MalDiffKind.anilistOnly
            ? _report.anilistOnly.where((e) => e.malId != item.malId).toList()
            : _report.anilistOnly,
        malOnlyImportable: item.kind == MalDiffKind.malOnlyImportable
            ? _report.malOnlyImportable
                .where((e) => e.malId != item.malId)
                .toList()
            : _report.malOnlyImportable,
        malOnlyExclusive: _report.malOnlyExclusive,
        inSyncCount: _report.inSyncCount + 1,
        skippedNoMalIdCount: _report.skippedNoMalIdCount,
      );
    });
  }

  Future<void> _pushAniListToMal(
    MalSyncDiffItem item, {
    bool updateInMemory = true,
  }) async {
    final ani = item.anilistEntry;
    if (ani == null) return;
    setState(() {
      _busyMalIds.add(item.malId);
      _itemErrors.remove(item.malId);
    });
    try {
      final syncScores = ref.read(malAddonControllerProvider).syncScoresEnabled;
      final rawScore = (ani['score'] as num?)?.toDouble();
      final malScore = syncScores && rawScore != null
          ? MalSyncMapper.convertAniListScoreToMal(
              rawScore,
              scoreFormat: _scoreFormat,
            )
          : null;
      final fields = MalSyncMapper.buildMalPatchBody(
        isManga: item.isManga,
        status: ani['status'] as String?,
        progress: (ani['progress'] as num?)?.toInt(),
        progressVolumes: (ani['progressVolumes'] as num?)?.toInt(),
        malScore: malScore,
        repeat: (ani['repeat'] as num?)?.toInt(),
        startedAt: ani['startedAt'] is Map
            ? Map<String, dynamic>.from(ani['startedAt'] as Map)
            : null,
        completedAt: ani['completedAt'] is Map
            ? Map<String, dynamic>.from(ani['completedAt'] as Map)
            : null,
        notes: ani['notes'] as String?,
      );

      await ref.read(malApiClientProvider).updateMediaListStatus(
            isManga: item.isManga,
            malId: item.malId,
            fields: fields,
          );
      if (mounted && updateInMemory) {
        _markItemSyncedInMemory(item);
      }
    } catch (e) {
      final err = MalApiClient.formatError(e);
      if (mounted) {
        setState(() => _itemErrors[item.malId] = err);
        if (updateInMemory) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text('Failed "${item.title}": $err'),
                backgroundColor: AppColors.statusDropped,
              ),
            );
        }
      }
      if (!updateInMemory) rethrow;
    } finally {
      if (mounted) setState(() => _busyMalIds.remove(item.malId));
    }
  }

  Future<void> _pullMalToAniList(
    MalSyncDiffItem item, {
    bool updateInMemory = true,
  }) async {
    final mediaId = item.anilistMediaId;
    final mal = item.malEntry;
    if (mediaId == null || mediaId <= 0 || mal == null) return;
    setState(() {
      _busyMalIds.add(item.malId);
      _itemErrors.remove(item.malId);
    });
    try {
      final aniId = (item.anilistEntry?['id'] as num?)?.toInt();
      final syncScores = ref.read(malAddonControllerProvider).syncScoresEnabled;
      final mappedScore = syncScores
          ? MalSyncMapper.convertMalScoreToAniList(
              mal.score,
              scoreFormat: _scoreFormat,
            )
          : null;
      final mappedStatus = MalSyncMapper.mapMalStatusToAniList(
        mal.listStatus,
        isRepeating: mal.isRepeating,
      );
      final startedAt = MalSyncMapper.parseMalDateToFuzzy(mal.startDate);
      final completedAt = MalSyncMapper.parseMalDateToFuzzy(mal.finishDate);

      await ref.read(mediaListRepositoryProvider).saveMediaListEntry(
            id: aniId,
            mediaId: mediaId,
            status: mappedStatus,
            progress: mal.progress,
            progressVolumes: item.isManga ? mal.progressVolumes : null,
            score: mappedScore,
            repeat: mal.repeat,
            startedAt: startedAt,
            completedAt: completedAt,
          );
      if (mounted && updateInMemory) {
        _markItemSyncedInMemory(item);
        _refreshAniListController();
      }
    } catch (e) {
      final err = MalApiClient.formatError(e);
      if (mounted) {
        setState(() => _itemErrors[item.malId] = err);
        if (updateInMemory) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text('Failed "${item.title}": $err'),
                backgroundColor: AppColors.statusDropped,
              ),
            );
        }
      }
      if (!updateInMemory) rethrow;
    } finally {
      if (mounted) setState(() => _busyMalIds.remove(item.malId));
    }
  }

  Future<void> _runBulk({
    required List<MalSyncDiffItem> items,
    required Future<void> Function(MalSyncDiffItem item) worker,
    required Duration throttle,
    required bool refreshAniList,
  }) async {
    if (_isBulkRunning || items.isEmpty) return;
    final snapshot = List<MalSyncDiffItem>.from(items);
    setState(() {
      _isBulkRunning = true;
      _cancelBulk = false;
      _bulkDone = 0;
      _bulkTotal = snapshot.length;
      _bulkSucceeded = 0;
      _bulkFailed = 0;
      _lastBulkError = null;
      _bulkStatusNote = null;
    });

    int consecutiveFailures = 0;

    for (final item in snapshot) {
      if (!mounted || _cancelBulk) break;

      var itemSucceeded = false;
      try {
        await worker(item);
        itemSucceeded = true;
      } catch (e) {
        if (MalApiClient.isRateLimitError(e) && !_cancelBulk && mounted) {
          setState(
            () => _bulkStatusNote = 'MAL rate-limit cooldown (20s)...',
          );
          await Future.delayed(const Duration(seconds: 20));
          if (!mounted || _cancelBulk) break;
          setState(() => _bulkStatusNote = null);
          try {
            await worker(item);
            itemSucceeded = true;
          } catch (e2) {
            if (mounted) {
              final err = MalApiClient.formatError(e2);
              _bulkFailed++;
              consecutiveFailures++;
              _lastBulkError = err;
              _itemErrors[item.malId] = err;
            }
          }
        } else if (mounted) {
          final err = MalApiClient.formatError(e);
          _bulkFailed++;
          consecutiveFailures++;
          _lastBulkError = err;
          _itemErrors[item.malId] = err;
        }
      }

      if (!mounted) return;
      if (itemSucceeded) {
        _markItemSyncedInMemory(item);
        _bulkSucceeded++;
        consecutiveFailures = 0;
      }

      setState(() {
        _bulkDone++;
        _bulkStatusNote = null;
      });

      if (consecutiveFailures >= 5) {
        _lastBulkError =
            'Paused after 5 consecutive errors — ${_lastBulkError ?? ''}';
        break;
      }

      if (!_cancelBulk && _bulkDone < snapshot.length) {
        if (snapshot.length > 50 && _bulkSucceeded > 0 && _bulkSucceeded % 50 == 0) {
          setState(() => _bulkStatusNote = 'Pacing pause (5s)...');
          await Future.delayed(const Duration(seconds: 5));
          if (mounted) setState(() => _bulkStatusNote = null);
        } else {
          await Future.delayed(throttle);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _isBulkRunning = false;
      _bulkStatusNote = null;
    });
    if (refreshAniList && _bulkSucceeded > 0) {
      _refreshAniListController();
    }
    final errNote =
        _lastBulkError != null && _bulkFailed > 0 ? ' • $_lastBulkError' : '';
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Batch finished: $_bulkSucceeded synced, $_bulkFailed failed$errNote',
          ),
        ),
      );
  }

  Future<void> _quickIncrementMalOnly(MalListEntry mal) async {
    setState(() => _busyMalIds.add(mal.malId));
    try {
      final nextProg = mal.progress + 1;
      await ref.read(malApiClientProvider).updateMediaListStatus(
        isManga: mal.isManga,
        malId: mal.malId,
        fields: {
          'status': mal.listStatus ?? (mal.isManga ? 'reading' : 'watching'),
          mal.isManga ? 'num_chapters_read' : 'num_watched_episodes': nextProg,
        },
      );
      if (!mounted) return;
      setState(() {
        _report = MalSyncDiffReport(
          conflicts: _report.conflicts,
          anilistOnly: _report.anilistOnly,
          malOnlyImportable: _report.malOnlyImportable,
          malOnlyExclusive: _report.malOnlyExclusive.map((item) {
            if (item.malId != mal.malId) return item;
            return MalSyncDiffItem(
              kind: item.kind,
              malId: item.malId,
              isManga: item.isManga,
              title: item.title,
              coverUrl: item.coverUrl,
              malEntry: mal.copyWith(progress: nextProg),
            );
          }).toList(),
          inSyncCount: _report.inSyncCount,
          skippedNoMalIdCount: _report.skippedNoMalIdCount,
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(MalApiClient.formatError(e)),
              backgroundColor: AppColors.statusDropped,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busyMalIds.remove(mal.malId));
    }
  }

  List<MalSyncDiffItem> _applyTitleFilter(List<MalSyncDiffItem> items) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((it) => it.title.toLowerCase().contains(q)).toList();
  }

  bool _isScoreOnlyConflict(MalSyncDiffItem item) {
    return item.diffReasons.isNotEmpty &&
        item.diffReasons.every((r) => r.startsWith('Score:'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        title: Text(
          'MAL Sync Center',
          style: AppTypography.style(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.appTextPrimary,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading || _isBulkRunning
                ? null
                : () => _loadDiff(forceRefresh: true),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Force Refresh Diff',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: _malBlue,
          labelColor: context.appTextPrimary,
          unselectedLabelColor: context.appTextMuted,
          labelStyle: AppTypography.style(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
          tabs: [
            Tab(text: 'Conflicts (${_report.conflicts.length})'),
            Tab(text: 'Export → MAL (${_report.anilistOnly.length})'),
            Tab(text: 'Import ← MAL (${_report.malOnlyImportable.length})'),
            Tab(text: 'MAL-Only (${_report.malOnlyExclusive.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                        onSelectionChanged: _isBulkRunning
                            ? null
                            : (sel) {
                                setState(() {
                                  _isManga = sel.first;
                                  _hasLoadedOnce = false;
                                });
                                _loadDiff(forceRefresh: false);
                              },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: context.appInputSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: TextField(
                    key: const ValueKey('mal_sync_search_input'),
                    controller: _filterCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style:
                        TextStyle(fontSize: 12.5, color: context.appTextPrimary),
                    decoration: InputDecoration(
                      hintText: 'Filter titles in diff...',
                      hintStyle:
                          TextStyle(fontSize: 12, color: context.appTextMuted),
                      prefixIcon: const Icon(Icons.search_rounded, size: 17),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 15),
                              onPressed: () {
                                _filterCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _SummaryChip(
                      label: 'In Sync: ${_report.inSyncCount}',
                      color: AppColors.scoreHigh,
                    ),
                    _SummaryChip(
                      label: 'Conflicts: ${_report.conflicts.length}',
                      color: AppColors.scoreMedium,
                    ),
                    _SummaryChip(
                      label: 'Export: ${_report.anilistOnly.length}',
                      color: _malBlue,
                    ),
                    _SummaryChip(
                      label: 'Import: ${_report.malOnlyImportable.length}',
                      color: context.appAccent,
                    ),
                    _SummaryChip(
                      label: 'MAL-Only: ${_report.malOnlyExclusive.length}',
                      color: AppColors.statusRepeating,
                    ),
                  ],
                ),
                if (_report.skippedNoMalIdCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${_report.skippedNoMalIdCount} AniList entries have no MAL ID and are skipped safely.',
                    style: AppTypography.style(
                      fontSize: 11,
                      color: context.appTextMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_isBulkRunning)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _malBlue.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _malBlue.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _malBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_bulkDone / $_bulkTotal • Synced $_bulkSucceeded • Failed $_bulkFailed',
                          style: AppTypography.style(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.appTextPrimary,
                          ),
                        ),
                        if (_bulkStatusNote != null)
                          Text(
                            _bulkStatusNote!,
                            style: AppTypography.style(
                              fontSize: 11,
                              color: context.appAccent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _cancelBulk = true),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: _malBlue))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Failed to build sync diff:\n$_errorMessage',
                                textAlign: TextAlign.center,
                                style: AppTypography.style(
                                  fontSize: 13,
                                  color: context.appTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () => _loadDiff(forceRefresh: true),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildConflictsTab(),
                          _buildExportTab(),
                          _buildImportTab(),
                          _buildMalOnlyTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildConflictsTab() {
    var items = _applyTitleFilter(_report.conflicts);
    if (_conflictFilter == _ConflictFilter.scoreOnly) {
      items = items.where(_isScoreOnlyConflict).toList();
    } else if (_conflictFilter == _ConflictFilter.progressOrStatus) {
      items = items.where((it) => !_isScoreOnlyConflict(it)).toList();
    }

    final batch = items.take(_batchSize).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _conflictFilter == _ConflictFilter.all,
              onSelected: (_) =>
                  setState(() => _conflictFilter = _ConflictFilter.all),
            ),
            ChoiceChip(
              label: const Text('Progress / Status'),
              selected: _conflictFilter == _ConflictFilter.progressOrStatus,
              onSelected: (_) => setState(
                () => _conflictFilter = _ConflictFilter.progressOrStatus,
              ),
            ),
            ChoiceChip(
              label: const Text('Score Only'),
              selected: _conflictFilter == _ConflictFilter.scoreOnly,
              onSelected: (_) =>
                  setState(() => _conflictFilter = _ConflictFilter.scoreOnly),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: _EmptyTabMessage(
              text: 'All matched titles in this filter are in sync!',
            ),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (items.length > _batchSize)
                OutlinedButton.icon(
                  onPressed: _isBulkRunning
                      ? null
                      : () => _runBulk(
                            items: batch,
                            worker: (it) =>
                                _pushAniListToMal(it, updateInMemory: false),
                            throttle: const Duration(milliseconds: 1100),
                            refreshAniList: false,
                          ),
                  icon: const Icon(Icons.upload_rounded, size: 15),
                  label: Text('Push $_batchSize → MAL'),
                ),
              ElevatedButton.icon(
                onPressed: _isBulkRunning
                    ? null
                    : () => _runBulk(
                          items: items,
                          worker: (it) =>
                              _pushAniListToMal(it, updateInMemory: false),
                          throttle: const Duration(milliseconds: 1100),
                          refreshAniList: false,
                        ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _malBlue,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: Text('Push All (${items.length}) → MAL'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map((item) {
            final busy = _busyMalIds.contains(item.malId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DiffCard(
                item: item,
                subtitle: item.diffReasons.join(' • '),
                errorText: _itemErrors[item.malId],
                actions: [
                  OutlinedButton(
                    onPressed: busy || _isBulkRunning
                        ? null
                        : () => _pullMalToAniList(item),
                    child: const Text('Pull ← MAL'),
                  ),
                  ElevatedButton(
                    onPressed: busy || _isBulkRunning
                        ? null
                        : () => _pushAniListToMal(item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _malBlue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Push → MAL'),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildExportTab() {
    final items = _applyTitleFilter(_report.anilistOnly);
    if (items.isEmpty) {
      return const _EmptyTabMessage(
        text: 'No AniList-only titles waiting to be exported to MAL.',
      );
    }
    final batch = items.take(_batchSize).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (items.length > _batchSize)
              OutlinedButton.icon(
                onPressed: _isBulkRunning
                    ? null
                    : () => _runBulk(
                          items: batch,
                          worker: (it) =>
                              _pushAniListToMal(it, updateInMemory: false),
                          throttle: const Duration(milliseconds: 1100),
                          refreshAniList: false,
                        ),
                icon: const Icon(Icons.upload_rounded, size: 15),
                label: Text('Export $_batchSize → MAL'),
              ),
            ElevatedButton.icon(
              onPressed: _isBulkRunning
                  ? null
                  : () => _runBulk(
                        items: items,
                        worker: (it) =>
                            _pushAniListToMal(it, updateInMemory: false),
                        throttle: const Duration(milliseconds: 1100),
                        refreshAniList: false,
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _malBlue,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.upload_rounded, size: 16),
              label: Text('Export All (${items.length}) → MAL'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...items.map((item) {
          final busy = _busyMalIds.contains(item.malId);
          final ani = item.anilistEntry;
          final prog = (ani?['progress'] as num?)?.toInt() ?? 0;
          final st = (ani?['status'] as String?) ?? '';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DiffCard(
              item: item,
              subtitle: 'AniList: $st • ${item.isManga ? 'Ch' : 'Ep'} $prog',
              errorText: _itemErrors[item.malId],
              actions: [
                ElevatedButton(
                  onPressed: busy || _isBulkRunning
                      ? null
                      : () => _pushAniListToMal(item),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _malBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Export → MAL'),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildImportTab() {
    final items = _applyTitleFilter(_report.malOnlyImportable);
    if (items.isEmpty) {
      return const _EmptyTabMessage(
        text: 'No MAL entries ready to import into AniList.',
      );
    }
    final batch = items.take(_batchSize).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (items.length > _batchSize)
              OutlinedButton.icon(
                onPressed: _isBulkRunning
                    ? null
                    : () => _runBulk(
                          items: batch,
                          worker: (it) =>
                              _pullMalToAniList(it, updateInMemory: false),
                          throttle: const Duration(milliseconds: 800),
                          refreshAniList: true,
                        ),
                icon: const Icon(Icons.download_rounded, size: 15),
                label: Text('Import $_batchSize ← MAL'),
              ),
            ElevatedButton.icon(
              onPressed: _isBulkRunning
                  ? null
                  : () => _runBulk(
                        items: items,
                        worker: (it) =>
                            _pullMalToAniList(it, updateInMemory: false),
                        throttle: const Duration(milliseconds: 800),
                        refreshAniList: true,
                      ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Import All (${items.length}) ← MAL'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...items.map((item) {
          final busy = _busyMalIds.contains(item.malId);
          final mal = item.malEntry;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DiffCard(
              item: item,
              subtitle:
                  'MAL: ${MalSyncMapper.formatMalStatusLabel(mal?.listStatus, isManga: item.isManga, isRepeating: mal?.isRepeating == true)} • ${item.isManga ? 'Ch' : 'Ep'} ${mal?.progress ?? 0}',
              errorText: _itemErrors[item.malId],
              actions: [
                ElevatedButton(
                  onPressed: busy || _isBulkRunning
                      ? null
                      : () => _pullMalToAniList(item),
                  child: const Text('Import ← MAL'),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMalOnlyTab() {
    final items = _applyTitleFilter(_report.malOnlyExclusive);
    if (items.isEmpty) {
      return const _EmptyTabMessage(
        text:
            'No MAL-exclusive titles found (titles absent from AniList like Gensou Mangekyou appear here).',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final item = items[i];
        final mal = item.malEntry;
        final busy = _busyMalIds.contains(item.malId);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MalMediaDetailScreen(
                malId: item.malId,
                isManga: item.isManga,
                previewEntry: mal,
              ),
            ),
          ),
          child: _DiffCard(
            item: item,
            subtitle: mal != null
                ? 'Not on AniList • ${MalSyncMapper.formatMalStatusLabel(mal.listStatus, isManga: item.isManga, isRepeating: mal.isRepeating)} • ${item.isManga ? 'Ch' : 'Ep'} ${mal.progress}'
                : 'Not on AniList',
            errorText: _itemErrors[item.malId],
            actions: [
              if (mal != null)
                OutlinedButton(
                  onPressed: busy || _isBulkRunning
                      ? null
                      : () => _quickIncrementMalOnly(mal),
                  child: Text('+1 ${item.isManga ? 'Ch' : 'Ep'}'),
                ),
              if (mal != null)
                ElevatedButton(
                  onPressed: busy || _isBulkRunning
                      ? null
                      : () async {
                          final res = await showMalEntryEditorSheet(
                            context,
                            entry: mal,
                          );
                          if (res != null && mounted) {
                            await _loadDiff(forceRefresh: true);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _malBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Edit MAL'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final Color color;

  const _SummaryChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _DiffCard extends StatelessWidget {
  final MalSyncDiffItem item;
  final String subtitle;
  final String? errorText;
  final List<Widget> actions;

  const _DiffCard({
    required this.item,
    required this.subtitle,
    required this.actions,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            imageUrl: item.coverUrl,
            width: 52,
            height: 74,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    fontSize: 11.5,
                    color: context.appTextSecondary,
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    errorText!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.statusDropped,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: actions,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTabMessage extends StatelessWidget {
  final String text;

  const _EmptyTabMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTypography.style(
            fontSize: 13,
            color: context.appTextMuted,
          ),
        ),
      ),
    );
  }
}
