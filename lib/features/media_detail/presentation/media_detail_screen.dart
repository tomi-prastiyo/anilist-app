import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/animations/app_motion.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../../core/settings/content_settings_provider.dart';
import '../../../core/utils/clipboard_util.dart';
import '../../../core/utils/media_progress_util.dart';
import '../../../core/utils/media_status_util.dart';
import '../../../core/utils/text_util.dart';
import '../../../shared/badges/format_chip.dart';
import '../../../shared/badges/score_badge.dart';
import '../../../shared/badges/status_chip.dart';
import '../../../shared/feedback/error_view.dart';
import '../../../shared/image/app_network_image.dart';
import '../../../shared/state/favourite_sync_store.dart';
import '../../../shared/widgets/airing_countdown.dart';
import '../../../shared/widgets/copyable_text_row.dart';
import '../../../shared/widgets/external_link_chip.dart';
import '../../../shared/widgets/favourite_icon_button.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/airing_schedule_screen.dart';
import '../../mal_addon/presentation/mal_addon_controller.dart';
import '../../mal_addon/presentation/widgets/mal_dual_score_badge.dart';
import '../../media_editor/presentation/media_editor_bottom_sheet.dart';
import '../../media_list/data/media_list_repository.dart';
import '../../media_list/presentation/media_list_controller.dart';
import '../../profile/data/profile_repository.dart';
import '../data/media_detail_repository.dart';
import 'widgets/media_detail_tabs.dart';
import 'widgets/media_info_grid.dart';
import 'widgets/media_mutual_friends_card.dart';
import 'widgets/media_overview_sections.dart';
import 'widgets/media_stats_and_tags_section.dart';
import 'widgets/media_theme_songs_card.dart';

class MediaDetailScreen extends ConsumerStatefulWidget {
  final int mediaId;

  const MediaDetailScreen({
    super.key,
    required this.mediaId,
  });

  @override
  ConsumerState<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends ConsumerState<MediaDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _mediaData;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isFavourite = false;
  bool _isTogglingFavourite = false;

  // Themes state
  Map<String, List<Map<String, dynamic>>> _themes = {
    'openings': [],
    'endings': [],
    'insertSongs': [],
  };
  bool _isLoadingThemes = false;

  // UI state
  bool _isSynopsisExpanded = false;
  bool _isQuickUpdating = false;
  List<Map<String, dynamic>> _followingFriends = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadMedia();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMedia() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(mediaDetailRepositoryProvider);
      final data = await repo.fetchMediaDetail(widget.mediaId);
      final friends = await repo.fetchFollowingMediaList(widget.mediaId);
      if (mounted) {
        final mediaType = data['type'] as String?;
        final kind = mediaType == 'MANGA' ? FavouriteKind.manga : FavouriteKind.anime;
        final resolvedFav = ref.read(favouriteSyncStoreProvider).resolve(
              kind,
              widget.mediaId,
              data['isFavourite'] as bool? ?? false,
            );
        setState(() {
          _mediaData = data;
          _isFavourite = resolvedFav;
          _followingFriends = friends;
          _isLoading = false;
        });

        // If anime, asynchronously load theme songs in background
        final type = data['type'] as String?;
        if (type == 'ANIME') {
          final titleLang = ref.read(titleLanguageProvider);
          final titleMap = data['title'] as Map<String, dynamic>?;
          final searchTitle = (titleMap?['romaji'] ??
              titleMap?['english'] ??
              TextUtil.getPreferredTitle(titleMap, preference: titleLang)) as String;
          _loadThemes(
            data['id'] as int,
            malId: data['idMal'] as int?,
            title: searchTitle,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadThemes(int anilistId, {int? malId, required String title}) async {
    setState(() => _isLoadingThemes = true);
    try {
      final repo = ref.read(mediaDetailRepositoryProvider);
      final themes = await repo.fetchMediaThemes(
        anilistId: anilistId,
        malId: malId,
        queryTitle: title,
      );
      if (mounted) {
        setState(() {
          _themes = themes;
          _isLoadingThemes = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingThemes = false);
    }
  }

  Future<void> _toggleFavourite() async {
    if (_isTogglingFavourite) return;
    final type = _mediaData?['type'] as String?;
    if (type != 'ANIME' && type != 'MANGA') return;

    HapticFeedback.lightImpact();
    final previous = _isFavourite;
    setState(() {
      _isTogglingFavourite = true;
      _isFavourite = !previous;
    });
    try {
      final repo = ref.read(mediaDetailRepositoryProvider);
      await repo.toggleFavourite(
        animeId: type == 'ANIME' ? widget.mediaId : null,
        mangaId: type == 'MANGA' ? widget.mediaId : null,
      );
      if (mounted) {
        final kind = type == 'MANGA' ? FavouriteKind.manga : FavouriteKind.anime;
        _mediaData?['isFavourite'] = _isFavourite;
        ref.read(favouriteSyncStoreProvider).record(
              kind,
              widget.mediaId,
              _isFavourite,
              itemPreview: _mediaData,
            );
        ref.read(favoritesRevisionProvider.notifier).state++;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isFavourite = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update favorite: $e'),
            backgroundColor: AppColors.statusBehind,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTogglingFavourite = false);
    }
  }

  void _openEditor() {
    if (_mediaData == null) return;
    final type = _mediaData!['type'] as String? ?? 'ANIME';
    final episodes = _mediaData!['episodes'] as int?;
    final chapters = _mediaData!['chapters'] as int?;
    final volumes = _mediaData!['volumes'] as int?;
    final currentEntry = _mediaData!['mediaListEntry'] as Map<String, dynamic>?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MediaEditorBottomSheet(
        mediaId: widget.mediaId,
        malId: (_mediaData!['idMal'] as num?)?.toInt(),
        mediaTitle: TextUtil.getPreferredTitle(
          _mediaData!['title'] as Map<String, dynamic>?,
          preference: ref.read(titleLanguageProvider),
        ),
        mediaType: type,
        maxCount: episodes ?? chapters,
        maxVolumes: volumes,
        initialEntry: currentEntry,
        onSaved: _loadMedia,
      ),
    );
  }

  Future<void> _quickIncrementProgress() async {
    if (_isQuickUpdating || _mediaData == null) return;
    final rawEntry = _mediaData!['mediaListEntry'] as Map<String, dynamic>?;
    if (rawEntry == null) return;

    final type = _mediaData!['type'] as String? ?? 'ANIME';
    final isAnime = type == 'ANIME';
    final maxCount = (isAnime ? _mediaData!['episodes'] : _mediaData!['chapters']) as int?;
    final maxVolumes = _mediaData!['volumes'] as int?;
    final currentProgress = rawEntry['progress'] as int? ?? 0;
    final currentVolumes = rawEntry['progressVolumes'] as int? ?? 0;
    final prevStatus = (rawEntry['status'] as String?)?.toUpperCase() ?? 'CURRENT';
    if (!MediaProgressUtil.canIncrementProgress(
      status: prevStatus,
      progress: currentProgress,
      media: _mediaData!,
    )) {
      return;
    }

    final prevRepeat = rawEntry['repeat'] as int? ?? 0;
    final prevStartedAt = rawEntry['startedAt'];
    final prevCompletedAt = rawEntry['completedAt'];

    final res = MediaProgressUtil.resolveQuickIncrement(
      currentStatus: prevStatus,
      currentProgress: currentProgress,
      currentVolumes: currentVolumes,
      currentRepeat: prevRepeat,
      maxCount: maxCount,
      maxVolumes: maxVolumes,
      existingStartedAt: prevStartedAt,
      existingCompletedAt: prevCompletedAt,
      isManga: !isAnime,
    );

    HapticFeedback.lightImpact();
    setState(() {
      _isQuickUpdating = true;
      rawEntry['progress'] = res.progress;
      rawEntry['status'] = res.status;
      if (res.repeatChanged) {
        rawEntry['repeat'] = res.repeat;
      }
      if (res.volumesChanged) {
        rawEntry['progressVolumes'] = res.progressVolumes;
      }
      if (res.startedAtChanged && res.startedAt != null) {
        rawEntry['startedAt'] = res.startedAt;
      }
      if (res.completedAtChanged && res.completedAt != null) {
        rawEntry['completedAt'] = res.completedAt;
      }
    });

    try {
      await ref.read(mediaListRepositoryProvider).saveMediaListEntry(
            id: rawEntry['id'] as int?,
            mediaId: widget.mediaId,
            progress: res.progress,
            progressVolumes: res.volumesChanged ? res.progressVolumes : null,
            status: res.statusChanged ? res.status : null,
            repeat: res.repeatChanged ? res.repeat : null,
            startedAt: res.startedAtChanged ? res.startedAt : null,
            completedAt: res.completedAtChanged ? res.completedAt : null,
          );
      if (isAnime) {
        ref.read(animeListControllerProvider.notifier).loadLists();
      } else {
        ref.read(mangaListControllerProvider.notifier).loadLists();
      }
      try {
        final malId = (_mediaData!['idMal'] as num?)?.toInt();
        final mediaTitle = TextUtil.getPreferredTitle(
          _mediaData!['title'] as Map<String, dynamic>?,
          preference: ref.read(titleLanguageProvider),
        );
        unawaited(
          ref.read(malAddonControllerProvider.notifier).mirrorEntrySaved(
                mediaType: type,
                malId: malId,
                title: mediaTitle,
                progress: res.progress,
                progressVolumes: res.volumesChanged ? res.progressVolumes : null,
                status: res.statusChanged ? res.status : null,
                repeat: res.repeatChanged ? res.repeat : null,
                startedAt: res.startedAtChanged ? res.startedAt : null,
                completedAt: res.completedAtChanged ? res.completedAt : null,
              ),
        );
      } catch (_) {}
      if (mounted) {
        final unit = isAnime ? 'Ep' : 'Ch';
        final completedSuffix = res.isCompleted && prevStatus != 'COMPLETED'
            ? (res.repeatChanged
                ? ' • Completed (+1 Repeat, Finish Date set)!'
                : ' • Completed (Finish Date set)!')
            : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('+1 $unit (${res.progress})$completedSuffix'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          rawEntry['progress'] = currentProgress;
          rawEntry['progressVolumes'] = currentVolumes;
          rawEntry['status'] = prevStatus;
          rawEntry['repeat'] = prevRepeat;
          rawEntry['startedAt'] = prevStartedAt;
          rawEntry['completedAt'] = prevCompletedAt;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update progress: $e'),
            backgroundColor: AppColors.statusDropped,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isQuickUpdating = false);
    }
  }

  String _formatEntryStatus(String? status, String mediaType) {
    if (status == null || status.isEmpty) return '';
    switch (status.toUpperCase()) {
      case 'CURRENT':
        return mediaType == 'ANIME' ? 'Watching' : 'Reading';
      case 'REPEATING':
        return mediaType == 'ANIME' ? 'Rewatching' : 'Rereading';
      default:
        return status[0].toUpperCase() + status.substring(1).toLowerCase();
    }
  }

  String _buildEntryButtonLabel(Map<String, dynamic> media, Map<String, dynamic> entry) {
    final type = media['type'] as String? ?? 'ANIME';
    final statusLabel = _formatEntryStatus(entry['status'] as String?, type);
    final prog = entry['progress'] as int? ?? 0;
    if (type == 'ANIME') {
      final maxEp = media['episodes'] as int?;
      return '$statusLabel • Ep $prog${maxEp != null ? ' / $maxEp' : ''}';
    }
    final maxCh = media['chapters'] as int?;
    final vols = entry['progressVolumes'] as int? ?? 0;
    return '$statusLabel • Ch $prog${maxCh != null ? ' / $maxCh' : ''}${vols > 0 ? ' • Vol $vols' : ''}';
  }

  Future<void> _launchExternalUrl(String url) async {
    HapticFeedback.lightImpact();
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Color _statusButtonColor(BuildContext context, String? status) {
    if (status?.toUpperCase() == 'CURRENT' && context.isYuYuYu) {
      return context.appAccent;
    }
    return MediaStatusUtil.statusColor(status, fallback: context.appAccent);
  }

  @override
  Widget build(BuildContext context) {
    final titleLang = ref.watch(titleLanguageProvider);
    final includeAdult = ref.watch(adultContentProvider);
    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(backgroundColor: context.appBackground),
        body: Center(
          child: CircularProgressIndicator(color: context.appAccent),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(backgroundColor: context.appBackground),
        body: ErrorView(message: _errorMessage!, onRetry: _loadMedia),
      );
    }

    final media = _mediaData!;
    final title = TextUtil.getPreferredTitle(media['title'], preference: titleLang);
    final bannerUrl = media['bannerImage'] as String?;
    final coverUrl = media['coverImage']?['extraLarge'] ?? media['coverImage']?['large'];
    final format = media['format'] as String?;
    final status = media['status'] as String?;
    final score = (media['averageScore'] as num?)?.toDouble();
    final entry = media['mediaListEntry'] as Map<String, dynamic>?;

    final authState = ref.watch(authControllerProvider);
    final isAuthenticated = authState is Authenticated;

    return Scaffold(
      backgroundColor: context.appBackground,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 295,
            pinned: true,
            backgroundColor: context.appSurface,
            title: AnimatedOpacity(
              opacity: innerBoxIsScrolled ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              child: Text(
                title,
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
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (isAuthenticated)
                FavouriteIconButton(
                  isFavourite: _isFavourite,
                  isToggling: _isTogglingFavourite,
                  useDarkBackdrop: true,
                  onPressed: _toggleFavourite,
                ),
              Builder(
                builder: (context) {
                  final mediaTypeLower =
                      (media['type'] as String? ?? 'ANIME').toLowerCase();
                  final siteUrl = media['siteUrl'] as String? ??
                      'https://anilist.co/$mediaTypeLower/${widget.mediaId}';
                  return PopupMenuButton<String>(
                    tooltip: 'Copy & share options',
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
                        ClipboardUtil.copy(context, title, label: 'title');
                      } else if (value == 'copy_link') {
                        ClipboardUtil.copy(
                          context,
                          siteUrl,
                          label: 'AniList link',
                        );
                      } else if (value == 'open_web') {
                        _launchExternalUrl(siteUrl);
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
                            Text('Copy AniList Link',
                                style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'open_web',
                        child: Row(
                          children: [
                            Icon(Icons.open_in_new_rounded, size: 17),
                            SizedBox(width: 8),
                            Text('Open on AniList',
                                style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (bannerUrl != null)
                    AppNetworkImage(imageUrl: bannerUrl, borderRadius: BorderRadius.zero)
                  else if (coverUrl != null)
                    AppNetworkImage(imageUrl: coverUrl, borderRadius: BorderRadius.zero),
                  // Dark gradient overlay (top status-bar scrim + bottom fade)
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
                  // Poster + Title Bar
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
                                    color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.45),
                                    width: 1.2,
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                              if (context.isYuYuYu)
                                BoxShadow(
                                  color: context.appAccent.withValues(alpha: 0.25),
                                  blurRadius: 14,
                                ),
                            ],
                          ),
                          child: AppNetworkImage(
                            imageUrl: coverUrl,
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
                                  title,
                                  label: 'title',
                                ),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 1),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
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
                              ),
                              if ((media['title']?['english'] as String?) != null &&
                                  (media['title']?['english'] as String).isNotEmpty &&
                                  media['title']?['english'] != title) ...[
                                const SizedBox(height: 2),
                                InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ClipboardUtil.copy(
                                    context,
                                    media['title']['english'] as String,
                                    label: 'English title',
                                  ),
                                  child: Text(
                                    media['title']['english'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.appTextSecondary,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (format != null) FormatChip(format: format),
                                  if (status != null) StatusChip(status: status),
                                  if (score != null) ScoreBadge(score: score),
                                  MalDualScoreBadge(
                                    malId: media['idMal'] as int?,
                                    isManga: media['type'] == 'MANGA',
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16, vertical: 8),
              child: Builder(
                builder: (context) {
                  final mediaType = media['type'] as String? ?? 'ANIME';
                  final isAnime = mediaType == 'ANIME';
                  final currentProg = entry?['progress'] as int? ?? 0;
                  final canQuickIncrement = isAuthenticated &&
                      entry != null &&
                      MediaProgressUtil.canIncrementProgress(
                        status: entry['status'] as String?,
                        progress: currentProg,
                        media: media,
                      );

                  return Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isAuthenticated
                              ? _openEditor
                              : () => ref.read(authControllerProvider.notifier).logout(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: entry != null
                                ? _statusButtonColor(context, entry['status'] as String?)
                                : context.appAccent,
                            foregroundColor: AppColors.foregroundOn(
                              entry != null
                                  ? _statusButtonColor(context, entry['status'] as String?)
                                  : context.appAccent,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.borderRadius12,
                            ),
                          ),
                          icon: Icon(
                            !isAuthenticated
                                ? Icons.login_rounded
                                : (entry != null ? Icons.edit_rounded : Icons.add_rounded),
                            size: 18,
                          ),
                          label: Text(
                            entry != null
                                ? _buildEntryButtonLabel(media, entry)
                                : (isAuthenticated ? 'Add to List' : 'Sign In to Track'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (canQuickIncrement) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 46,
                          child: FilledButton.tonal(
                            onPressed: _isQuickUpdating ? null : _quickIncrementProgress,
                            style: FilledButton.styleFrom(
                              backgroundColor: context.appAccent.withValues(alpha: 0.16),
                              foregroundColor: context.appAccent,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadius12,
                                side: BorderSide(
                                  color: context.appAccent.withValues(alpha: 0.4),
                                ),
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
                                    isAnime ? '+1 Ep' : '+1 Ch',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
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
          if ((media['type'] as String? ?? 'ANIME') == 'ANIME')
            Builder(
              builder: (context) {
                final airingData = AiringCountdownData.fromMedia(media);
                if (airingData == null) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 2, AppSpacing.p16, 10),
                    child: AiringCountdownBanner(
                      episode: airingData.episode,
                      airingAt: airingData.airingAt,
                      timeUntilAiring: airingData.timeUntilAiring,
                      onOpenSchedule: () => Navigator.of(context).push(
                        AppPageRoute(page: const AiringScheduleScreen()),
                      ),
                    ),
                  ),
                );
              },
            ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabBarDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: context.appAccent,
                indicatorWeight: 3,
                labelColor: context.appAccent,
                unselectedLabelColor: context.appTextSecondary,
                labelPadding: EdgeInsets.zero,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Characters'),
                  Tab(text: 'Staff'),
                  Tab(text: 'Relations'),
                ],
              ),
            ),
          ),
        ],
        body: SelectionArea(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(media, titleLang: titleLang, includeAdult: includeAdult),
              MediaCharactersTab(media: media),
              MediaStaffTab(media: media),
              MediaRelationsTab(
                media: media,
                titlePreference: titleLang,
                includeAdult: includeAdult,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(
    Map<String, dynamic> media, {
    required String titleLang,
    required bool includeAdult,
  }) {
    final rawDescription = TextUtil.stripHtml(media['description'] as String?);
    final isAnime = media['type'] == 'ANIME';
    final genres = (media['genres'] as List?)?.whereType<String>().toList() ?? const [];
    final tags = (media['tags'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final rankings = (media['rankings'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final trailer = media['trailer'] as Map<String, dynamic>?;
    final externalLinks = (media['externalLinks'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final rawRecNodes =
        (media['recommendations']?['nodes'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final recNodes = includeAdult
        ? rawRecNodes
        : rawRecNodes
            .where((n) => (n['mediaRecommendation'] as Map<String, dynamic>?)?['isAdult'] != true)
            .toList();
    final title = TextUtil.getPreferredTitle(media['title'], preference: titleLang);
    final titleObj = media['title'] as Map<String, dynamic>?;
    final romajiTitle = titleObj?['romaji'] as String?;
    final englishTitle = titleObj?['english'] as String?;
    final nativeTitle = titleObj?['native'] as String?;
    final synonyms = (media['synonyms'] as List?)?.whereType<String>().toList() ?? const [];
    final entry = media['mediaListEntry'] as Map<String, dynamic>?;
    final personalNotes = (entry?['notes'] as String?)?.trim() ?? '';

    // Word-safe synopsis truncation (never splits words or emojis)
    final isLongSynopsis = rawDescription.characters.length > 260;
    final displayDescription = (!isLongSynopsis || _isSynopsisExpanded)
        ? rawDescription
        : TextUtil.truncateWords(rawDescription, maxChars: 260);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      children: [
        // 1. Mutual Friends Activity
        if (_followingFriends.isNotEmpty)
          MediaMutualFriendsCard(friends: _followingFriends, isAnime: isAnime),

        // 2. Compact Key Stats Strip (Score, Mean, Popularity, Favorites, Rank)
        MediaKeyStatsStrip(media: media),

        // 3. Personal Notes Card (only when user wrote notes on this entry)
        if (personalNotes.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.appCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.appAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sticky_note_2_outlined,
                        size: 16, color: context.appAccent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Personal Notes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: context.appTextPrimary,
                        ),
                      ),
                    ),
                    CopyIconButton(
                      text: personalNotes,
                      label: 'notes',
                      size: 15,
                    ),
                    TextButton(
                      onPressed: _openEditor,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 28),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.appAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  personalNotes,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],

        // 4. Synopsis Section (selectable + 1-tap copy + word-safe truncation)
        if (rawDescription.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Synopsis',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.appTextPrimary,
                ),
              ),
              const SizedBox(width: 2),
              CopyIconButton(
                text: rawDescription,
                label: 'synopsis',
                size: 15,
              ),
              const Spacer(),
              if (isLongSynopsis)
                GestureDetector(
                  onTap: () => setState(() => _isSynopsisExpanded = !_isSynopsisExpanded),
                  child: Text(
                    _isSynopsisExpanded ? 'Show Less' : 'Read More',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.appAccent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          MarkdownBody(
            data: displayDescription,
            selectable: true,
            styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
              p: TextStyle(
                fontSize: 13.5,
                color: context.appTextSecondary,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 5. Interactive Genres & Tags (prominent, spoiler-safe, expandable)
        MediaGenresTagsSection(
          genres: genres,
          tags: tags,
          isAnime: isAnime,
        ),

        // 6. Media Info Grid (Structured 2-column details)
        Text(
          'Information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.appTextPrimary,
          ),
        ),
        const SizedBox(height: 10),
        MediaInfoGrid(media: media),
        const SizedBox(height: 14),
        MalStatsComparisonCard(
          malId: media['idMal'] as int?,
          isManga: !isAnime,
          anilistAverageScore: (media['averageScore'] as num?)?.toDouble(),
        ),
        if (rankings.isNotEmpty) ...[
          const SizedBox(height: 6),
          MediaRankingsStrip(rankings: rankings),
        ],
        const SizedBox(height: 18),

        // 7. Alternative Titles Section (1-tap copyable Romaji/English/Native/Synonyms)
        MediaTitlesCard(
          romaji: romajiTitle,
          english: englishTitle,
          native: nativeTitle,
          synonyms: synonyms,
        ),

        // 8. Official Trailer Card (YouTube)
        if (trailer != null &&
            (trailer['site'] as String?)?.toLowerCase() == 'youtube' &&
            (trailer['id'] as String?)?.isNotEmpty == true) ...[
          MediaTrailerCard(trailer: trailer),
          const SizedBox(height: 18),
        ],

        // 9. Opening & Ending Theme Songs (for Anime)
        if (isAnime) ...[
          MediaThemeSongsCard(
            animeTitle: title,
            openings: _themes['openings'] ?? [],
            endings: _themes['endings'] ?? [],
            insertSongs: _themes['insertSongs'] ?? [],
            isLoading: _isLoadingThemes,
          ),
          const SizedBox(height: 18),
        ],

        // External Links (with branded logos + AniList & MAL entries)
        Builder(
          builder: (context) {
            final mediaTypeLower = (media['type'] as String? ?? 'ANIME').toLowerCase();
            final siteUrl = media['siteUrl'] as String? ??
                'https://anilist.co/$mediaTypeLower/${widget.mediaId}';
            final idMal = (media['idMal'] as num?)?.toInt();
            final hasAniList = externalLinks.any(
              (l) => (l['site'] as String? ?? '').toLowerCase() == 'anilist',
            );
            final hasMal = externalLinks.any(
              (l) => (l['site'] as String? ?? '').toLowerCase() == 'myanimelist',
            );
            final List<Map<String, dynamic>> displayExternalLinks = [
              if (!hasAniList && siteUrl.isNotEmpty)
                {
                  'site': 'AniList',
                  'url': siteUrl,
                  'color': '#02A9FF',
                  'type': 'INFO',
                },
              if (!hasMal && idMal != null)
                {
                  'site': 'MyAnimeList',
                  'url': 'https://myanimelist.net/$mediaTypeLower/$idMal',
                  'color': '#2E51A2',
                  'type': 'INFO',
                },
              ...externalLinks,
            ];
            if (displayExternalLinks.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'External Links',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: displayExternalLinks.map((link) {
                    final site = link['site'] as String? ?? 'Link';
                    final url = link['url'] as String? ?? '';
                    return ExternalLinkChip(
                      site: site,
                      url: url,
                      iconUrl: link['icon'] as String?,
                      colorHex: link['color'] as String?,
                      type: link['type'] as String?,
                      language: link['language'] as String?,
                      onTap: url.isNotEmpty ? () => _launchExternalUrl(url) : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
              ],
            );
          },
        ),

        // Recommendations Carousel
        if (recNodes.isNotEmpty) ...[
          Text(
            'Community Recommendations',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.appTextPrimary,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 208,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recNodes.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final recMedia = recNodes[index]['mediaRecommendation'] as Map<String, dynamic>?;
                if (recMedia == null) return const SizedBox.shrink();
                final recId = recMedia['id'] as int?;
                final recTitle = TextUtil.getPreferredTitle(
                  recMedia['title'],
                  preference: titleLang,
                );
                final recCover = (recMedia['coverImage']?['large'] ?? recMedia['coverImage']?['medium']) as String?;
                final recScore = (recMedia['averageScore'] as num?)?.toDouble();

                return GestureDetector(
                  onTap: recId != null
                      ? () {
                          Navigator.of(context).push(
                            AppPageRoute(page: MediaDetailScreen(mediaId: recId)),
                          );
                        }
                      : null,
                  child: SizedBox(
                    width: 112,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                           children: [
                            AppNetworkImage(
                              imageUrl: recCover,
                              width: 112,
                              height: 154,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            if (recScore != null)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${recScore.toInt()}%',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFFFB703),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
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
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: context.appBackground,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) => false;
}
