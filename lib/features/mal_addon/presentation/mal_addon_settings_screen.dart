import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_util.dart';
import '../../../shared/image/app_avatar.dart';
import 'mal_addon_controller.dart';
import 'mal_catalog_screen.dart';
import 'mal_oauth_webview_screen.dart';
import 'mal_sync_center_screen.dart';

/// Settings screen for the opt-in MyAnimeList (MAL) Add-on.
class MalAddonSettingsScreen extends ConsumerWidget {
  const MalAddonSettingsScreen({super.key});

  static const Color _malBlue = Color(0xFF2E51A2);

  Future<void> _connectAccount(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MalOAuthWebViewScreen(
          onError: (err) {
            messenger
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(err),
                  backgroundColor: AppColors.statusDropped,
                ),
              );
          },
          onCodeReceived: (code, codeVerifier) async {
            final err = await ref
                .read(malAddonControllerProvider.notifier)
                .completeOAuthLogin(code: code, codeVerifier: codeVerifier);
            messenger
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    err == null
                        ? 'Connected MyAnimeList account!'
                        : 'Failed to connect MAL: $err',
                  ),
                  backgroundColor:
                      err == null ? AppColors.scoreHigh : AppColors.statusDropped,
                ),
              );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.appSurface,
        title: const Text('Disconnect MyAnimeList?'),
        content: const Text(
          'Your AniList account and lists will not be affected. Stored MAL tokens and pending queue will be cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.appTextSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDropped,
              foregroundColor: Colors.white,
            ),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(malAddonControllerProvider.notifier).disconnect();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(malAddonControllerProvider);
    final controller = ref.read(malAddonControllerProvider.notifier);
    final isDark = context.isDark;
    final cardBg = context.appSurface;
    final cardBorder = context.appBorder;
    final accent = context.appAccent;

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        title: Text(
          'MyAnimeList Add-on',
          style: AppTypography.style(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.appTextPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // 1. Master Add-on Toggle Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _malBlue.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: _malBlue.withValues(alpha: 0.4)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'MAL',
                    style: AppTypography.style(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: _malBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enable MyAnimeList Add-on',
                        style: AppTypography.style(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: context.appTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'AniList stays primary; mirror list updates to MAL automatically.',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: state.enabled,
                  activeTrackColor: accent,
                  onChanged: (v) => controller.setEnabled(v),
                ),
              ],
            ),
          ),

          if (state.enabled) ...[
            const SizedBox(height: 16),

            // 2. Account Connection Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ACCOUNT',
                    style: AppTypography.style(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: context.appTextMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (state.isAuthenticating)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: CircularProgressIndicator(color: _malBlue),
                      ),
                    )
                  else if (!state.isConnected) ...[
                    Text(
                      'Connect your MyAnimeList account via official OAuth2 PKCE login to mirror AniList updates.',
                      style: AppTypography.style(
                        fontSize: 12.5,
                        color: context.appTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _connectAccount(context, ref),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _malBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text(
                          'Connect MyAnimeList Account',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        AppAvatar(
                          imageUrl: state.avatarUrl,
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.username ?? 'Connected MAL User',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.style(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: context.appTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.scoreHigh
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      'Connected',
                                      style: AppTypography.style(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.scoreHigh,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _malBlue.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      'Primary: AniList • Mirror: MAL',
                                      style: AppTypography.style(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFF93B4FF)
                                            : _malBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => _confirmDisconnect(context, ref),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.statusDropped,
                          ),
                          child: const Text(
                            'Disconnect',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            if (state.isConnected) ...[
              const SizedBox(height: 16),

              // 3. Auto-Sync Options
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      value: state.autoSyncEnabled,
                      activeTrackColor: accent,
                      title: Text(
                        'Auto-Sync AniList → MAL',
                        style: AppTypography.style(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.appTextPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Mirror +1 episode/chapter, status, dates, repeat & delete',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                      onChanged: (v) => controller.setAutoSyncEnabled(v),
                    ),
                    Divider(height: 1, color: cardBorder),
                    SwitchListTile.adaptive(
                      value: state.syncScoresEnabled,
                      activeTrackColor: accent,
                      title: Text(
                        'Sync Scores to MAL',
                        style: AppTypography.style(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.appTextPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Automatically convert your AniList score scale to MAL (0–10)',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                      onChanged: state.autoSyncEnabled
                          ? (v) => controller.setSyncScoresEnabled(v)
                          : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4. Sync Status & Pending Queue
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SYNC QUEUE',
                          style: AppTypography.style(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: context.appTextMuted,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (state.pendingQueue.isEmpty
                                    ? AppColors.scoreHigh
                                    : AppColors.scoreMedium)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '${state.pendingQueue.length} pending',
                            style: AppTypography.style(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: state.pendingQueue.isEmpty
                                  ? AppColors.scoreHigh
                                  : AppColors.scoreMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.lastSyncSummary ?? 'No MAL sync activity yet.',
                      style: AppTypography.style(
                        fontSize: 12.5,
                        color: context.appTextPrimary,
                      ),
                    ),
                    if (state.lastSyncAtEpochSec != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Last synced: ${DateUtil.timeAgo(state.lastSyncAtEpochSec)}',
                        style: AppTypography.style(
                          fontSize: 11,
                          color: context.appTextMuted,
                        ),
                      ),
                    ],
                    if (state.pendingQueue.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final task in state.pendingQueue.take(5))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${task.isDelete ? 'Delete' : 'Update'} ${task.title ?? '#${task.malId}'} (${task.mediaType})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.style(
                              fontSize: 11.5,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: state.isSyncingQueue
                                  ? null
                                  : () async {
                                      final messenger =
                                          ScaffoldMessenger.of(context);
                                      final res = await controller
                                          .retryPendingQueue();
                                      messenger
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Synced ${res.synced}, failed ${res.failed}',
                                            ),
                                          ),
                                        );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _malBlue,
                                foregroundColor: Colors.white,
                              ),
                              icon: state.isSyncingQueue
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.sync_rounded, size: 17),
                              label: const Text('Retry Sync Now'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: state.isSyncingQueue
                                ? null
                                : () => controller.clearPendingQueue(),
                            child: Text(
                              'Clear',
                              style: TextStyle(color: context.appTextMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // 5. MAL Tools (Sync Center & Library/Search)
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                    child: Text(
                      'MAL TOOLS',
                      style: AppTypography.style(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: context.appTextMuted,
                      ),
                    ),
                  ),
                  if (state.isConnected) ...[
                    ListTile(
                      key: const ValueKey('mal_open_sync_center_tile'),
                      leading: const Icon(
                        Icons.compare_arrows_rounded,
                        color: _malBlue,
                      ),
                      title: Text(
                        'Sync Center (Diff / Import / Export)',
                        style: AppTypography.style(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.appTextPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Compare AniList & MAL lists, resolve conflicts, import/export',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: context.appTextMuted,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MalSyncCenterScreen(),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: cardBorder),
                  ],
                  ListTile(
                    key: const ValueKey('mal_open_catalog_tile'),
                    leading: const Icon(
                      Icons.manage_search_rounded,
                      color: _malBlue,
                    ),
                    title: Text(
                      'MAL Library & Search',
                      style: AppTypography.style(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.appTextPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'Browse your MAL list & search MAL-only titles like Gensou Mangekyou',
                      style: AppTypography.style(
                        fontSize: 11.5,
                        color: context.appTextSecondary,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.appTextMuted,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MalCatalogScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: cardBg.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cardBorder),
            ),
            child: Text(
              'Note: AniList always remains your main database. Titles without a MAL ID are skipped safely without blocking AniList updates, and you can track MAL-only titles directly via MAL Library & Search or Sync Center.',
              style: AppTypography.style(
                fontSize: 11.5,
                height: 1.4,
                color: context.appTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
