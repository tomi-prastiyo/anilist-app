import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../character_staff/presentation/character_detail_screen.dart';

/// Minimalist matte theatrical stage card shown at top of Home when the
/// *Madoka☆Magica: Walpurgis no Kaiten* theme is active (V3 Shattered Mirror).
class MadokaStageBanner extends ConsumerStatefulWidget {
  const MadokaStageBanner({super.key});

  @override
  ConsumerState<MadokaStageBanner> createState() => _MadokaStageBannerState();
}

class _MadokaStageBannerState extends ConsumerState<MadokaStageBanner> {
  bool _showSoulGemNote = false;
  String? _lastCharacterId;

  void _toggleSoulGemNote() {
    HapticFeedback.selectionClick();
    setState(() => _showSoulGemNote = !_showSoulGemNote);
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isMadoka) return const SizedBox.shrink();
    final character = ref.watch(madokaCharacterProvider);
    final inlineStatus = ref.watch(yuyuyuInlineStatusProvider);

    if (_lastCharacterId != character.id) {
      _lastCharacterId = character.id;
      _showSoulGemNote = false;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: MadokaAssets.kaitenCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: MadokaAssets.baroqueGold.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 2,
              color: character.accentColor.withValues(alpha: 0.85),
            ),
            SizedBox(
              height: 148,
              width: double.infinity,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: KeyedSubtree(
                        key: ValueKey(character.heroBackdropAsset),
                        child: MankaiBackdropImage(
                          assetPath: character.heroBackdropAsset,
                          alignment: const Alignment(0.18, -0.40),
                          cacheWidth: 1920,
                          scrimColors: [
                            MadokaAssets.kaitenBg.withValues(alpha: 0.08),
                            MadokaAssets.kaitenCard.withValues(alpha: 0.26),
                            MadokaAssets.kaitenCard.withValues(alpha: 0.94),
                            MadokaAssets.kaitenCard,
                          ],
                          scrimStops: const [0.0, 0.45, 0.85, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            MadokaAssets.kaitenCard.withValues(alpha: 0.90),
                            MadokaAssets.kaitenCard.withValues(alpha: 0.44),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.50, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: MadokaAssets.kaitenBg.withValues(alpha: 0.74),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: MadokaAssets.baroqueGold.withValues(alpha: 0.48),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MadokaSoulGemGlyph(
                            size: 10,
                            color: character.accentColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            character.stageCode,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: MadokaAssets.baroqueGoldSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    top: 0,
                    width: 136,
                    child: GestureDetector(
                      key: const ValueKey('madoka_character_art_tap'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleSoulGemNote,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 138,
                    top: 34,
                    bottom: 10,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(context).push(
                        AppPageRoute(
                          page: CharacterDetailScreen(
                            characterId: character.characterId,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'WALPURGIS NO KAITEN',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.65,
                                color: MadokaAssets.velvetSecondary
                                    .withValues(alpha: 0.88),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              character.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: MadokaAssets.velvetPrimary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              character.roleTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: character.accentColor,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              layoutBuilder: (currentChild, previousChildren) =>
                                  Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  ...previousChildren,
                                  ?currentChild,
                                ],
                              ),
                              child: Text(
                                inlineStatus ?? character.quote,
                                key: ValueKey(
                                  inlineStatus ?? 'quote_${character.id}',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: inlineStatus != null
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontStyle: inlineStatus != null
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                  color: inlineStatus != null
                                      ? character.accentColor
                                      : MadokaAssets.velvetSecondary,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: !_showSoulGemNote
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: InkWell(
                        key: const ValueKey('madoka_inline_note'),
                        onTap: () => setState(() => _showSoulGemNote = false),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: MadokaAssets.kaitenInput
                                .withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(9),
                            border: Border(
                              left: BorderSide(
                                color: character.accentColor,
                                width: 2.2,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  character.soulGemNote,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: MadokaAssets.velvetPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: MadokaAssets.velvetMuted
                                    .withValues(alpha: 0.85),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            Divider(
              height: 1,
              thickness: 1,
              color: MadokaAssets.baroqueGold.withValues(alpha: 0.16),
            ),
            // Horizontally scrollable dynamic cast strip so new characters can be added effortlessly.
            Container(
              color: MadokaAssets.kaitenBg.withValues(alpha: 0.62),
              height: 62,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                scrollDirection: Axis.horizontal,
                itemCount: MadokaAssets.characters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = MadokaAssets.characters[index];
                  return _CharacterQuickSwitchChip(
                    character: item,
                    isSelected: item.id == character.id,
                    onTap: () {
                      if (item.id != character.id) {
                        HapticFeedback.selectionClick();
                        setState(() => _showSoulGemNote = false);
                        ref
                            .read(madokaCharacterProvider.notifier)
                            .setCharacter(item);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).animateEntrance(index: 0);
  }
}

class _CharacterQuickSwitchChip extends StatelessWidget {
  final MadokaCharacter character;
  final bool isSelected;
  final VoidCallback onTap;

  const _CharacterQuickSwitchChip({
    required this.character,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch to ${character.name}',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        key: ValueKey('madoka_switch_${character.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.68,
                duration: const Duration(milliseconds: 180),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? character.accentColor
                          : MadokaAssets.baroqueGold.withValues(alpha: 0.24),
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: ClipOval(
                    child: Container(
                      width: 26,
                      height: 26,
                      color: MadokaAssets.kaitenSurface,
                      child: Image.asset(
                        character.avatarAsset,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        cacheWidth: 96,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person_rounded,
                          size: 15,
                          color: character.accentColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                character.shortName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? character.accentColor
                      : MadokaAssets.velvetMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
