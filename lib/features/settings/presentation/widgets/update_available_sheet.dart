import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../data/github_update_service.dart';

class UpdateAvailableSheet extends StatelessWidget {
  final String currentVersion;
  final GitHubReleaseInfo release;
  final VoidCallback? onSkipVersion;

  const UpdateAvailableSheet({
    super.key,
    required this.currentVersion,
    required this.release,
    this.onSkipVersion,
  });

  static Future<void> show(
    BuildContext context, {
    required String currentVersion,
    required GitHubReleaseInfo release,
    VoidCallback? onSkipVersion,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UpdateAvailableSheet(
        currentVersion: currentVersion,
        release: release,
        onSkipVersion: onSkipVersion,
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open download link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final onAccent = AppColors.foregroundOn(accent);
    final normalizedCurrent = GitHubUpdateService.normalizeVersion(currentVersion);
    final publishedText = release.publishedAt != null
        ? DateFormat('MMM d, yyyy').format(release.publishedAt!.toLocal())
        : null;
    final changelog = release.body.trim().isNotEmpty
        ? release.body.trim()
        : 'No release notes provided for this version.';

    return MankaiBottomSheet(
      maxHeightFraction: 0.85,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(Icons.system_update_rounded, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update Available',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      release.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.appTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MetaChip(
                icon: Icons.upgrade_rounded,
                label: 'v$normalizedCurrent → ${release.tagName}',
                color: accent,
              ),
              if (release.formattedApkSize != null)
                _MetaChip(
                  icon: Icons.android_rounded,
                  label: release.formattedApkSize!,
                  color: context.appTextSecondary,
                ),
              if (publishedText != null)
                _MetaChip(
                  icon: Icons.calendar_today_rounded,
                  label: publishedText,
                  color: context.appTextSecondary,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(minHeight: 80, maxHeight: 320),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.appInputSurface,
                borderRadius: AppSpacing.borderRadius12,
                border: Border.all(color: context.appBorder),
              ),
              child: SingleChildScrollView(
                child: MarkdownBody(
                  data: changelog,
                  selectable: true,
                  onTapLink: (_, href, _) {
                    if (href != null) _openUrl(context, href);
                  },
                  styleSheet: MarkdownStyleSheet(
                    p: TextStyle(
                      fontSize: 13,
                      color: context.appTextPrimary,
                      height: 1.45,
                    ),
                    h1: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                    h2: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                    h3: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                    listBullet: TextStyle(
                      fontSize: 13,
                      color: context.appTextSecondary,
                    ),
                    code: TextStyle(
                      fontSize: 12,
                      color: accent,
                      backgroundColor: context.appSurface,
                    ),
                    blockquoteDecoration: BoxDecoration(
                      border: Border(left: BorderSide(color: accent, width: 3)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _openUrl(context, release.primaryDownloadUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.borderRadius12,
              ),
            ),
            icon: const Icon(Icons.download_rounded, size: 19),
            label: Text(
              release.apkName != null ? 'Download APK' : 'Open Release Page',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openUrl(context, release.htmlUrl),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.appTextPrimary,
                    side: BorderSide(color: context.appBorder),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadius12,
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text(
                    'View on GitHub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (onSkipVersion != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    onSkipVersion!();
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.appTextSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
