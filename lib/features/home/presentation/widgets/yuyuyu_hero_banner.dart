import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/image/app_network_image.dart';
import '../../../../shared/widgets/mankai_cute_companion.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../../shared/widgets/tactile_scale.dart';
import '../../../character_staff/presentation/character_detail_screen.dart';

enum _InlineNoteSource { chibi, fairy }

/// Minimalist v2 Hero Terminal card shown at top of Home when YuYuYu theme is active.
/// Pairs offline official artwork with pop-out chibi/fairy inline notes, quiet `+1`
/// progress acknowledgments, and a 1-tap switcher across all 22 YuYuYu heroines.
class YuYuYuHeroBanner extends ConsumerStatefulWidget {
  const YuYuYuHeroBanner({super.key});

  @override
  ConsumerState<YuYuYuHeroBanner> createState() => _YuYuYuHeroBannerState();
}

class _YuYuYuHeroBannerState extends ConsumerState<YuYuYuHeroBanner> {
  _InlineNoteSource? _activeNote;
  String? _lastHeroineId;

  void _toggleNote(_InlineNoteSource source) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeNote = _activeNote == source ? null : source;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isYuYuYu) return const SizedBox.shrink();
    final heroine = ref.watch(yuyuyuHeroineProvider);
    final inlineStatus = ref.watch(yuyuyuInlineStatusProvider);

    if (_lastHeroineId != heroine.id) {
      _lastHeroineId = heroine.id;
      _activeNote = null;
    }

    final backdrop = YuYuYuAssets.backdropFor(heroine);
    final noteText = switch (_activeNote) {
      _InlineNoteSource.chibi => '${heroine.shortName}: ${heroine.cuteGreeting}',
      _InlineNoteSource.fairy => heroine.fairyQuirk,
      null => null,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: YuYuYuAssets.twilightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.09),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Subtle 2px top heroine accent hairline (replaces heavy gold glow rim).
            Container(
              height: 2,
              color: heroine.accentColor.withValues(alpha: 0.72),
            ),
            Stack(
              children: [
                // Official offline WebP backdrop header fading seamlessly into matte card.
                SizedBox(
                  height: 92,
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: KeyedSubtree(
                      key: ValueKey('${backdrop.assetPath}_${backdrop.alignment}'),
                      child: MankaiBackdropImage(
                        assetPath: backdrop.assetPath,
                        alignment: backdrop.alignment,
                        scrimColors: [
                          YuYuYuAssets.twilightBg.withValues(alpha: 0.08),
                          YuYuYuAssets.twilightCard.withValues(alpha: 0.42),
                          YuYuYuAssets.twilightCard.withValues(alpha: 0.92),
                          YuYuYuAssets.twilightCard,
                        ],
                        scrimStops: const [0.0, 0.36, 0.72, 1.0],
                      ),
                    ),
                  ),
                ),
                // Pop-out official chibi + minimal lore + fairy sprite overlapping artwork bottom.
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 68, 10, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MankaiFloatingMascot(
                        key: const ValueKey('hero_chibi_tap'),
                        assetPath: heroine.chibiAsset,
                        accentColor: heroine.accentColor,
                        size: 60,
                        showGlow: false,
                        showBubbleOnTap: false,
                        onTap: () => _toggleNote(_InlineNoteSource.chibi),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => Navigator.of(context).push(
                            AppPageRoute(
                              page: CharacterDetailScreen(characterId: heroine.characterId),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  heroine.chapterLabel.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: YuYuYuAssets.blossomTextSecondary
                                        .withValues(alpha: 0.92),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  heroine.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: YuYuYuAssets.blossomTextPrimary,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${heroine.flowerMotif} • ${heroine.fairyName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: heroine.accentColor,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  layoutBuilder: (currentChild, previousChildren) => Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      ...previousChildren,
                                      ?currentChild,
                                    ],
                                  ),
                                  child: Text(
                                    inlineStatus ?? heroine.clubTenet,
                                    key: ValueKey(inlineStatus ?? 'tenet_${heroine.id}'),
                                    maxLines: 1,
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
                                          ? heroine.accentColor
                                          : YuYuYuAssets.blossomTextSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: MankaiFloatingMascot(
                          key: const ValueKey('hero_fairy_tap'),
                          assetPath: heroine.fairyAsset,
                          accentColor: heroine.accentColor,
                          size: 32,
                          showGlow: false,
                          showBubbleOnTap: false,
                          onTap: () => _toggleNote(_InlineNoteSource.fairy),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Quiet inline expandable note inside the card (replaces intrusive SnackBars).
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: noteText == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: InkWell(
                        key: const ValueKey('hero_inline_note'),
                        onTap: () => setState(() => _activeNote = null),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: YuYuYuAssets.twilightInput.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(9),
                            border: Border(
                              left: BorderSide(color: heroine.accentColor, width: 2.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  noteText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: YuYuYuAssets.blossomTextPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: YuYuYuAssets.blossomTextMuted.withValues(alpha: 0.8),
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
              color: Colors.white.withValues(alpha: 0.06),
            ),
            Container(
              color: YuYuYuAssets.twilightBg.withValues(alpha: 0.42),
              padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: YuYuYuAssets.heroines.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 3),
                        itemBuilder: (context, index) {
                          final h = YuYuYuAssets.heroines[index];
                          return _HeroineQuickSwitchChip(
                            heroine: h,
                            isSelected: h.id == heroine.id,
                            onTap: () {
                              if (h.id != heroine.id) {
                                HapticFeedback.selectionClick();
                                setState(() => _activeNote = null);
                                ref.read(yuyuyuHeroineProvider.notifier).setHeroine(h);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TactileScale(
                    onTap: () => _showHeroRosterSheet(context, ref, heroine),
                    child: Container(
                      key: const ValueKey('heroine_roster_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: heroine.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${YuYuYuAssets.heroines.length}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: heroine.accentColor,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'All',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: YuYuYuAssets.blossomTextSecondary,
                                ),
                              ),
                              Icon(
                                Icons.expand_more_rounded,
                                size: 11,
                                color: heroine.accentColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animateEntrance(index: 0);
  }

  void _showHeroRosterSheet(
    BuildContext context,
    WidgetRef ref,
    YuYuYuHeroine activeHeroine,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final chapters = YuYuYuAssets.chapterFilters.where((c) => c != 'All').toList();
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.48,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: YuYuYuAssets.twilightSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: YuYuYuAssets.twilightBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                  child: Row(
                    children: [
                      MankaiBlossomGlyph(size: 16, color: activeHeroine.accentColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'YuYuYu Hero Franchise Roster (${YuYuYuAssets.heroines.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: YuYuYuAssets.blossomTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: chapters.length,
                    itemBuilder: (_, idx) {
                      final chapter = chapters[idx];
                      final members = YuYuYuAssets.byChapter(chapter);
                      final chapterTitle = members.first.chapterLabel;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: activeHeroine.accentColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    chapter,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: activeHeroine.accentColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    chapterTitle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: YuYuYuAssets.blossomTextPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${members.length}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: YuYuYuAssets.blossomTextMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                childAspectRatio: 0.86,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                              itemCount: members.length,
                              itemBuilder: (_, mIdx) {
                                final m = members[mIdx];
                                final isChosen = m.id == activeHeroine.id;
                                return TactileScale(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    ref.read(yuyuyuHeroineProvider.notifier).setHeroine(m);
                                    Navigator.of(sheetCtx).pop();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isChosen
                                          ? m.accentColor.withValues(alpha: 0.18)
                                          : YuYuYuAssets.twilightCard,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isChosen
                                            ? m.accentColor
                                            : YuYuYuAssets.twilightBorder,
                                        width: isChosen ? 1.6 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Image.asset(
                                            m.chibiAsset,
                                            fit: BoxFit.contain,
                                            filterQuality: FilterQuality.medium,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          m.shortName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: isChosen ? FontWeight.w800 : FontWeight.w700,
                                            color: isChosen
                                                ? m.accentColor
                                                : YuYuYuAssets.blossomTextPrimary,
                                          ),
                                        ),
                                        Text(
                                          m.flowerMotif,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 8.5,
                                            color: YuYuYuAssets.blossomTextMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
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

class _HeroineQuickSwitchChip extends StatelessWidget {
  final YuYuYuHeroine heroine;
  final bool isSelected;
  final VoidCallback onTap;

  const _HeroineQuickSwitchChip({
    required this.heroine,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch to ${heroine.name}',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        key: ValueKey('heroine_switch_${heroine.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                          ? heroine.accentColor
                          : Colors.white.withValues(alpha: 0.14),
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: ClipOval(
                    child: AppNetworkImage(
                      imageUrl: heroine.imageUrl,
                      width: 26,
                      height: 26,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.35),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                heroine.shortName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? heroine.accentColor : YuYuYuAssets.blossomTextMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
