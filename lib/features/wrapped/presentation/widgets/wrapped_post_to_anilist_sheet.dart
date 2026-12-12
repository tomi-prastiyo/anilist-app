import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/anilist_bio_widget.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../../activity/data/activity_repository.dart';
import '../../../profile/data/profile_repository.dart';
import '../../data/wrapped_anilist_markdown.dart';
import '../../data/wrapped_models.dart';

Future<void> showWrappedPostToAniListSheet(
  BuildContext context, {
  required WrappedSummary summary,
  required YuYuYuHeroine hero,
  required String titleLanguage,
  required int currentUserId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => WrappedPostToAniListSheet(
      summary: summary,
      hero: hero,
      titleLanguage: titleLanguage,
      currentUserId: currentUserId,
    ),
  );
}

class WrappedPostToAniListSheet extends ConsumerStatefulWidget {
  final WrappedSummary summary;
  final YuYuYuHeroine hero;
  final String titleLanguage;
  final int currentUserId;

  const WrappedPostToAniListSheet({
    super.key,
    required this.summary,
    required this.hero,
    required this.titleLanguage,
    required this.currentUserId,
  });

  @override
  ConsumerState<WrappedPostToAniListSheet> createState() =>
      _WrappedPostToAniListSheetState();
}

class _WrappedPostToAniListSheetState
    extends ConsumerState<WrappedPostToAniListSheet> {
  late final TextEditingController _controller;

  WrappedPostPreset _preset = WrappedPostPreset.bento;
  bool _includeManga = true;
  bool _includeSpoilers = true;
  bool _collapseAnalyticsInSpoiler = false;
  bool _includeQuote = true;
  bool _includeBanner = true;
  bool _isEditMode = false;
  bool _isCustomEdited = false;
  bool _isSubmitting = false;

  bool get _hasBanner => widget.summary.bannerUrl?.trim().isNotEmpty ?? false;

  bool get _hasManga =>
      widget.summary.chaptersRead > 0 ||
      widget.summary.mangaCompleted > 0 ||
      widget.summary.topManga.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _buildMarkdown());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _buildMarkdown() {
    return WrappedAniListMarkdownBuilder.build(
      summary: widget.summary,
      hero: widget.hero,
      titleLanguage: widget.titleLanguage,
      preset: _preset,
      includeManga: _includeManga,
      includeSpoilers: _includeSpoilers,
      collapseAnalyticsInSpoiler: _collapseAnalyticsInSpoiler,
      includeQuote: _includeQuote,
      includeBanner: _includeBanner,
    );
  }

  void _regenerateTemplate({bool force = true}) {
    if (!force && _isCustomEdited) return;
    setState(() {
      _controller.text = _buildMarkdown();
      _isCustomEdited = false;
    });
  }

  Future<void> _copyMarkdown() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied AniList Markdown to clipboard!'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _postToFeed() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      final saved = await ref
          .read(activityRepositoryProvider)
          .saveTextActivity(text: text);
      if (saved.isEmpty) {
        throw Exception('Empty response from AniList');
      }
      ref.read(activityMutatedRevisionProvider.notifier).state++;
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Posted Wrapped to your AniList Activity Feed! 🌸'),
            duration: Duration(seconds: 3),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to post to AniList: $e'),
            backgroundColor: AppColors.statusDropped,
          ),
        );
    }
  }

  Future<void> _addToBio() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    final mode = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: YuYuYuAssets.twilightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: widget.hero.accentColor.withValues(alpha: 0.35),
          ),
        ),
        title: const Text(
          'Add Wrapped to Profile Bio',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontWeight: FontWeight.w900,
            color: YuYuYuAssets.blossomTextPrimary,
          ),
        ),
        content: const Text(
          'Append this Wrapped card below your current AniList bio, or replace your bio entirely?',
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 13,
            color: YuYuYuAssets.blossomTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: YuYuYuAssets.blossomTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop('replace'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.statusDropped,
            ),
            child: const Text('Replace Bio'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop('append'),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.hero.accentColor,
              foregroundColor: AppColors.foregroundOn(widget.hero.accentColor),
            ),
            child: const Text(
              'Append to Bio',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (mode == null || !mounted) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      final profileRepo = ref.read(profileRepositoryProvider);
      var nextBio = text;
      if (mode == 'append') {
        final profile = await profileRepo.fetchUserProfile(
          userId: widget.currentUserId,
        );
        final existing = (profile['about'] as String?)?.trim() ?? '';
        if (existing.isNotEmpty) {
          nextBio = '$existing\n\n$text';
        }
      }
      await profileRepo.updateUserBio(nextBio);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Updated your AniList Profile Bio! 🌸'),
            duration: Duration(seconds: 3),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to update Profile Bio: $e'),
            backgroundColor: AppColors.statusDropped,
          ),
        );
    }
  }

  Widget _buildOptionChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSubmitting
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.18)
                  : YuYuYuAssets.twilightCard.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: 0.72)
                    : Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 13.5,
                  color: selected ? accent : YuYuYuAssets.blossomTextSecondary,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : YuYuYuAssets.blossomTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetTab({
    required String label,
    required WrappedPostPreset preset,
    required Color accent,
  }) {
    final selected = _preset == preset;
    return Expanded(
      child: GestureDetector(
        onTap: _isSubmitting
            ? null
            : () {
                HapticFeedback.selectionClick();
                _preset = preset;
                _regenerateTemplate();
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: selected
                  ? const Color(0xFF160824)
                  : YuYuYuAssets.blossomTextSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.hero.accentColor;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 28),
      decoration: BoxDecoration(
        color: YuYuYuAssets.twilightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                const SizedBox(height: 10),
                const MankaiSheetHandle(color: Colors.white24),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: accent.withValues(alpha: 0.42)),
                        ),
                        alignment: Alignment.center,
                        child: Icon(Icons.campaign_rounded, color: accent, size: 17),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Post Wrapped to AniList',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Mankai Wrapped ${widget.summary.periodLabel} · ${widget.hero.shortName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text(
                          _controller.text.length >= 1000
                              ? '${(_controller.text.length / 1000).toStringAsFixed(1)}k'
                              : '${_controller.text.length} ch',
                          style: const TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: YuYuYuAssets.blossomTextSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        onPressed:
                            _isSubmitting ? null : () => Navigator.of(context).pop(),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        iconSize: 20,
                        icon: const Icon(Icons.close_rounded, color: Colors.white70),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),
                // Unified 3-Tab Preset Bar + Single-Row Option Chips + Preview / Edit switcher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF130B20),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          children: [
                            _buildPresetTab(
                              label: 'Bento Full',
                              preset: WrappedPostPreset.bento,
                              accent: accent,
                            ),
                            _buildPresetTab(
                              label: 'Showcase',
                              preset: WrappedPostPreset.full,
                              accent: accent,
                            ),
                            _buildPresetTab(
                              label: 'Compact',
                              preset: WrappedPostPreset.compact,
                              accent: accent,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (_hasBanner && _preset != WrappedPostPreset.compact)
                              _buildOptionChip(
                                label: 'Banner',
                                icon: Icons.panorama_rounded,
                                selected: _includeBanner,
                                accent: YuYuYuAssets.shinjuGold,
                                onTap: () {
                                  _includeBanner = !_includeBanner;
                                  _regenerateTemplate();
                                },
                              ),
                            if (_hasManga)
                              _buildOptionChip(
                                label: 'Manga',
                                icon: Icons.menu_book_rounded,
                                selected: _includeManga,
                                accent: YuYuYuAssets.shinjuGold,
                                onTap: () {
                                  _includeManga = !_includeManga;
                                  _regenerateTemplate();
                                },
                              ),
                            if (_preset == WrappedPostPreset.bento)
                              _buildOptionChip(
                                label: 'Spoiler Analytics',
                                icon: Icons.visibility_off_rounded,
                                selected: _collapseAnalyticsInSpoiler,
                                accent: YuYuYuAssets.shinjuGold,
                                onTap: () {
                                  _collapseAnalyticsInSpoiler =
                                      !_collapseAnalyticsInSpoiler;
                                  _regenerateTemplate();
                                },
                              ),
                            if (_preset == WrappedPostPreset.full)
                              _buildOptionChip(
                                label: 'Details Spoiler',
                                icon: Icons.visibility_off_rounded,
                                selected: _includeSpoilers,
                                accent: YuYuYuAssets.shinjuGold,
                                onTap: () {
                                  _includeSpoilers = !_includeSpoilers;
                                  _regenerateTemplate();
                                },
                              ),
                            if (_preset != WrappedPostPreset.compact)
                              _buildOptionChip(
                                label: 'Hero Quote',
                                icon: Icons.format_quote_rounded,
                                selected: _includeQuote,
                                accent: YuYuYuAssets.shinjuGold,
                                onTap: () {
                                  _includeQuote = !_includeQuote;
                                  _regenerateTemplate();
                                },
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment<bool>(
                                  value: false,
                                  label: Text('Preview'),
                                  icon: Icon(Icons.visibility_rounded, size: 15),
                                ),
                                ButtonSegment<bool>(
                                  value: true,
                                  label: Text('Edit Markdown'),
                                  icon: Icon(Icons.edit_note_rounded, size: 16),
                                ),
                              ],
                              selected: {_isEditMode},
                              onSelectionChanged: (sel) {
                                HapticFeedback.selectionClick();
                                setState(() => _isEditMode = sel.first);
                              },
                              style: ButtonStyle(
                                visualDensity: VisualDensity.compact,
                                textStyle: WidgetStateProperty.all(
                                  const TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_isCustomEdited) ...[
                            const SizedBox(width: 6),
                            TextButton(
                              onPressed: _isSubmitting ? null : _regenerateTemplate,
                              style: TextButton.styleFrom(
                                foregroundColor: YuYuYuAssets.shinjuGold,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(0, 32),
                              ),
                              child: const Text(
                                'Reset',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Scrollable Preview or Raw Markdown Editor
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF130B20),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.24),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: _isEditMode
                          ? TextField(
                              controller: _controller,
                              maxLines: null,
                              minLines: 8,
                              enabled: !_isSubmitting,
                              onChanged: (_) {
                                if (!_isCustomEdited) {
                                  setState(() => _isCustomEdited = true);
                                }
                              },
                              style: AppTypography.style(
                                fontSize: 12.5,
                                color: Colors.white,
                                height: 1.45,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: 'AniList Markdown...',
                              ),
                            )
                          : AniListBioWidget(
                              bio: _controller.text,
                              accentColor: accent,
                              alwaysExpanded: true,
                            ),
                    ),
                  ),
                ),
                // Bottom Action Strip: Copy | Add to Bio | Post to Feed
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Tooltip(
                          message: 'Copy Markdown',
                          child: IconButton.outlined(
                            onPressed: _isSubmitting ? null : _copyMarkdown,
                            style: IconButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.copy_rounded, size: 17),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _addToBio,
                            icon: const Icon(Icons.person_pin_rounded, size: 15),
                            label: const Text(
                              'Add to Bio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: YuYuYuAssets.shinjuGold,
                              side: BorderSide(
                                color: YuYuYuAssets.shinjuGold.withValues(alpha: 0.6),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 11,
                              ),
                              minimumSize: const Size(0, 44),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 5,
                          child: ElevatedButton.icon(
                            onPressed: _isSubmitting ? null : _postToFeed,
                            icon: _isSubmitting
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF160824),
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 15),
                            label: Text(
                              _isSubmitting ? 'Posting...' : 'Post to Feed',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: const Color(0xFF160824),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 11,
                              ),
                              minimumSize: const Size(0, 44),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
