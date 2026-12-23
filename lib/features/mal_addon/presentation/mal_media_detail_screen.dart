import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/clipboard_util.dart';
import '../../../core/utils/media_status_util.dart';
import '../../../core/utils/text_util.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/widgets/copyable_text_row.dart';
import '../../media_detail/data/media_detail_repository.dart';
import '../../media_detail/presentation/media_detail_screen.dart';
import '../../media_detail/presentation/widgets/media_theme_songs_card.dart';
import '../../media_list/data/media_list_repository.dart';
import '../data/mal_api_client.dart';
import '../data/mal_models.dart';
import '../data/mal_sync_mapper.dart';
import 'mal_addon_controller.dart';
import 'widgets/mal_entry_editor_sheet.dart';

/// Full detail screen for MyAnimeList anime/manga entries (ideal for MAL-only
/// titles such as Gensou Mangekyou).
class MalMediaDetailScreen extends ConsumerStatefulWidget {
  final int malId;
  final bool isManga;
  final MalListEntry? previewEntry;

  const MalMediaDetailScreen({
    super.key,
    required this.malId,
    required this.isManga,
    this.previewEntry,
  });

  @override
  ConsumerState<MalMediaDetailScreen> createState() =>
      _MalMediaDetailScreenState();
}

class _MalMediaDetailScreenState extends ConsumerState<MalMediaDetailScreen> {
  static const Color _malBlue = Color(0xFF2E51A2);
  static const Color _malBlueLight = Color(0xFF8DB2FF);

  bool _isLoading = true;
  String? _errorMessage;
  MalMediaDetail? _detail;

  bool _isLoadingThemes = false;
  Map<String, List<Map<String, dynamic>>> _themes = const {};

  bool _isSynopsisExpanded = false;
  bool _isQuickUpdating = false;
  bool _hasEditedEntry = false;
  final ScrollController _scrollController = ScrollController();
  bool _isAppBarCollapsed = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(_loadDetail);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final collapsed = _scrollController.hasClients && _scrollController.offset > 170;
    if (collapsed != _isAppBarCollapsed && mounted) {
      setState(() => _isAppBarCollapsed = collapsed);
    }
  }

  Color _statusButtonColor(BuildContext context, MalListEntry entry) {
    if (!entry.isInList) return context.appAccent;
    if (entry.isRepeating) return AppColors.statusRepeating;
    return MediaStatusUtil.statusColor(entry.listStatus, fallback: context.appAccent);
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final detail = await ref.read(malApiClientProvider).fetchMediaDetail(
            isManga: widget.isManga,
            malId: widget.malId,
          );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isLoading = false;
      });
      if (!widget.isManga) {
        _loadThemes(detail.title);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = MalApiClient.formatError(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _loadThemes(String title) async {
    setState(() => _isLoadingThemes = true);
    try {
      final themes =
          await ref.read(mediaDetailRepositoryProvider).fetchMediaThemes(
                anilistId: 0,
                malId: widget.malId,
                queryTitle: title,
              );
      if (!mounted) return;
      setState(() {
        _themes = themes;
        _isLoadingThemes = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingThemes = false);
    }
  }

  Future<void> _openEditor() async {
    final detail = _detail;
    if (detail == null) return;
    final res = await showMalEntryEditorSheet(
      context,
      entry: detail.listEntry,
    );
    if (!mounted || res == null) return;
    if (res.deleted) {
      setState(() {
        _hasEditedEntry = true;
        _detail = detail.copyWith(
          listEntry: detail.listEntry.copyWith(
            clearListStatus: true,
            progress: 0,
            progressVolumes: 0,
            score: 0,
            isRepeating: false,
            repeat: 0,
          ),
        );
      });
    } else if (res.savedEntry != null) {
      setState(() {
        _hasEditedEntry = true;
        _detail = detail.copyWith(listEntry: res.savedEntry);
      });
    }
  }

  Future<void> _quickIncrement() async {
    final detail = _detail;
    if (detail == null || _isQuickUpdating) return;
    final entry = detail.listEntry;
    final maxProg = entry.maxProgress;
    if (maxProg != null && maxProg > 0 && entry.progress >= maxProg) return;

    HapticFeedback.lightImpact();
    setState(() => _isQuickUpdating = true);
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
      setState(() {
        _hasEditedEntry = true;
        _detail = detail.copyWith(
          listEntry: entry.copyWith(progress: nextProg, listStatus: nextStatus),
        );
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '+1 ${entry.isManga ? 'Ch' : 'Ep'} ($nextProg) saved to MAL',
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
            content: Text(MalApiClient.formatError(e)),
            backgroundColor: AppColors.statusDropped,
          ),
        );
    } finally {
      if (mounted) setState(() => _isQuickUpdating = false);
    }
  }

  Future<void> _lookupAniList() async {
    try {
      final resolved =
          await ref.read(mediaListRepositoryProvider).resolveMediaByMalIds(
                malIds: [widget.malId],
                type: widget.isManga ? 'MANGA' : 'ANIME',
              );
      if (!mounted) return;
      final aniId = (resolved[widget.malId]?['id'] as num?)?.toInt();
      if (aniId != null && aniId > 0) {
        Navigator.of(context).push(
          AppPageRoute(page: MediaDetailScreen(mediaId: aniId)),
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
        ..showSnackBar(SnackBar(content: Text('AniList lookup failed: $e')));
    }
  }

  Future<void> _openExternalMal() async {
    HapticFeedback.lightImpact();
    final url = _detail?.malWebUrl ??
        'https://myanimelist.net/${widget.isManga ? 'manga' : 'anime'}/${widget.malId}';
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  String _formatMembers(int? count) => TextUtil.formatCompactCount(count);

  String _formatRawEnum(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    return raw
        .trim()
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  String _formatDuration(int? sec) {
    if (sec == null || sec <= 0) return '-';
    final mins = (sec / 60).round();
    return '$mins min / ep';
  }

  void _popWithResult() {
    Navigator.of(context).pop(_hasEditedEntry ? _detail?.listEntry : null);
  }

  @override
  Widget build(BuildContext context) {
    final malState = ref.watch(malAddonControllerProvider);
    final isDark = context.isDark;
    final malFg = isDark ? _malBlueLight : _malBlue;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          backgroundColor: context.appBackground,
          title: Text(widget.previewEntry?.title ?? 'MyAnimeList Detail'),
        ),
        body: Center(
          child: CircularProgressIndicator(color: context.appAccent),
        ),
      );
    }

    if (_errorMessage != null || _detail == null) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          backgroundColor: context.appBackground,
          title: const Text('MyAnimeList Detail'),
        ),
        body: ErrorView(
          message: _errorMessage ?? 'Failed to load MAL entry details.',
          onRetry: _loadDetail,
        ),
      );
    }

    final detail = _detail!;
    final entry = detail.listEntry;
    final maxProg = entry.maxProgress;
    final canIncrement = malState.isConnected &&
        (maxProg == null || maxProg == 0 || entry.progress < maxProg);
    final unit = detail.isManga ? 'Ch' : 'Ep';
    final statusLabel = MalSyncMapper.formatMalStatusLabel(
      entry.listStatus,
      isManga: detail.isManga,
      isRepeating: entry.isRepeating,
    );

    final rawSynopsis = detail.synopsis ?? '';
    final isLongSynopsis = rawSynopsis.characters.length > 260;
    final displaySynopsis = (!isLongSynopsis || _isSynopsisExpanded)
        ? rawSynopsis
        : TextUtil.truncateWords(rawSynopsis, maxChars: 260);

    final openings = _themes['openings'] ?? const <Map<String, dynamic>>[];
    final endings = _themes['endings'] ?? const <Map<String, dynamic>>[];
    final inserts = _themes['insertSongs'] ?? const <Map<String, dynamic>>[];

    final infoRows = <({String label, String value})>[
      if (detail.mediaType != null)
        (label: 'Format', value: detail.mediaType!.toUpperCase()),
      if (!detail.isManga)
        (
          label: 'Episodes',
          value: detail.numEpisodes != null && detail.numEpisodes! > 0
              ? '${detail.numEpisodes}'
              : 'Unknown',
        ),
      if (detail.isManga)
        (
          label: 'Chapters / Volumes',
          value:
              '${detail.numChapters ?? '?'} ch • ${detail.numVolumes ?? '?'} vol',
        ),
      if (!detail.isManga && detail.averageEpisodeDurationSec != null)
        (
          label: 'Duration',
          value: _formatDuration(detail.averageEpisodeDurationSec),
        ),
      if (detail.status != null)
        (label: 'Status', value: _formatRawEnum(detail.status)),
      if (detail.startDate != null || detail.endDate != null)
        (
          label: 'Dates',
          value: '${detail.startDate ?? '?'} → ${detail.endDate ?? '?'}',
        ),
      if (detail.season != null && detail.seasonYear != null)
        (
          label: 'Season',
          value: '${_formatRawEnum(detail.season)} ${detail.seasonYear}',
        ),
      if (detail.source != null)
        (label: 'Source', value: _formatRawEnum(detail.source)),
      if (detail.rating != null)
        (label: 'Rating', value: detail.rating!.toUpperCase()),
      if (detail.studios.isNotEmpty)
        (label: 'Studios', value: detail.studios.join(', ')),
      if (detail.authors.isNotEmpty)
        (label: 'Authors', value: detail.authors.join(', ')),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popWithResult();
      },
      child: Scaffold(
        backgroundColor: context.appBackground,
        body: SelectionArea(
          child: CustomScrollView(
            controller: _scrollController,
          slivers: [
            SliverAppBar(
              expandedHeight: 295,
              pinned: true,
              backgroundColor: context.appSurface,
              title: AnimatedOpacity(
                opacity: _isAppBarCollapsed ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 180),
                child: Text(
                  detail.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                onPressed: _popWithResult,
              ),
              actions: [
                IconButton(
                  tooltip: 'Check on AniList',
                  onPressed: _lookupAniList,
                  icon: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.manage_search_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Copy & open options',
                  color: context.appSurface,
                  icon: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  onSelected: (value) {
                    if (value == 'copy_title') {
                      ClipboardUtil.copy(context, detail.title, label: 'title');
                    } else if (value == 'copy_link') {
                      final typePath = detail.isManga ? 'manga' : 'anime';
                      ClipboardUtil.copy(
                        context,
                        'https://myanimelist.net/$typePath/${detail.malId}',
                        label: 'MAL link',
                      );
                    } else if (value == 'open_mal') {
                      _openExternalMal();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem<String>(
                      value: 'copy_title',
                      child: Row(
                        children: [
                          Icon(Icons.copy_rounded, size: 17),
                          SizedBox(width: 8),
                          Text('Copy Title', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'copy_link',
                      child: Row(
                        children: [
                          Icon(Icons.link_rounded, size: 17),
                          SizedBox(width: 8),
                          Text('Copy MAL Link', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'open_mal',
                      child: Row(
                        children: [
                          Icon(Icons.open_in_new_rounded, size: 17),
                          SizedBox(width: 8),
                          Text('Open on MyAnimeList',
                              style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (detail.pictureUrl != null)
                      AppNetworkImage(
                        imageUrl: detail.pictureUrl,
                        borderRadius: BorderRadius.zero,
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.25, 0.65, 1.0],
                          colors: [
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                            context.appBackground.withValues(alpha: 0.78),
                            context.appBackground,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 16,
                      left: 16,
                      right: 16,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: AppSpacing.borderRadius8,
                              border: context.isYuYuYu
                                  ? Border.all(
                                      color: YuYuYuAssets.shinjuGold
                                          .withValues(alpha: 0.7),
                                      width: 1.5,
                                    )
                                  : null,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                                if (context.isYuYuYu)
                                  BoxShadow(
                                    color: context.appAccent
                                        .withValues(alpha: 0.25),
                                    blurRadius: 14,
                                  ),
                              ],
                            ),
                            child: AppNetworkImage(
                              imageUrl: detail.pictureUrl,
                              width: 96,
                              height: 138,
                              borderRadius: AppSpacing.borderRadius8,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => ClipboardUtil.copy(
                                    context,
                                    detail.title,
                                    label: 'title',
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          detail.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.style(
                                            fontSize: 17.5,
                                            fontWeight: FontWeight.w800,
                                            color: context.appTextPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Icon(
                                          Icons.copy_rounded,
                                          size: 13,
                                          color: context.appTextMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (detail.enTitle != null &&
                                    detail.enTitle != detail.title) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    detail.enTitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.style(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.appTextSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    _PillBadge(
                                      text: 'MAL ONLY / SOURCE',
                                      color: malFg,
                                      bg: _malBlue.withValues(alpha: 0.18),
                                    ),
                                    if (detail.mediaType != null)
                                      _PillBadge(
                                        text: detail.mediaType!.toUpperCase(),
                                        color: context.appTextPrimary,
                                        bg: context.appSurface,
                                      ),
                                    if (detail.mean != null)
                                      _PillBadge(
                                        text:
                                            '★ ${detail.mean!.toStringAsFixed(2)}${detail.rank != null ? ' • #${detail.rank}' : ''}',
                                        color: malFg,
                                        bg: _malBlue.withValues(alpha: 0.16),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Tracking bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Builder(
                  builder: (context) {
                    final btnColor = _statusButtonColor(context, entry);
                    final btnFg = AppColors.foregroundOn(btnColor);
                    return Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: malState.isConnected ? _openEditor : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: btnColor,
                              foregroundColor: btnFg,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadius12,
                              ),
                            ),
                            icon: Icon(
                              entry.isInList
                                  ? Icons.edit_rounded
                                  : Icons.add_rounded,
                              size: 18,
                            ),
                            label: Text(
                              !malState.isConnected
                                  ? 'Connect MAL to Track'
                                  : (entry.isInList
                                      ? '$statusLabel • $unit ${entry.progress}${maxProg != null && maxProg > 0 ? ' / $maxProg' : ''}'
                                      : 'Add to MAL List'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        if (canIncrement) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 46,
                            child: FilledButton.tonal(
                              onPressed:
                                  _isQuickUpdating ? null : _quickIncrement,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    context.appAccent.withValues(alpha: 0.16),
                                foregroundColor: context.appAccent,
                                side: BorderSide(
                                  color:
                                      context.appAccent.withValues(alpha: 0.4),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppSpacing.borderRadius12,
                                ),
                              ),
                              child: _isQuickUpdating
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: context.appAccent,
                                      ),
                                    )
                                  : Text(
                                      '+1 $unit',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),

            // Content body
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              sliver: SliverList.list(
                children: [
                  // 4-box stats strip
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'MAL Mean',
                          value: detail.mean != null
                              ? detail.mean!.toStringAsFixed(2)
                              : '-',
                          color: malFg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Rank',
                          value: detail.rank != null ? '#${detail.rank}' : '-',
                          color: AppColors.statusCompleted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Popularity',
                          value: detail.popularity != null
                              ? '#${detail.popularity}'
                              : '-',
                          color: context.appAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Members',
                          value: _formatMembers(detail.numListUsers),
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Synopsis
                  if (rawSynopsis.isNotEmpty) ...[
                    Row(
                      children: [
                        Text(
                          'Synopsis',
                          style: AppTypography.style(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        CopyIconButton(
                          text: rawSynopsis,
                          label: 'synopsis',
                          size: 15,
                        ),
                        const Spacer(),
                        if (isLongSynopsis)
                          GestureDetector(
                            onTap: () => setState(
                              () => _isSynopsisExpanded = !_isSynopsisExpanded,
                            ),
                            child: Text(
                              _isSynopsisExpanded ? 'Show Less' : 'Read More',
                              style: AppTypography.style(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: context.appAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      displaySynopsis,
                      style: AppTypography.style(
                        fontSize: 13.5,
                        height: 1.5,
                        color: context.appTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Background note
                  if (detail.background != null &&
                      detail.background!.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.appCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Background',
                                style: AppTypography.style(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: context.appTextPrimary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              CopyIconButton(
                                text: detail.background!,
                                label: 'background',
                                size: 15,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detail.background!,
                            style: AppTypography.style(
                              fontSize: 12.5,
                              height: 1.45,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Information Grid
                  Text(
                    'Information',
                    style: AppTypography.style(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final colWidth = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: infoRows.map((row) {
                            return SizedBox(
                              width: colWidth > 0 ? colWidth : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.label,
                                    style: AppTypography.style(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: context.appTextMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    row.value,
                                    style: AppTypography.style(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Genres
                  if (detail.genres.isNotEmpty) ...[
                    Text(
                      'Genres',
                      style: AppTypography.style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: detail.genres.map((g) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.appCard,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Text(
                            g,
                            style: AppTypography.style(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: context.appTextPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Alternative Titles
                  if (detail.enTitle != null ||
                      detail.jaTitle != null ||
                      detail.synonyms.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.appCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Alternative Titles',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.style(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: context.appTextPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Tap to copy',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.appTextMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (detail.enTitle != null)
                            CopyableTextRow(
                              label: 'English',
                              value: detail.enTitle!,
                              copyLabel: 'English title',
                              labelWidth: 72,
                            ),
                          if (detail.jaTitle != null)
                            CopyableTextRow(
                              label: 'Japanese',
                              value: detail.jaTitle!,
                              copyLabel: 'Japanese title',
                              labelWidth: 72,
                            ),
                          if (detail.synonyms.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Synonyms',
                              style: AppTypography.style(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.appTextMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: detail.synonyms
                                  .where((s) => s.trim().isNotEmpty)
                                  .map((syn) => CopyableChip(text: syn, copyLabel: '"$syn"'))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Theme Songs (Anime via AniSongDB MAL ID)
                  if (!detail.isManga) ...[
                    MediaThemeSongsCard(
                      animeTitle: detail.title,
                      openings: openings,
                      endings: endings,
                      insertSongs: inserts,
                      isLoading: _isLoadingThemes,
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Pictures Gallery
                  if (detail.pictures.length > 1) ...[
                    Text(
                      'Gallery',
                      style: AppTypography.style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 124,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: detail.pictures.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => AppNetworkImage(
                          imageUrl: detail.pictures[i],
                          width: 88,
                          height: 124,
                          borderRadius: AppSpacing.borderRadius8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Related Entries
                  if (detail.related.isNotEmpty) ...[
                    Text(
                      'Related on MAL',
                      style: AppTypography.style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 168,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: detail.related.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final rel = detail.related[i];
                          return SizedBox(
                            width: 104,
                            child: InkWell(
                              borderRadius: AppSpacing.borderRadius8,
                              onTap: () => Navigator.of(context).push(
                                AppPageRoute(
                                  page: MalMediaDetailScreen(
                                    malId: rel.malId,
                                    isManga: widget.isManga,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppNetworkImage(
                                    imageUrl: rel.pictureUrl,
                                    width: 104,
                                    height: 118,
                                    borderRadius: AppSpacing.borderRadius8,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rel.relation,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: malFg,
                                    ),
                                  ),
                                  Text(
                                    rel.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.style(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Recommendations
                  if (detail.recommendations.isNotEmpty) ...[
                    Text(
                      'Recommendations',
                      style: AppTypography.style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 164,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: detail.recommendations.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final rec = detail.recommendations[i];
                          return SizedBox(
                            width: 104,
                            child: InkWell(
                              borderRadius: AppSpacing.borderRadius8,
                              onTap: () => Navigator.of(context).push(
                                AppPageRoute(
                                  page: MalMediaDetailScreen(
                                    malId: rec.malId,
                                    isManga: widget.isManga,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppNetworkImage(
                                    imageUrl: rec.pictureUrl,
                                    width: 104,
                                    height: 122,
                                    borderRadius: AppSpacing.borderRadius8,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rec.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.style(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.appTextPrimary,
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
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const _PillBadge({
    required this.text,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.style(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: context.appTextMuted,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.style(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
