import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../domain/oath_model.dart';
import '../oath_provider.dart';

/// Modal bottom sheet to propose, customize ring & vow, and seal a Character Oath.
class OathCeremonySheet extends ConsumerStatefulWidget {
  final int characterId;
  final String characterName;
  final String? characterNativeName;
  final String? characterImageUrl;
  final String? primaryMediaTitle;
  final int? birthMonth;
  final int? birthDay;
  final String? characterGender;
  final CharacterOath? existingOath;

  const OathCeremonySheet({
    super.key,
    required this.characterId,
    required this.characterName,
    this.characterNativeName,
    this.characterImageUrl,
    this.primaryMediaTitle,
    this.birthMonth,
    this.birthDay,
    this.characterGender,
    this.existingOath,
  });

  static Future<CharacterOath?> show(
    BuildContext context, {
    required int characterId,
    required String characterName,
    String? characterNativeName,
    String? characterImageUrl,
    String? primaryMediaTitle,
    int? birthMonth,
    int? birthDay,
    String? characterGender,
    CharacterOath? existingOath,
  }) {
    return showModalBottomSheet<CharacterOath>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OathCeremonySheet(
        characterId: characterId,
        characterName: characterName,
        characterNativeName: characterNativeName,
        characterImageUrl: characterImageUrl,
        primaryMediaTitle: primaryMediaTitle,
        birthMonth: birthMonth,
        birthDay: birthDay,
        characterGender: characterGender,
        existingOath: existingOath,
      ),
    );
  }

  @override
  ConsumerState<OathCeremonySheet> createState() => _OathCeremonySheetState();
}

class _OathCeremonySheetState extends ConsumerState<OathCeremonySheet>
    with SingleTickerProviderStateMixin {
  static const List<String> _vowPresets = [
    'Always by my side through every episode.',
    'In full bloom, forever yours.',
    'You’re likely to succeed if you try!',
  ];

  late OathCertificateStyle _selectedStyle;
  late OathRingStyle _selectedRing;
  bool _hasManuallyPickedRing = false;
  late TextEditingController _nameController;
  late TextEditingController _vowController;
  late AnimationController _sealController;
  bool _isSealing = false;
  bool _sealedDone = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingOath;
    if (existing != null) {
      _selectedStyle = existing.certificateStyle;
      _selectedRing = existing.ringStyle;
      _hasManuallyPickedRing = true;
    } else {
      _selectedStyle = OathCertificateStyle.fromAniListGender(widget.characterGender);
      _selectedRing = _selectedStyle.defaultRingStyle;
    }

    final authState = ref.read(authControllerProvider);
    final defaultPartner = existing?.partnerNickname?.isNotEmpty == true
        ? existing!.partnerNickname!
        : (authState is Authenticated && authState.user.name.trim().isNotEmpty
            ? authState.user.name.trim()
            : 'Hero Club Member');

    _nameController = TextEditingController(text: defaultPartner);
    _vowController = TextEditingController(
      text: existing?.vowMessage ?? _vowPresets.first,
    );
    _sealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _sealController.dispose();
    _nameController.dispose();
    _vowController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSealing) return;
    HapticFeedback.mediumImpact();

    final nickname = _nameController.text.trim().isEmpty
        ? 'Hero Club Member'
        : _nameController.text.trim();
    final vow = _vowController.text.trim().isEmpty
        ? _vowPresets.first
        : _vowController.text.trim();

    setState(() => _isSealing = true);
    final notifier = ref.read(oathControllerProvider.notifier);

    CharacterOath result;
    if (widget.existingOath != null) {
      await notifier.updateOath(
        widget.characterId,
        certificateStyle: _selectedStyle,
        ringStyle: _selectedRing,
        vowMessage: vow,
        partnerNickname: nickname,
      );
      result = widget.existingOath!.copyWith(
        certificateStyle: _selectedStyle,
        ringStyle: _selectedRing,
        vowMessage: vow,
        partnerNickname: nickname,
      );
    } else {
      result = CharacterOath(
        characterId: widget.characterId,
        characterName: widget.characterName,
        characterNativeName: widget.characterNativeName,
        characterImageUrl: widget.characterImageUrl,
        primaryMediaTitle: widget.primaryMediaTitle,
        birthMonth: widget.birthMonth,
        birthDay: widget.birthDay,
        characterGender: widget.characterGender,
        certificateStyle: _selectedStyle,
        ringStyle: _selectedRing,
        vowMessage: vow,
        marriedAt: DateTime.now(),
        partnerNickname: nickname,
      );
      await notifier.marry(result);
    }

    if (!mounted) return;
    setState(() => _sealedDone = true);
    await _sealController.forward(from: 0);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final oathState = ref.watch(oathControllerProvider);
    final summary = ref.watch(oathAniListSummaryProvider);
    final isLoadingCount = ref.watch(oathCompletedMediaLoadingProvider);
    final unlockedSlots =
        OathState.unlockedRingSlots(completedCount: summary.effectiveTotal);
    final usedSlots = oathState.oaths.length;
    final isEditing = widget.existingOath != null;
    final needsSlotUnlock = !isEditing && usedSlots >= unlockedSlots;

    final ringColor = _selectedRing.primaryColor;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: ringColor.withValues(alpha: 0.35)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: _sealedDone
          ? _buildCeremonySuccessView(context, ringColor)
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.appTextMuted.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Character header with glowing ring emblem
                  Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: ringColor, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: ringColor.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: widget.characterImageUrl != null &&
                                      widget.characterImageUrl!.isNotEmpty
                                  ? AppNetworkImage(
                                      imageUrl: widget.characterImageUrl,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: context.appCard,
                                      child: Icon(
                                        Icons.person_rounded,
                                        color: ringColor,
                                        size: 28,
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            right: -3,
                            bottom: -2,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: _selectedRing.secondaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: context.appSurface, width: 2),
                              ),
                              child: Icon(
                                _selectedRing.icon,
                                size: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'EDIT MANKAI OATH' : 'MANKAI PROMISE CEREMONY',
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                color: YuYuYuAssets.shinjuGold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.characterName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: context.appTextPrimary,
                              ),
                            ),
                            if (widget.primaryMediaTitle != null &&
                                widget.primaryMediaTitle!.isNotEmpty)
                              Text(
                                widget.primaryMediaTitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 12,
                                  color: context.appTextSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Ring Slot Bar (transparent progress + optional Unlimited toggle)
                  if (!isEditing) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: needsSlotUnlock
                            ? YuYuYuAssets.shinjuGold.withValues(alpha: 0.12)
                            : context.appCard,
                        borderRadius: AppSpacing.borderRadius12,
                        border: Border.all(
                          color: needsSlotUnlock
                              ? YuYuYuAssets.shinjuGold.withValues(alpha: 0.5)
                              : context.appBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            needsSlotUnlock
                                ? Icons.lock_outline_rounded
                                : Icons.diamond_outlined,
                            size: 16,
                            color: needsSlotUnlock ? YuYuYuAssets.shinjuGold : ringColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Promise Rings: $usedSlots / $unlockedSlots used',
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: context.appTextPrimary,
                                  ),
                                ),
                                Text(
                                  isLoadingCount
                                      ? 'Syncing your AniList completion & repeat count...'
                                      : (summary.totalRepeats > 0
                                          ? '${summary.uniqueCompleted} completed + ${summary.totalRepeats} repeats (${summary.effectiveTotal} total, +1 ring per 50).'
                                          : 'Based on ${summary.uniqueCompleted} completed AniList entries (+1 ring per 50).'),
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 10.5,
                                    color: context.appTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Certificate Style & Role',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                      ),
                      if (!isEditing &&
                          widget.characterGender != null &&
                          widget.characterGender!.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: ringColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ringColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            'AniList: ${widget.characterGender!.trim()}',
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: OathCertificateStyle.values.map((style) {
                      final selected = style == _selectedStyle;
                      final index = OathCertificateStyle.values.indexOf(style);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: index == 0 ? 0 : 4,
                            right:
                                index == OathCertificateStyle.values.length - 1
                                    ? 0
                                    : 4,
                          ),
                          child: InkWell(
                            borderRadius: AppSpacing.borderRadius12,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedStyle = style;
                                if (!isEditing && !_hasManuallyPickedRing) {
                                  _selectedRing = style.defaultRingStyle;
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? ringColor.withValues(alpha: 0.16)
                                    : context.appCard,
                                borderRadius: AppSpacing.borderRadius12,
                                border: Border.all(
                                  color: selected
                                      ? ringColor
                                      : context.appBorder,
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    style.icon,
                                    size: 19,
                                    color: selected
                                        ? ringColor
                                        : context.appTextSecondary,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    style.shortLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                  Text(
                                    style.styleLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.appTextMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'Select Promise Ring',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: OathRingStyle.values.map((style) {
                      final selected = style == _selectedRing;
                      final index = OathRingStyle.values.indexOf(style);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: index == 0 ? 0 : 4,
                            right: index == OathRingStyle.values.length - 1 ? 0 : 4,
                          ),
                          child: InkWell(
                            borderRadius: AppSpacing.borderRadius12,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedRing = style;
                                _hasManuallyPickedRing = true;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: selected ? style.badgeGradient : null,
                                color: selected ? null : context.appCard,
                                borderRadius: AppSpacing.borderRadius12,
                                border: Border.all(
                                  color: selected
                                      ? style.primaryColor
                                      : context.appBorder,
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    style.icon,
                                    size: 20,
                                    color: style.primaryColor,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    style.displayName,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Overpass',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? Colors.white
                                          : context.appTextPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'Your Name on Certificate',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _nameController,
                    maxLength: 32,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 13.5,
                      color: context.appTextPrimary,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Your display name...',
                      hintStyle: TextStyle(color: context.appTextMuted, fontSize: 13),
                      filled: true,
                      fillColor: context.appInputSurface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppSpacing.borderRadius12,
                        borderSide: BorderSide(color: context.appBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppSpacing.borderRadius12,
                        borderSide: BorderSide(color: ringColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    'Vow / Promise',
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _vowController,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: CharacterOath.maxVowLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 13,
                      color: context.appTextPrimary,
                    ),
                    decoration: InputDecoration(
                      counterStyle: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.appTextMuted,
                      ),
                      hintText:
                          'Write your promise (max ${CharacterOath.maxVowLength} chars)...',
                      hintStyle: TextStyle(color: context.appTextMuted, fontSize: 12.5),
                      filled: true,
                      fillColor: context.appInputSurface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppSpacing.borderRadius12,
                        borderSide: BorderSide(color: context.appBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppSpacing.borderRadius12,
                        borderSide: BorderSide(color: ringColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _vowPresets.map((preset) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _vowController.text = preset;
                          _vowController.selection =
                              TextSelection.collapsed(offset: preset.length);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.appCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: ringColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            preset,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: (needsSlotUnlock || _isSealing) ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ringColor,
                        disabledBackgroundColor: context.appCard,
                        foregroundColor:
                            ringColor.computeLuminance() > 0.55 ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        needsSlotUnlock
                            ? Icons.lock_rounded
                            : (isEditing
                                ? Icons.check_rounded
                                : Icons.favorite_rounded),
                        size: 18,
                      ),
                      label: Text(
                        needsSlotUnlock
                            ? 'Need More Completed Entries'
                            : (isEditing ? 'Save Changes' : 'Seal Oath'),
                        style: const TextStyle(
                          fontFamily: 'Overpass',
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCeremonySuccessView(BuildContext context, Color ringColor) {
    return AnimatedBuilder(
      animation: _sealController,
      builder: (context, _) {
        final t = Curves.easeOutBack.transform(_sealController.value.clamp(0.0, 1.0));
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 12),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      for (var i = 0; i < 6; i++)
                        Transform.translate(
                          offset: Offset(
                            math.cos((math.pi * 2 / 6) * i + t * 0.8) * (24 + t * 24),
                            math.sin((math.pi * 2 / 6) * i + t * 0.8) * (24 + t * 24),
                          ),
                          child: Opacity(
                            opacity: (1.0 - (t * 0.35)).clamp(0.0, 1.0),
                            child: Icon(
                              Icons.local_florist_rounded,
                              size: 16,
                              color: i.isEven
                                  ? ringColor
                                  : YuYuYuAssets.shinjuGold,
                            ),
                          ),
                        ),
                      Transform.scale(
                        scale: 0.75 + (t * 0.25),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ringColor.withValues(alpha: 0.16),
                            border: Border.all(
                              color: YuYuYuAssets.shinjuGold,
                              width: 2.5,
                            ),
                          ),
                          child: Icon(
                            _selectedRing.icon,
                            size: 34,
                            color: ringColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Oath Sealed!',
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You & ${widget.characterName} are now united under Mankai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12.5,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
