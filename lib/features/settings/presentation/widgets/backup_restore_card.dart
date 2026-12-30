import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/services/app_info_service.dart';
import '../../../../core/settings/content_settings_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../notifications/presentation/notification_settings_provider.dart';
import '../../../oath/presentation/oath_provider.dart';
import '../../data/local_backup_service.dart';
import 'backup_preview_sheet.dart';

class BackupRestoreCard extends ConsumerStatefulWidget {
  const BackupRestoreCard({super.key});

  @override
  ConsumerState<BackupRestoreCard> createState() => _BackupRestoreCardState();
}

class _BackupRestoreCardState extends ConsumerState<BackupRestoreCard> {
  bool _isBusy = false;

  String _buildBackupJson() {
    final oathState = ref.read(oathControllerProvider);
    final themeMode = ref.read(themeModeProvider);
    final heroine = ref.read(yuyuyuHeroineProvider);
    final pripriAgent = ref.read(pripriAgentProvider);
    final madokaChar = ref.read(madokaCharacterProvider);
    final visualSettings = ref.read(yuyuyuVisualSettingsProvider);
    final titleLanguage = ref.read(titleLanguageProvider);
    final displayAdult = ref.read(adultContentProvider);
    final notif = ref.read(notificationSettingsProvider);
    final appVersion = ref.read(appVersionProvider).valueOrNull ??
        ApiConstants.appVersionFallback;

    final data = MankaiBackupData(
      exportedAt: DateTime.now().toUtc(),
      appVersion: appVersion,
      oaths: oathState.oaths,
      primaryOathCharacterId: oathState.primaryCharacterId,
      preferences: MankaiBackupPreferences(
        themeMode: themeMode.name,
        yuyuyuHeroineId: heroine.id,
        pripriAgentId: pripriAgent.id,
        madokaCharacterId: madokaChar.id,
        yuyuyuAmbientWallpaper: visualSettings.ambientWallpaper,
        yuyuyuSubtlePetals: visualSettings.subtlePetals,
        titleLanguage: titleLanguage,
        displayAdultContent: displayAdult,
        notifAiringReminders: notif.airingReminders,
        notifAiringLeadMinutes: notif.airingLeadMinutes,
        notifAnilistInbox: notif.anilistInbox,
        notifInboxReplies: notif.inboxReplies,
        notifInboxSocial: notif.inboxSocial,
        notifInboxAiring: notif.inboxAiring,
        notifCheckIntervalMinutes: notif.checkIntervalMinutes,
      ),
    );
    return LocalBackupService.encodeBackup(data);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.statusDropped : null,
      ),
    );
  }

  Future<void> _exportFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final json = _buildBackupJson();
      final saved = await LocalBackupService.saveBackupFile(
        fileName: LocalBackupService.defaultBackupFileName(),
        jsonContent: json,
      );
      if (saved == true) {
        _showSnack('Backup saved successfully!');
      } else if (saved == null) {
        await Clipboard.setData(ClipboardData(text: json));
        _showSnack('File picker unavailable — backup JSON copied to clipboard.');
      }
    } on LocalBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('Failed to export backup: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyJson() async {
    try {
      final json = _buildBackupJson();
      await Clipboard.setData(ClipboardData(text: json));
      _showSnack('Backup JSON copied to clipboard (no login tokens included).');
    } catch (e) {
      _showSnack('Failed to copy backup: $e', isError: true);
    }
  }

  Future<void> _importFromRawJson(String rawJson) async {
    final MankaiBackupData backup;
    try {
      backup = LocalBackupService.decodeAndValidate(rawJson);
    } on LocalBackupException catch (e) {
      _showSnack(e.message, isError: true);
      return;
    }

    if (!mounted) return;
    final existingCount = ref.read(oathControllerProvider).oaths.length;
    final selection = await BackupPreviewSheet.show(
      context,
      backup: backup,
      existingOathCount: existingCount,
    );
    if (selection == null || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final oathResult = await ref.read(oathControllerProvider.notifier).restoreOaths(
            oaths: backup.oaths,
            primaryCharacterId: backup.primaryOathCharacterId,
            replaceExisting: selection.replaceOaths,
          );

      if (selection.restorePreferences) {
        final prefs = backup.preferences;
        final mode = AppThemeMode.values.firstWhere(
          (m) => m.name == prefs.themeMode,
          orElse: () => AppThemeMode.yuyuyu,
        );
        ref.read(themeModeProvider.notifier).setThemeMode(mode);
        ref
            .read(yuyuyuHeroineProvider.notifier)
            .setHeroine(YuYuYuAssets.byId(prefs.yuyuyuHeroineId));
        ref
            .read(pripriAgentProvider.notifier)
            .setAgent(PriPriAssets.byId(prefs.pripriAgentId));
        ref
            .read(madokaCharacterProvider.notifier)
            .setCharacter(MadokaAssets.byId(prefs.madokaCharacterId));
        ref.read(yuyuyuVisualSettingsProvider.notifier).applySettings(
              YuYuYuVisualSettings(
                ambientWallpaper: prefs.yuyuyuAmbientWallpaper,
                subtlePetals: prefs.yuyuyuSubtlePetals,
              ),
            );

        await ref
            .read(notificationSettingsProvider.notifier)
            .applyBackupPreferences(
              airingReminders: prefs.notifAiringReminders,
              airingLeadMinutes: prefs.notifAiringLeadMinutes,
              anilistInbox: prefs.notifAnilistInbox,
              inboxReplies: prefs.notifInboxReplies,
              inboxSocial: prefs.notifInboxSocial,
              inboxAiring: prefs.notifInboxAiring,
              checkIntervalMinutes: prefs.notifCheckIntervalMinutes,
            );

        // Sync content prefs non-fatally if offline.
        unawaited(
          ref.read(titleLanguageProvider.notifier).setTitleLanguage(prefs.titleLanguage),
        );
        unawaited(
          ref.read(adultContentProvider.notifier).setAdultContent(prefs.displayAdultContent),
        );
      }

      final modeText = selection.replaceOaths
          ? 'replaced (${oathResult.totalCount} total)'
          : '+${oathResult.addedCount} added (${oathResult.totalCount} total)';
      _showSnack('Backup restored: Oaths $modeText.');
    } catch (e) {
      _showSnack('Restore failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _importFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    String? raw;
    try {
      raw = await LocalBackupService.pickBackupFile();
    } on LocalBackupException catch (e) {
      _showSnack(e.message, isError: true);
      return;
    } catch (e) {
      _showSnack('Failed to read backup file: $e', isError: true);
      return;
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
    if (raw == null || raw.trim().isEmpty) return;
    await _importFromRawJson(raw);
  }

  Future<void> _openPasteDialog() async {
    final controller = TextEditingController();
    final pasted = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(
          'Paste Backup JSON',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Paste JSON exported from Mankai to preview and restore.',
              style: TextStyle(
                fontSize: 12,
                color: dialogCtx.appTextSecondary,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 6,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: '{"app": "Mankai", "schemaVersion": 1, ...}',
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  if (clip?.text != null) {
                    controller.text = clip!.text!;
                  }
                },
                icon: const Icon(Icons.content_paste_rounded, size: 16),
                label: const Text('Paste from Clipboard'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(controller.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: dialogCtx.appAccent,
              foregroundColor: AppColors.foregroundOn(dialogCtx.appAccent),
            ),
            child: const Text(
              'Preview',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (pasted == null || pasted.trim().isEmpty) return;
    await _importFromRawJson(pasted);
  }

  @override
  Widget build(BuildContext context) {
    final oathCount = ref.watch(oathControllerProvider).oaths.length;
    final accent = context.appAccent;
    final onAccent = AppColors.foregroundOn(accent);
    final isDark = context.isDark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.backup_rounded, color: accent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Local Backup & Restore',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
              ),
              if (_isBusy)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$oathCount Oath(s) • Theme, Companion, content & alert prefs (no login tokens)',
            style: TextStyle(
              fontSize: 11.5,
              color: context.appTextSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isBusy ? null : _exportFile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: const Text(
                    'Export File',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : _importFile,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.appTextPrimary,
                    side: BorderSide(color: context.appBorder),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined, size: 16),
                  label: const Text(
                    'Import File',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            runSpacing: 2,
            children: [
              TextButton.icon(
                onPressed: _isBusy ? null : _copyJson,
                style: TextButton.styleFrom(
                  foregroundColor: context.appTextSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text(
                  'Copy JSON',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: _isBusy ? null : _openPasteDialog,
                style: TextButton.styleFrom(
                  foregroundColor: context.appTextSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.content_paste_rounded, size: 14),
                label: const Text(
                  'Paste JSON',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
