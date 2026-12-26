import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/models/media_models.dart';
import '../../../../core/settings/content_settings_provider.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/media_progress_util.dart';
import '../../../../shared/widgets/airing_countdown.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../../shared/widgets/progress_shelf_card.dart';
import '../../../media_detail/presentation/media_detail_screen.dart';
import '../../../media_list/presentation/media_list_controller.dart';
import '../../../media_list/presentation/media_list_screen.dart';

/// Reusable horizontal shelf displaying in-progress / repeating Anime or Manga.
class MediaInProgressShelf extends ConsumerWidget {
  final bool isManga;

  const MediaInProgressShelf({super.key, required this.isManga});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerProvider =
        isManga ? mangaListControllerProvider : animeListControllerProvider;
    final listState = ref.watch(controllerProvider);
    final titleLang = ref.watch(titleLanguageProvider);
    final accent = isManga
        ? (context.isAnimeTheme ? context.appSecondaryAccent : AppColors.statusRepeating)
        : (context.isAnimeTheme ? context.appAccent : AppColors.brandBlue);

    return listState.maybeWhen(
      data: (lists) {
        final seenIds = <int>{};
        final combinedEntries = <Map<String, dynamic>>[];
        for (final group in lists) {
          final st = (group['status'] as String?)?.toUpperCase();
          if (st != 'CURRENT' && st != 'REPEATING') continue;
          final entries =
              (group['entries'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
          for (final entry in entries) {
            final id = entry['id'] as int?;
            if (id != null && !seenIds.add(id)) continue;
            combinedEntries.add({
              ...entry,
              '_groupStatus': st,
            });
          }
        }
        if (combinedEntries.isEmpty) return const SizedBox.shrink();

        final allEntries = List<Map<String, dynamic>>.from(combinedEntries)
          ..sort(
            (a, b) => (b['updatedAt'] as int? ?? 0)
                .compareTo(a['updatedAt'] as int? ?? 0),
          );
        final displayEntries = allEntries.take(8).toList();
        final mediaType = isManga ? 'MANGA' : 'ANIME';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MankaiSectionHeader(
              title: isManga ? 'MANGA IN PROGRESS' : 'ANIME IN PROGRESS',
              dotColor: isManga ? accent : AppColors.statusWatching,
              actionLabel: 'View All (${allEntries.length}) →',
              actionColor: accent,
              onAction: () => Navigator.of(context).push(
                AppPageRoute(page: MediaListScreen(type: mediaType)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 136,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
                scrollDirection: Axis.horizontal,
                itemCount: displayEntries.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = displayEntries[index];
                  final rawMedia = item['media'] as Map<String, dynamic>;
                  final entry = MediaListEntryModel.fromJson(
                    item,
                    groupStatus: item['_groupStatus'] as String?,
                  );
                  final media = entry.media;
                  final mediaId = media.id;
                  final title = media.title.preferred(titleLang);
                  final coverUrl = media.coverImage?.bestUrl;
                  final bannerUrl = media.bannerImage;
                  final progress = entry.progress;
                  final total = isManga ? media.chapters : media.episodes;
                  final progressVolumes = isManga ? entry.progressVolumes : 0;
                  final totalVolumes = isManga ? media.volumes : null;
                  final entryStatus = entry.effectiveStatus;
                  final isRepeating = entryStatus == 'REPEATING';
                  final repeatCount = entry.repeat;

                  final canIncrement = MediaProgressUtil.canIncrementProgress(
                    status: entryStatus,
                    progress: progress,
                    media: rawMedia,
                  );
                  final canIncrementVol = isManga &&
                      MediaProgressUtil.canIncrementVolume(
                        status: entryStatus,
                        progressVolumes: progressVolumes,
                        media: rawMedia,
                      );

                  final String badgeText;
                  final Color badgeColor;
                  Widget? trailingBadge;
                  final String subtitleText;

                  if (isManga) {
                    badgeText = isRepeating
                        ? (repeatCount > 0
                            ? 'Rereading #${repeatCount + 1}'
                            : 'Rereading')
                        : 'Reading';
                    badgeColor = isRepeating ? AppColors.statusRepeating : accent;
                    subtitleText =
                        'Ch $progress/${total ?? '?'} • Vol $progressVolumes/${totalVolumes ?? '?'}';
                  } else {
                    final latestAired = MediaProgressUtil.latestAiredEpisode(rawMedia) ??
                        (media.status == 'FINISHED' ? total : null);
                    final epsBehind =
                        (!isRepeating && latestAired != null && latestAired > progress)
                            ? latestAired - progress
                            : 0;
                    badgeText = isRepeating
                        ? (repeatCount > 0
                            ? 'Rewatching #${repeatCount + 1}'
                            : 'Rewatching')
                        : (epsBehind > 0 ? '$epsBehind eps behind' : 'Watching');
                    badgeColor = isRepeating
                        ? AppColors.statusRepeating
                        : (epsBehind > 0
                            ? AppColors.statusBehind
                            : AppColors.statusWatching);
                    final hasNextAiring =
                        !isRepeating && AiringCountdownData.fromMedia(rawMedia) != null;
                    trailingBadge = hasNextAiring
                        ? AiringCountdownPill.fromMedia(rawMedia, compact: true)
                        : null;
                    subtitleText = 'Episode $progress of ${total ?? '?'}';
                  }

                  return ProgressShelfCard(
                    mediaId: mediaId,
                    title: title,
                    coverUrl: coverUrl,
                    bannerUrl: bannerUrl,
                    badgeText: badgeText,
                    badgeColor: badgeColor,
                    trailingBadge: trailingBadge,
                    subtitleText: subtitleText,
                    progress: progress,
                    total: total,
                    accentColor: accent,
                    incrementTextColor: AppColors.foregroundOn(accent),
                    isManga: isManga,
                    heroScope: isManga ? 'home_manga' : 'home_anime',
                    onTap: () => Navigator.of(context).push(
                      AppPageRoute(page: MediaDetailScreen(mediaId: mediaId)),
                    ),
                    onIncrement: canIncrement
                        ? () {
                            ref.read(controllerProvider.notifier).incrementProgress(
                                  entryId: entry.id,
                                  mediaId: mediaId,
                                  currentProgress: progress,
                                  maxEpisodesOrChapters: total,
                                  currentStatus: entryStatus,
                                  currentRepeat: repeatCount,
                                );
                            if (context.isAnimeTheme) {
                              ref
                                  .read(yuyuyuInlineStatusProvider.notifier)
                                  .showProgressSaved(
                                    isManga: isManga,
                                    newProgress: progress + 1,
                                  );
                            }
                          }
                        : null,
                    onIncrementVolume: canIncrementVol
                        ? () {
                            ref
                                .read(mangaListControllerProvider.notifier)
                                .incrementVolume(
                                  entryId: entry.id,
                                  mediaId: mediaId,
                                  currentVolumes: progressVolumes,
                                  maxVolumes: totalVolumes,
                                );
                            if (context.isAnimeTheme) {
                              ref
                                  .read(yuyuyuInlineStatusProvider.notifier)
                                  .showMessage('✓ Vol ${progressVolumes + 1} saved inline');
                            }
                          }
                        : null,
                  ).animateEntrance(index: index, horizontal: true);
                },
              ),
            ),
            const SizedBox(height: 18),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
