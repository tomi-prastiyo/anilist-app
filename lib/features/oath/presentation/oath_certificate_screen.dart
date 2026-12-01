import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/yuyuyu_assets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../character_staff/presentation/character_detail_screen.dart';
import '../../wrapped/data/wrapped_export_service.dart';
import '../domain/oath_model.dart';
import 'oath_provider.dart';
import 'widgets/mankai_oath_certificate_card.dart';
import 'widgets/oath_ceremony_sheet.dart';

/// Displays sealed Mankai Oath certificates with PNG Save & Share.
class OathCertificateScreen extends ConsumerStatefulWidget {
  final int? initialCharacterId;

  const OathCertificateScreen({super.key, this.initialCharacterId});

  @override
  ConsumerState<OathCertificateScreen> createState() =>
      _OathCertificateScreenState();
}

class _OathCertificateScreenState extends ConsumerState<OathCertificateScreen> {
  final GlobalKey _certificateKey = GlobalKey();
  int? _selectedCharacterId;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _selectedCharacterId = widget.initialCharacterId;
  }

  CharacterOath? _resolveActiveOath(OathState oathState) {
    if (oathState.oaths.isEmpty) return null;
    if (_selectedCharacterId != null) {
      final found = oathState.oathFor(_selectedCharacterId!);
      if (found != null) return found;
    }
    return oathState.primaryOath;
  }

  Future<void> _exportCertificate(
    CharacterOath oath, {
    required bool share,
  }) async {
    if (_isExporting) return;
    HapticFeedback.lightImpact();
    setState(() => _isExporting = true);
    try {
      final bytes = await WrappedExportService.captureBoundaryPng(
        _certificateKey,
        pixelRatio: 2.5,
      );
      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Certificate is not ready yet. Please try again.'),
            ),
          );
        }
        return;
      }

      final fileName = 'Mankai_Oath_${oath.characterId}.png';
      if (share) {
        final shared = await WrappedExportService.sharePng(
          bytes: bytes,
          fileName: fileName,
          caption:
              'Mankai Sacred Oath — ${oath.characterName} (Day ${oath.daysTogether()})',
        );
        if (mounted && !shared) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open Share Sheet.')),
          );
        }
      } else {
        final savedPath = await WrappedExportService.savePngToGallery(
          bytes: bytes,
          fileName: fileName,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                savedPath != null && savedPath.isNotEmpty
                    ? 'Certificate saved to Gallery!'
                    : 'Saved certificate image.',
              ),
              backgroundColor: AppColors.scoreHigh,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppColors.statusBehind,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _confirmDissolve(CharacterOath oath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appSurface,
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadius16),
        title: const Text(
          'End Oath?',
          style: TextStyle(fontFamily: 'Overpass', fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Dissolve your local Mankai Oath with ${oath.characterName}? This frees up your Promise Ring slot.',
          style: TextStyle(
            fontFamily: 'Overpass',
            color: context.appTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDropped,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('End Oath'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(oathControllerProvider.notifier)
          .dissolveOath(oath.characterId);
      if (mounted) {
        setState(() => _selectedCharacterId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final oathState = ref.watch(oathControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final authUser = authState is Authenticated ? authState.user : null;
    final completedCount = ref.watch(oathCompletedMediaCountProvider);
    final activeOath = _resolveActiveOath(oathState);

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: const Text('Mankai Oath'),
        actions: [
          if (activeOath != null && oathState.oaths.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: TextButton.icon(
                onPressed: activeOath.characterId == oathState.primaryCharacterId
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(oathControllerProvider.notifier)
                            .setPrimary(activeOath.characterId);
                      },
                icon: Icon(
                  activeOath.characterId == oathState.primaryCharacterId
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 16,
                  color: YuYuYuAssets.shinjuGold,
                ),
                label: Text(
                  activeOath.characterId == oathState.primaryCharacterId
                      ? 'Soulmate'
                      : 'Set as Soulmate',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: YuYuYuAssets.shinjuGold,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: activeOath == null
          ? _buildEmptyState(context)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
              children: [
                if (oathState.oaths.length > 1) ...[
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: oathState.oaths.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = oathState.oaths[index];
                        final selected =
                            item.characterId == activeOath.characterId;
                        final accent = item.ringStyle.primaryColor;
                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                                () => _selectedCharacterId = item.characterId);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? accent.withValues(alpha: 0.2)
                                  : context.appSurface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected ? accent : context.appBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.ringStyle.icon,
                                    size: 14, color: accent),
                                const SizedBox(width: 6),
                                Text(
                                  item.characterName,
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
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
                  const SizedBox(height: 14),
                ],

                // Luxury Landscape Certificate (HD Exportable PNG via RepaintBoundary)
                GestureDetector(
                  onTap: () => _openZoomPreview(
                    context,
                    oath: activeOath,
                    userAvatarUrl: authUser?.avatarUrl,
                    fallbackUserName: authUser?.name ?? 'Hero Club Member',
                    completedMediaEstimate: (completedCount ~/ 12).clamp(1, 5),
                  ),
                  child: AspectRatio(
                    aspectRatio: MankaiOathCertificateCard.canvasWidth /
                        MankaiOathCertificateCard.canvasHeight,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: RepaintBoundary(
                        key: _certificateKey,
                        child: MankaiOathCertificateCard(
                          oath: activeOath,
                          userAvatarUrl: authUser?.avatarUrl,
                          fallbackUserName:
                              authUser?.name ?? 'Hero Club Member',
                          completedMediaEstimate:
                              (completedCount ~/ 12).clamp(1, 5),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.zoom_in_rounded,
                      size: 13.5,
                      color: context.appTextMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Tap certificate to preview fullscreen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.appTextMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Primary Export Buttons (Save PNG & Share)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () =>
                                _exportCertificate(activeOath, share: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeOath.ringStyle.primaryColor,
                          foregroundColor:
                              activeOath.ringStyle.primaryColor.computeLuminance() >
                                      0.55
                                  ? Colors.black
                                  : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.borderRadius12,
                          ),
                        ),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text(
                          'Save PNG',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () => _exportCertificate(activeOath, share: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: YuYuYuAssets.shinjuGold,
                          side: BorderSide(
                            color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.65),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.borderRadius12,
                          ),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text(
                          'Share',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Secondary Actions: Edit, Character Page, End Oath
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    borderRadius: AppSpacing.borderRadius12,
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () async {
                            await OathCeremonySheet.show(
                              context,
                              characterId: activeOath.characterId,
                              characterName: activeOath.characterName,
                              characterNativeName:
                                  activeOath.characterNativeName,
                              characterImageUrl: activeOath.characterImageUrl,
                              primaryMediaTitle: activeOath.primaryMediaTitle,
                              birthMonth: activeOath.birthMonth,
                              birthDay: activeOath.birthDay,
                              characterGender: activeOath.characterGender,
                              existingOath: activeOath,
                            );
                          },
                          icon: const Icon(Icons.edit_rounded, size: 16),
                          label: const Text(
                            'Edit Vow',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CharacterDetailScreen(
                                  characterId: activeOath.characterId,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_outline_rounded,
                              size: 16),
                          label: const Text(
                            'Character',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _confirmDissolve(activeOath),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.statusDropped,
                          ),
                          icon: const Icon(Icons.heart_broken_outlined,
                              size: 16),
                          label: const Text(
                            'End Oath',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.appAccent.withValues(alpha: 0.14),
                  border: Border.all(
                    color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.diamond_outlined,
                  color: context.appAccent,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'No Mankai Oath Sealed Yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: context.appTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Open any character profile and tap "Mankai Oath" to customize a promise ring and create your Oath Certificate.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 12.5,
                  height: 1.45,
                  color: context.appTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  void _openZoomPreview(
    BuildContext context, {
    required CharacterOath oath,
    required String? userAvatarUrl,
    required String fallbackUserName,
    required int completedMediaEstimate,
  }) {
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 3.5,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AspectRatio(
                      aspectRatio: MankaiOathCertificateCard.canvasWidth /
                          MankaiOathCertificateCard.canvasHeight,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: MankaiOathCertificateCard(
                          oath: oath,
                          userAvatarUrl: userAvatarUrl,
                          fallbackUserName: fallbackUserName,
                          completedMediaEstimate: completedMediaEstimate,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 12,
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close preview',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
