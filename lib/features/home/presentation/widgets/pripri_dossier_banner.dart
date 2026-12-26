import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/animations/app_motion.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/mankai_motifs.dart';
import '../../../character_staff/presentation/character_detail_screen.dart';

/// Minimalist matte v2 Albion dossier card shown at top of Home when the
/// Princess Principal theme is active (Gaya B: Game of Mission RGBA spy sprites
/// layered over the official Crown Handler HQ backdrop).
class PriPriDossierBanner extends ConsumerStatefulWidget {
  const PriPriDossierBanner({super.key});

  @override
  ConsumerState<PriPriDossierBanner> createState() =>
      _PriPriDossierBannerState();
}

class _PriPriDossierBannerState extends ConsumerState<PriPriDossierBanner> {
  bool _showClassifiedNote = false;
  String? _lastAgentId;

  void _toggleClassifiedNote() {
    HapticFeedback.selectionClick();
    setState(() => _showClassifiedNote = !_showClassifiedNote);
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isPrincessPrincipal) return const SizedBox.shrink();
    final agent = ref.watch(pripriAgentProvider);
    final inlineStatus = ref.watch(yuyuyuInlineStatusProvider);

    if (_lastAgentId != agent.id) {
      _lastAgentId = agent.id;
      _showClassifiedNote = false;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.p16, 4, AppSpacing.p16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: PriPriAssets.albionCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: PriPriAssets.antiqueBrass.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 2,
              color: agent.accentColor.withValues(alpha: 0.85),
            ),
            SizedBox(
              height: 148,
              width: double.infinity,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // Per-agent 16:9 Awakened / spy-cloak backdrop fading seamlessly into matte card.
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: KeyedSubtree(
                        key: ValueKey(agent.heroBackdropAsset),
                        child: MankaiBackdropImage(
                          assetPath: agent.heroBackdropAsset,
                          alignment: const Alignment(0.16, -0.45),
                          scrimColors: [
                            PriPriAssets.albionBg.withValues(alpha: 0.08),
                            PriPriAssets.albionCard.withValues(alpha: 0.28),
                            PriPriAssets.albionCard.withValues(alpha: 0.94),
                            PriPriAssets.albionCard,
                          ],
                          scrimStops: const [0.0, 0.45, 0.85, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Directional left scrim for crisp parchment typography.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            PriPriAssets.albionCard.withValues(alpha: 0.90),
                            PriPriAssets.albionCard.withValues(alpha: 0.45),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.50, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Top-left dossier case code pill.
                  Positioned(
                    top: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: PriPriAssets.albionBg.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color:
                              PriPriAssets.antiqueBrass.withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PriPriGearCrestGlyph(
                            size: 10,
                            color: agent.accentColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            agent.caseFileCode,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: PriPriAssets.antiqueBrassSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Interactive right-side tap target over the agent portrait inside the backdrop.
                  Positioned(
                    right: 0,
                    bottom: 0,
                    top: 0,
                    width: 136,
                    child: GestureDetector(
                      key: const ValueKey('pripri_agent_art_tap'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleClassifiedNote,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  // Left agent metadata & quote / silent inline +1 status.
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
                            characterId: agent.characterId,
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
                              'TEAM WHITE PIGEON',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.65,
                                color: PriPriAssets.parchmentSecondary
                                    .withValues(alpha: 0.88),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              agent.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: PriPriAssets.parchmentPrimary,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              agent.roleTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: agent.accentColor,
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
                                inlineStatus ?? agent.quote,
                                key: ValueKey(
                                  inlineStatus ?? 'quote_${agent.id}',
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
                                      ? agent.accentColor
                                      : PriPriAssets.parchmentSecondary,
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
            // Expandable classified dossier note triggered by tapping the agent sprite.
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: !_showClassifiedNote
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: InkWell(
                        key: const ValueKey('pripri_inline_note'),
                        onTap: () =>
                            setState(() => _showClassifiedNote = false),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color:
                                PriPriAssets.albionInput.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(9),
                            border: Border(
                              left: BorderSide(
                                color: agent.accentColor,
                                width: 2.2,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  agent.classifiedNote,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: PriPriAssets.parchmentPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: PriPriAssets.parchmentMuted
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
              color: PriPriAssets.antiqueBrass.withValues(alpha: 0.14),
            ),
            // Single-row 5-agent quick-switcher (zero horizontal scroll on 360dp).
            Container(
              color: PriPriAssets.albionBg.withValues(alpha: 0.54),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              child: Row(
                children: [
                  for (final item in PriPriAssets.agents)
                    Expanded(
                      child: _AgentQuickSwitchChip(
                        agent: item,
                        isSelected: item.id == agent.id,
                        onTap: () {
                          if (item.id != agent.id) {
                            HapticFeedback.selectionClick();
                            setState(() => _showClassifiedNote = false);
                            ref
                                .read(pripriAgentProvider.notifier)
                                .setAgent(item);
                          }
                        },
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
}

class _AgentQuickSwitchChip extends StatelessWidget {
  final PriPriAgent agent;
  final bool isSelected;
  final VoidCallback onTap;

  const _AgentQuickSwitchChip({
    required this.agent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch to ${agent.name}',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        key: ValueKey('pripri_switch_${agent.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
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
                        ? agent.accentColor
                        : PriPriAssets.antiqueBrass.withValues(alpha: 0.22),
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: ClipOval(
                  child: Container(
                    width: 28,
                    height: 28,
                    color: PriPriAssets.albionSurface,
                    child: Image.asset(
                      agent.avatarAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      cacheWidth: 96,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.person_rounded,
                        size: 16,
                        color: agent.accentColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2.5),
            Text(
              agent.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? agent.accentColor
                    : PriPriAssets.parchmentMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
