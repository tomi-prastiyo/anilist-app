import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../data/local_backup_service.dart';

class BackupRestoreSelection {
  final bool replaceOaths;
  final bool restorePreferences;

  const BackupRestoreSelection({
    required this.replaceOaths,
    required this.restorePreferences,
  });
}

class BackupPreviewSheet extends StatefulWidget {
  final MankaiBackupData backup;
  final int existingOathCount;

  const BackupPreviewSheet({
    super.key,
    required this.backup,
    required this.existingOathCount,
  });

  static Future<BackupRestoreSelection?> show(
    BuildContext context, {
    required MankaiBackupData backup,
    required int existingOathCount,
  }) {
    return showModalBottomSheet<BackupRestoreSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BackupPreviewSheet(
        backup: backup,
        existingOathCount: existingOathCount,
      ),
    );
  }

  @override
  State<BackupPreviewSheet> createState() => _BackupPreviewSheetState();
}

class _BackupPreviewSheetState extends State<BackupPreviewSheet> {
  bool _replaceOaths = false;
  bool _restorePreferences = true;

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final onAccent = AppColors.foregroundOn(accent);
    final backup = widget.backup;
    final exportedStr =
        DateFormat('MMM d, yyyy • h:mm a').format(backup.exportedAt.toLocal());
    final heroine = YuYuYuAssets.byId(backup.preferences.yuyuyuHeroineId);
    final pripriAgent = PriPriAssets.byId(backup.preferences.pripriAgentId);
    final madokaChar = MadokaAssets.byId(backup.preferences.madokaCharacterId);
    final themeLabel = backup.preferences.themeMode == 'yuyuyu'
        ? 'YuYuYu (${heroine.shortName})'
        : backup.preferences.themeMode == 'princessPrincipal'
            ? 'Princess Principal (${pripriAgent.shortName})'
            : backup.preferences.themeMode == 'madoka'
                ? 'Madoka☆Magica (${madokaChar.shortName})'
                : backup.preferences.themeMode[0].toUpperCase() +
                    backup.preferences.themeMode.substring(1);

    return MankaiBottomSheet(
      maxHeightFraction: 0.85,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: SingleChildScrollView(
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
                  child: Icon(Icons.restore_rounded, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Restore Backup',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: context.appTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'From v${backup.appVersion} • $exportedStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.appInputSurface,
                borderRadius: AppSpacing.borderRadius12,
                border: Border.all(color: context.appBorder),
              ),
              child: Column(
                children: [
                  _PreviewRow(
                    label: 'Character Oaths',
                    value: backup.oaths.isEmpty
                        ? 'None'
                        : '${backup.oaths.length} saved${backup.primaryOath != null ? ' (Soulmate: ${backup.primaryOath!.characterName})' : ''}',
                  ),
                  const SizedBox(height: 8),
                  _PreviewRow(label: 'Theme', value: themeLabel),
                  const SizedBox(height: 8),
                  _PreviewRow(
                    label: 'Content Prefs',
                    value:
                        '${backup.preferences.titleLanguage} • 18+: ${backup.preferences.displayAdultContent ? 'On' : 'Off'}',
                  ),
                  const SizedBox(height: 8),
                  _PreviewRow(
                    label: 'Notification Prefs',
                    value:
                        'Airing: ${backup.preferences.notifAiringReminders ? 'On' : 'Off'} • Inbox: ${backup.preferences.notifAnilistInbox ? 'On' : 'Off'}',
                  ),
                ],
              ),
            ),
            if (backup.skippedInvalidOathCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.scoreMedium.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.scoreMedium.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '${backup.skippedInvalidOathCount} corrupted Oath entry(s) were skipped during validation.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.scoreMedium,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'OATH RESTORE MODE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: context.appTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ModeOption(
                    title: 'Merge Oaths',
                    subtitle: 'Keep existing & add new',
                    selected: !_replaceOaths,
                    accent: accent,
                    onTap: () => setState(() => _replaceOaths = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeOption(
                    title: 'Replace All',
                    subtitle: 'Overwrite local Oaths',
                    selected: _replaceOaths,
                    accent: AppColors.statusDropped,
                    onTap: () => setState(() => _replaceOaths = true),
                  ),
                ),
              ],
            ),
            if (_replaceOaths && widget.existingOathCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Warning: ${widget.existingOathCount} existing local Oath(s) will be replaced by this backup.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.statusDropped,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: context.appInputSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.appBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Restore Theme & Preferences',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Theme, Heroine, language, 18+ & alert filters',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _restorePreferences,
                    activeThumbColor: accent,
                    activeTrackColor: accent.withValues(alpha: 0.38),
                    onChanged: (v) => setState(() => _restorePreferences = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop(
                  BackupRestoreSelection(
                    replaceOaths: _replaceOaths,
                    restorePreferences: _restorePreferences,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _replaceOaths ? AppColors.statusDropped : accent,
                foregroundColor:
                    _replaceOaths ? Colors.white : onAccent,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadius12,
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
              label: const Text(
                'Restore Backup',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.appTextSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreviewRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.appTextSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: context.appTextPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ModeOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : context.appInputSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : context.appBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? accent : context.appTextPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
