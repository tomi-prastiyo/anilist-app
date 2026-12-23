import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/app_info_service.dart';
import '../../../../core/utils/date_util.dart';
import '../../data/github_update_service.dart';
import '../github_update_controller.dart';
import 'update_available_sheet.dart';

class UpdateCheckerSection extends ConsumerWidget {
  const UpdateCheckerSection({super.key});

  String _subtitleForState(GitHubUpdateState state) {
    switch (state.status) {
      case UpdateCheckStatus.checking:
        return 'Checking GitHub Releases...';
      case UpdateCheckStatus.updateAvailable:
        final tag = state.latestRelease?.tagName ?? '';
        return 'New release available: $tag';
      case UpdateCheckStatus.rateLimited:
        return 'GitHub rate limit reached';
      case UpdateCheckStatus.error:
        return state.errorMessage ?? 'Could not check for updates';
      case UpdateCheckStatus.upToDate:
        if (state.lastCheckedAtEpochSec != null) {
          return 'Up to date • ${DateUtil.timeAgo(state.lastCheckedAtEpochSec)}';
        }
        return 'Up to date';
      case UpdateCheckStatus.idle:
        if (state.lastCheckedAtEpochSec != null) {
          return 'Last checked ${DateUtil.timeAgo(state.lastCheckedAtEpochSec)}';
        }
        return 'Via GitHub Releases';
    }
  }

  Future<void> _handleCheckTap(BuildContext context, WidgetRef ref) async {
    final updateState = ref.read(githubUpdateControllerProvider);
    final currentVersion = ref.read(appVersionProvider).valueOrNull ??
        ApiConstants.appVersionFallback;

    if (updateState.status == UpdateCheckStatus.updateAvailable &&
        updateState.latestRelease != null) {
      await UpdateAvailableSheet.show(
        context,
        currentVersion: currentVersion,
        release: updateState.latestRelease!,
        onSkipVersion: () => ref
            .read(githubUpdateControllerProvider.notifier)
            .skipReleaseTag(updateState.latestRelease!.tagName),
      );
      return;
    }

    final result = await ref
        .read(githubUpdateControllerProvider.notifier)
        .checkForUpdates(force: true, currentVersionOverride: currentVersion);
    if (!context.mounted) return;

    if (result.status == UpdateCheckStatus.updateAvailable &&
        result.release != null) {
      await UpdateAvailableSheet.show(
        context,
        currentVersion: currentVersion,
        release: result.release!,
        onSkipVersion: () => ref
            .read(githubUpdateControllerProvider.notifier)
            .skipReleaseTag(result.release!.tagName),
      );
      return;
    }

    if (result.status == UpdateCheckStatus.upToDate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "You're on the latest version (v${GitHubUpdateService.normalizeVersion(currentVersion)})!",
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.errorMessage ?? 'Unable to check GitHub Releases.',
        ),
        action: SnackBarAction(
          label: 'Releases',
          textColor: context.appAccent,
          onPressed: () {
            launchUrl(
              Uri.parse(ApiConstants.githubReleasesUrl),
              mode: LaunchMode.externalApplication,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(githubUpdateControllerProvider);
    final isChecking = updateState.status == UpdateCheckStatus.checking;
    final hasUpdate = updateState.status == UpdateCheckStatus.updateAvailable &&
        updateState.latestRelease != null;
    final accent = context.appAccent;
    final textSecondary = context.appTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Divider(color: context.appBorder, height: 1),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'App Updates',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitleForState(updateState),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: hasUpdate ? accent : textSecondary,
                      fontWeight: hasUpdate ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: isChecking ? null : () => _handleCheckTap(context, ref),
              style: ElevatedButton.styleFrom(
                backgroundColor: hasUpdate ? accent : context.appInputSurface,
                foregroundColor:
                    hasUpdate ? AppColors.foregroundOn(accent) : accent,
                elevation: 0,
                side: hasUpdate
                    ? BorderSide.none
                    : BorderSide(color: context.appBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: isChecking
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    )
                  : Icon(
                      hasUpdate
                          ? Icons.download_rounded
                          : Icons.refresh_rounded,
                      size: 16,
                    ),
              label: Text(
                hasUpdate ? 'View' : 'Check',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Auto-check GitHub Releases (24h)',
                style: TextStyle(
                  fontSize: 12.5,
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Switch.adaptive(
              value: updateState.autoCheckEnabled,
              activeThumbColor: accent,
              activeTrackColor: accent.withValues(alpha: 0.38),
              onChanged: (val) => ref
                  .read(githubUpdateControllerProvider.notifier)
                  .setAutoCheckEnabled(val),
            ),
          ],
        ),
      ],
    );
  }
}
