import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../shared/widgets/in_app_video_dialog.dart';
import '../../shared/widgets/mankai_motifs.dart';
import '../constants/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/youtube_url_util.dart';
import 'anilist_bio_parser.dart';

class AniListBioWidget extends StatefulWidget {
  final String? bio;
  final String? bioHtml;
  final Color accentColor;
  final bool isOwn;
  final bool alwaysExpanded;
  final Future<bool> Function(String newBio)? onSaveBio;

  const AniListBioWidget({
    super.key,
    required this.bio,
    this.bioHtml,
    this.accentColor = AppColors.brandBlue,
    this.isOwn = false,
    this.alwaysExpanded = false,
    this.onSaveBio,
  });

  @override
  State<AniListBioWidget> createState() => _AniListBioWidgetState();
}

class _AniListBioWidgetState extends State<AniListBioWidget> {
  bool _isExpanded = false;
  final Set<int> _revealedSpoilers = {};
  final Set<String> _activeInlineVideos = {};

  Future<void> _handleLinkTap(String? href) async {
    if (href == null || href.isEmpty) return;
    final lower = href.toLowerCase();
    // Play direct webm/mp4 video links in a sleek in-app player dialog instead of kicking out to browser
    if (lower.endsWith('.webm') || lower.endsWith('.mp4')) {
      _openVideoModal(href, isYoutube: false);
      return;
    }
    if (YoutubeUrlUtil.isYoutubeUrl(href)) {
      _openVideoModal(href, isYoutube: true);
      return;
    }
    await launchExternalVideoOrWebUrl(href);
  }

  void _openVideoModal(String url, {required bool isYoutube}) {
    InAppVideoDialog.show(
      context,
      url: url,
      isYoutube: isYoutube,
      accentColor: widget.accentColor,
      title: isYoutube ? 'YouTube Video' : 'Bio Video Player',
    );
  }

  void _openBioEditor({String? initialTemplate}) {
    if (widget.onSaveBio == null) return;
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditBioBottomSheet(
        initialBio: initialTemplate ?? widget.bio ?? '',
        accentColor: widget.accentColor,
        onSave: widget.onSaveBio!,
      ),
    );
  }

  void _openFullBioSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: widget.accentColor.withValues(alpha: 0.4)),
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.appBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: context.isYuYuYu
                          ? MankaiBlossomGlyph(size: 15, color: widget.accentColor)
                          : Icon(Icons.format_quote_rounded, size: 15, color: widget.accentColor),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'About & Bio',
                        style: AppTypography.style(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: context.appTextPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: context.appTextSecondary),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              Divider(color: context.appBorder, height: 1),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  child: AniListBioWidget(
                    bio: widget.bio,
                    bioHtml: widget.bioHtml,
                    accentColor: widget.accentColor,
                    isOwn: false,
                    alwaysExpanded: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openImageViewer(String url) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawBio = widget.bio?.trim();
    final htmlBio = widget.bioHtml?.trim();
    final hasBio = (htmlBio != null && htmlBio.isNotEmpty) || (rawBio != null && rawBio.isNotEmpty);

    if (!hasBio && !widget.isOwn) {
      return const SizedBox.shrink();
    }

    final isDark = context.isDark;

    if (!hasBio) {
      final fgOnAccent =
          widget.accentColor.computeLuminance() > 0.55 ? Colors.black : Colors.white;
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.accentColor.withValues(alpha: 0.14),
              context.appSurface,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.accentColor.withValues(alpha: 0.32)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.4),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: context.isYuYuYu
                      ? MankaiBlossomGlyph(size: 16, color: widget.accentColor)
                      : Icon(Icons.format_quote_rounded, size: 17, color: widget.accentColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Express Yourself',
                        style: AppTypography.style(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: context.appTextPrimary,
                        ),
                      ),
                      Text(
                        'Add an intro, favorite quotes, or anime videos to your AniList bio.',
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.isOwn && widget.onSaveBio != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openBioEditor(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.accentColor,
                        foregroundColor: fgOnAccent,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 15),
                      label: const Text(
                        'Write Bio',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openBioEditor(
                      initialTemplate: _EditBioBottomSheet.heroClubTemplate,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.accentColor,
                      side: BorderSide(color: widget.accentColor.withValues(alpha: 0.45)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                    label: const Text(
                      'Use Template',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    final blocks = AniListBioParser.parse(bioHtml: htmlBio, rawBio: rawBio);
    final rawLen = (rawBio ?? htmlBio ?? '').length;
    final hasRichBlocks = blocks.length > 2 ||
        blocks.any((b) => b is BioBlockquoteBlock || b is BioVideoBlock || b is BioMediaRowBlock);
    final isLong = !widget.alwaysExpanded && (rawLen > 210 || hasRichBlocks);

    final contentColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          _buildBlock(
            context,
            blocks[i],
            blockKeyPrefix: 'b_$i',
            isCollapsedPreview: !(_isExpanded || !isLong || widget.alwaysExpanded),
          ),
          if (i < blocks.length - 1) const SizedBox(height: 10),
        ],
      ],
    );

    if (widget.alwaysExpanded) {
      return contentColumn;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Redesigned Header Banner
          Container(
            padding: const EdgeInsets.fromLTRB(16, 13, 14, 11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.accentColor.withValues(alpha: 0.14),
                  context.appSurface,
                ],
              ),
              border: Border(
                bottom: BorderSide(
                  color: context.appBorder.withValues(alpha: 0.7),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.35),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: context.isYuYuYu
                      ? MankaiBlossomGlyph(size: 14, color: widget.accentColor)
                      : Icon(Icons.format_quote_rounded, size: 15, color: widget.accentColor),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'About & Bio',
                    style: AppTypography.style(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                if (isLong)
                  IconButton(
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(30, 30),
                      padding: EdgeInsets.zero,
                    ),
                    tooltip: 'Open reader mode',
                    icon: Icon(
                      Icons.open_in_full_rounded,
                      size: 15.5,
                      color: widget.accentColor,
                    ),
                    onPressed: () => _openFullBioSheet(context),
                  ),
                if (widget.isOwn && widget.onSaveBio != null) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => _openBioEditor(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: context.appInputSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: widget.accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_rounded, size: 12.5, color: widget.accentColor),
                          const SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: AppTypography.style(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: context.appTextPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Body Blocks with Non-Destructive Smooth Height Clamping
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: (_isExpanded || !isLong)
                  ? contentColumn
                  : ClipRect(
                      child: SizedBox(
                        height: 230,
                        child: Stack(
                          children: [
                            OverflowBox(
                              minHeight: 0,
                              maxHeight: double.infinity,
                              alignment: Alignment.topCenter,
                              child: contentColumn,
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 68,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        context.appSurface.withValues(alpha: 0.0),
                                        context.appSurface,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),

          if (isLong)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _isExpanded = !_isExpanded;
                      if (!_isExpanded) {
                        _activeInlineVideos.clear();
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: widget.accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isExpanded ? 'Show Less' : 'Expand Full Bio',
                          style: AppTypography.style(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: widget.accentColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    BioBlock block, {
    required String blockKeyPrefix,
    required bool isCollapsedPreview,
  }) {
    if (block is BioDividerBlock) {
      return Divider(color: context.appBorder, height: 12, thickness: 1);
    }

    if (block is BioSpacerBlock) {
      return const SizedBox(height: 6);
    }

    if (block is BioHeadingBlock) {
      final sizes = {1: 19.0, 2: 17.0, 3: 15.0, 4: 14.0, 5: 13.5, 6: 13.0};
      final fontSize = sizes[block.level] ?? 15.0;
      final baseStyle = AppTypography.style(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        height: 1.32,
        color: block.level == 3 ? widget.accentColor : context.appTextPrimary,
      );
      return _buildRichText(
        context,
        spans: block.spans,
        baseStyle: baseStyle,
        align: block.align,
        keySeed: blockKeyPrefix.hashCode,
      );
    }

    if (block is BioParagraphBlock) {
      final baseStyle = AppTypography.style(
        fontSize: 13,
        height: 1.48,
        fontWeight: FontWeight.w500,
        color: context.appTextPrimary,
      );
      return _buildRichText(
        context,
        spans: block.spans,
        baseStyle: baseStyle,
        align: block.align,
        keySeed: blockKeyPrefix.hashCode,
      );
    }

    if (block is BioBlockquoteBlock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: widget.accentColor.withValues(alpha: context.isDark ? 0.11 : 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(color: widget.accentColor, width: 3.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < block.children.length; i++) ...[
              _buildBlock(
                context,
                block.children[i],
                blockKeyPrefix: '${blockKeyPrefix}_q$i',
                isCollapsedPreview: isCollapsedPreview,
              ),
              if (i < block.children.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      );
    }

    if (block is BioMediaRowBlock) {
      final wrapAlign = switch (block.align) {
        BioAlign.center => WrapAlignment.center,
        BioAlign.right => WrapAlignment.end,
        BioAlign.left => WrapAlignment.start,
      };
      final boxAlign = switch (block.align) {
        BioAlign.center => Alignment.center,
        BioAlign.right => Alignment.centerRight,
        BioAlign.left => Alignment.centerLeft,
      };

      return LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 300.0;
          final count = block.images.length;
          final isMulti = count > 1;
          final gap = count >= 4 ? 6.0 : 8.0;

          return Align(
            alignment: boxAlign,
            child: Wrap(
              alignment: wrapAlign,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: block.images.map((img) {
                final pct = img.widthPercent;
                final hint = img.widthHint;
                final isBanner = !isMulti &&
                    ((pct != null && pct >= 90) || (hint != null && hint >= 360));
                final isPosterThumb = (pct != null && pct <= 45) ||
                    (hint != null && hint >= 70 && hint <= 180);
                final borderExtra = (isBanner || isPosterThumb) ? 2.0 : 0.0;
                double? targetWidth;
                if (isBanner) {
                  targetWidth = (maxWidth - borderExtra).clamp(72.0, maxWidth);
                } else if (isMulti && pct != null) {
                  final rowSlotMax =
                      (((maxWidth - gap * (count - 1)) / count) - borderExtra).floorToDouble();
                  final pctMax = (maxWidth * (pct / 100.0)) - borderExtra;
                  targetWidth = (pctMax < rowSlotMax ? pctMax : rowSlotMax).clamp(40.0, maxWidth);
                } else if (isMulti && isPosterThumb && hint != null) {
                  final rowSlotMax =
                      (((maxWidth - gap * (count - 1)) / count) - borderExtra).floorToDouble();
                  final hintMax = hint - borderExtra;
                  targetWidth = (hintMax < rowSlotMax ? hintMax : rowSlotMax).clamp(48.0, maxWidth);
                } else if (isMulti) {
                  final halfMax = (maxWidth - gap) / 2;
                  targetWidth = hint != null
                      ? (hint * 0.68).clamp(72.0, halfMax)
                      : halfMax;
                } else if (pct != null) {
                  targetWidth = (maxWidth * (pct / 100.0) - borderExtra).clamp(72.0, maxWidth);
                } else if (hint != null) {
                  targetWidth = (hint - borderExtra).clamp(72.0, maxWidth);
                }

                final bannerHeight = (maxWidth * 0.34).clamp(92.0, 140.0);
                final netImg = CachedNetworkImage(
                  imageUrl: img.url,
                  width: targetWidth,
                  height: isBanner ? bannerHeight : null,
                  fit: (isBanner || isPosterThumb) ? BoxFit.cover : BoxFit.contain,
                  placeholder: (context, url) => Container(
                    width: targetWidth ?? 160,
                    height: isBanner ? bannerHeight : (isMulti ? 100 : 120),
                    color: context.appCard,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: targetWidth ?? 140,
                    height: isBanner ? 72 : 54,
                    color: context.appCard,
                    alignment: Alignment.center,
                    child: (targetWidth != null && targetWidth < 88)
                        ? const Icon(Icons.broken_image_rounded, size: 16, color: Colors.grey)
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.broken_image_rounded, size: 15, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Unavailable',
                                    style: AppTypography.style(fontSize: 10.5, color: context.appTextMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                );

                return GestureDetector(
                  onTap: () {
                    if (img.linkUrl != null && img.linkUrl!.isNotEmpty) {
                      _handleLinkTap(img.linkUrl);
                    } else {
                      _openImageViewer(img.url);
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(isBanner ? 12 : (isPosterThumb ? 9 : 8)),
                      border: (isBanner || isPosterThumb)
                          ? Border.all(
                              color: Colors.white.withValues(alpha: context.isDark ? 0.14 : 0.18),
                              width: 1,
                            )
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: isBanner
                        ? SizedBox(
                            width: targetWidth,
                            height: bannerHeight,
                            child: netImg,
                          )
                        : isPosterThumb
                            ? SizedBox(
                                width: targetWidth,
                                child: AspectRatio(
                                  aspectRatio: 0.70,
                                  child: netImg,
                                ),
                              )
                            : ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: targetWidth ?? maxWidth,
                                  maxHeight: isMulti ? 170 : 260,
                                ),
                                child: netImg,
                              ),
                  ),
                );
              }).toList(),
            ),
          );
        },
      );
    }

    if (block is BioVideoBlock) {
      final videoIdKey = '$blockKeyPrefix:${block.url}';
      final isPlayingInline = !isCollapsedPreview && _activeInlineVideos.contains(videoIdKey);
      final pathSegs = Uri.tryParse(block.url)?.pathSegments ?? const <String>[];
      final fileName = pathSegs.isNotEmpty ? pathSegs.last : 'Video';
      final ytThumbUrl = block.isYoutube ? YoutubeUrlUtil.thumbnailUrl(block.url) : null;
      final ytExternalUrl =
          block.isYoutube ? (YoutubeUrlUtil.watchUrl(block.url) ?? block.url) : block.url;

      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0C121D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: widget.accentColor.withValues(alpha: 0.38)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isPlayingInline)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: InlineVideoWebView(
                  url: block.url,
                  isYoutube: block.isYoutube,
                  autoplayWithSound: false,
                ),
              )
            else
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (!_isExpanded && isCollapsedPreview) {
                    setState(() {
                      _isExpanded = true;
                      _activeInlineVideos.add(videoIdKey);
                    });
                  } else {
                    setState(() => _activeInlineVideos.add(videoIdKey));
                  }
                },
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (ytThumbUrl != null)
                        CachedNetworkImage(
                          imageUrl: ytThumbUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => const SizedBox.shrink(),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              widget.accentColor.withValues(alpha: ytThumbUrl != null ? 0.25 : 0.22),
                              Colors.black.withValues(alpha: ytThumbUrl != null ? 0.58 : 0.92),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: block.isYoutube ? const Color(0xFFFF0033) : widget.accentColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: (block.isYoutube
                                            ? const Color(0xFFFF0033)
                                            : widget.accentColor)
                                        .withValues(alpha: 0.5),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              block.isYoutube ? 'Play YouTube Video' : 'Play WebM Video',
                              style: AppTypography.style(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                shadows: const [
                                  Shadow(color: Colors.black87, blurRadius: 6),
                                ],
                              ),
                            ),
                            if (!block.isYoutube) ...[
                              const SizedBox(height: 2),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.style(
                                    fontSize: 10.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Container(
              color: Colors.black.withValues(alpha: 0.52),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(
                children: [
                  Icon(
                    block.isYoutube ? Icons.smart_display_rounded : Icons.videocam_rounded,
                    size: 14.5,
                    color: block.isYoutube ? const Color(0xFFFF4D6D) : widget.accentColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      block.isYoutube ? 'YouTube Video' : 'WebM ($fileName)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.style(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  if (isPlayingInline)
                    GestureDetector(
                      onTap: () => setState(() => _activeInlineVideos.remove(videoIdKey)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Close',
                          style: AppTypography.style(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white60,
                          ),
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => _openVideoModal(block.url, isYoutube: block.isYoutube),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        'Popup',
                        style: AppTypography.style(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => launchExternalVideoOrWebUrl(ytExternalUrl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            block.isYoutube ? 'YouTube' : 'Open',
                            style: AppTypography.style(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(Icons.open_in_new_rounded, size: 11, color: Colors.white),
                        ],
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

    if (block is BioListBlock) {
      final bodyStyle = AppTypography.style(
        fontSize: 13,
        height: 1.45,
        color: context.appTextPrimary,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < block.items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: block.ordered ? 22 : 16,
                    child: Text(
                      block.ordered ? '${i + 1}.' : '•',
                      style: bodyStyle.copyWith(
                        fontWeight: FontWeight.w800,
                        color: widget.accentColor,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _buildRichText(
                      context,
                      spans: block.items[i],
                      baseStyle: bodyStyle,
                      align: BioAlign.left,
                      keySeed: '${blockKeyPrefix}_li$i'.hashCode,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildRichText(
    BuildContext context, {
    required List<BioInline> spans,
    required TextStyle baseStyle,
    required BioAlign align,
    required int keySeed,
  }) {
    final textAlign = switch (align) {
      BioAlign.center => TextAlign.center,
      BioAlign.right => TextAlign.right,
      BioAlign.left => TextAlign.left,
    };

    final inlineSpans = <InlineSpan>[];
    for (var i = 0; i < spans.length; i++) {
      final item = spans[i];
      if (item is BioTextSpan) {
        if (item.spoiler) {
          final spoilerGroup = <BioTextSpan>[item];
          var j = i + 1;
          while (j < spans.length) {
            final next = spans[j];
            if (next is BioTextSpan && next.spoiler) {
              spoilerGroup.add(next);
              j++;
            } else {
              break;
            }
          }

          final spoilerId = keySeed ^ (i * 97);
          final revealed = _revealedSpoilers.contains(spoilerId);
          final isMultiLine = spoilerGroup.any((s) => s.text.contains('\n'));
          final spoilerBaseStyle = baseStyle.copyWith(
            fontSize: (baseStyle.fontSize ?? 13) - 0.5,
            color: revealed ? context.appTextPrimary : Colors.white,
            fontWeight: revealed ? FontWeight.w500 : FontWeight.w700,
          );

          inlineSpans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (revealed) {
                      _revealedSpoilers.remove(spoilerId);
                    } else {
                      _revealedSpoilers.add(spoilerId);
                    }
                  });
                },
                child: Container(
                  padding: isMultiLine
                      ? EdgeInsets.symmetric(horizontal: 10, vertical: revealed ? 7 : 5)
                      : const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  margin: isMultiLine
                      ? const EdgeInsets.symmetric(vertical: 4)
                      : const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: revealed
                        ? widget.accentColor.withValues(alpha: 0.14)
                        : (context.isDark ? const Color(0xFF1F2937) : const Color(0xFF334155)),
                    borderRadius: BorderRadius.circular(isMultiLine ? 8 : 5),
                  ),
                  child: revealed
                      ? Text.rich(
                          TextSpan(
                            children: [
                              for (final s in spoilerGroup)
                                _buildStyledTextSpan(context, s, spoilerBaseStyle),
                            ],
                          ),
                          textAlign: textAlign,
                        )
                      : Text(
                          'Spoiler (Tap)',
                          style: spoilerBaseStyle,
                        ),
                ),
              ),
            ),
          );
          i = j - 1;
          continue;
        }

        inlineSpans.add(_buildStyledTextSpan(context, item, baseStyle));
      }
    }

    return SizedBox(
      width: double.infinity,
      child: Text.rich(
        TextSpan(children: inlineSpans),
        textAlign: textAlign,
        strutStyle: AppTypography.strut(baseStyle.fontSize ?? 13, height: baseStyle.height ?? 1.4),
      ),
    );
  }

  TextSpan _buildStyledTextSpan(
    BuildContext context,
    BioTextSpan item,
    TextStyle baseStyle,
  ) {
    final hasLink = item.linkUrl != null && item.linkUrl!.isNotEmpty;
    Color? textColor = baseStyle.color;
    if (hasLink) {
      textColor = widget.accentColor;
    } else if (item.colorHex != null) {
      textColor = _parseHexColor(item.colorHex!) ?? textColor;
    } else if (item.italic && !item.bold) {
      textColor = context.appTextSecondary;
    }

    final decorations = <TextDecoration>[];
    if (hasLink) decorations.add(TextDecoration.underline);
    if (item.strike) decorations.add(TextDecoration.lineThrough);

    final effectiveFontSize = baseStyle.fontSize;

    final effectiveStyle = baseStyle.copyWith(
      fontFamily: item.code ? 'monospace' : baseStyle.fontFamily,
      fontSize: effectiveFontSize,
      fontWeight: item.bold ? FontWeight.w900 : baseStyle.fontWeight,
      fontStyle: item.italic ? FontStyle.italic : baseStyle.fontStyle,
      color: textColor,
      backgroundColor: null,
      decoration: decorations.isEmpty ? TextDecoration.none : TextDecoration.combine(decorations),
      decorationColor: widget.accentColor.withValues(alpha: 0.6),
    );

    return TextSpan(
      text: item.text,
      style: effectiveStyle,
      recognizer: hasLink
          ? (TapGestureRecognizer()..onTap = () => _handleLinkTap(item.linkUrl))
          : null,
    );
  }

  Color? _parseHexColor(String hex) {
    final clean = hex.trim().replaceAll('#', '');
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      return val != null ? Color(val) : null;
    }
    if (clean.length == 3) {
      final r = clean[0] * 2;
      final g = clean[1] * 2;
      final b = clean[2] * 2;
      final val = int.tryParse('FF$r$g$b', radix: 16);
      return val != null ? Color(val) : null;
    }
    return null;
  }
}

class _EditBioBottomSheet extends StatefulWidget {
  final String initialBio;
  final Color accentColor;
  final Future<bool> Function(String newBio) onSave;

  static const String heroClubTemplate = '''~~~### 🌸 Welcome to My AniList Profile 🌸~~~
> **"Even in full bloom, we walk together!"**

__Now Watching / Reading:__
- Favorite Genre: Drama, Slice of Life, Magical Girl
- Check out my top picks in the **Favorites** tab!''';

  static const String animeCardTemplate = '''~~~__Currently Obsessed With__~~~
img220(https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx20800-7IAW762FbSFU.png)

> Feel free to drop a comment or follow!''';

  static const String minimalTemplate = '''Hi there! Thanks for visiting my profile.
~!Current favorite quote goes here!~''';

  const _EditBioBottomSheet({
    required this.initialBio,
    required this.accentColor,
    required this.onSave,
  });

  @override
  State<_EditBioBottomSheet> createState() => _EditBioBottomSheetState();
}

class _EditBioBottomSheetState extends State<_EditBioBottomSheet> {
  late final TextEditingController _controller;
  bool _isPreview = false;
  bool _isSaving = false;

  Color get _fgOnAccent =>
      widget.accentColor.computeLuminance() > 0.55 ? Colors.black : Colors.white;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialBio);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _wrapSelection(String prefix, String suffix, {String placeholder = 'text'}) {
    HapticFeedback.selectionClick();
    final value = _controller.value;
    final text = value.text;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;

    final selected = start < end ? text.substring(start, end) : placeholder;
    final inserted = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, inserted);
    final cursorOffset = start + prefix.length;
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: cursorOffset,
        extentOffset: cursorOffset + selected.length,
      ),
    );
  }

  /// Wraps the entire current line (so ~~~center~~~, ###, > always sit cleanly around inline styles).
  void _applyLineFormat(String prefix, String suffix, {String placeholder = 'text'}) {
    HapticFeedback.selectionClick();
    final value = _controller.value;
    final text = value.text;
    final sel = value.selection;
    final cursor = sel.isValid ? sel.start : text.length;

    if (text.isEmpty) {
      final inserted = '$prefix$placeholder$suffix';
      _controller.value = TextEditingValue(
        text: inserted,
        selection: TextSelection(
          baseOffset: prefix.length,
          extentOffset: prefix.length + placeholder.length,
        ),
      );
      return;
    }

    final lineStart = text.lastIndexOf('\n', (cursor - 1).clamp(0, text.length)) + 1;
    final rawEnd = text.indexOf('\n', cursor.clamp(0, text.length));
    final lineEnd = rawEnd == -1 ? text.length : rawEnd;
    final lineText = text.substring(lineStart, lineEnd);
    final body = lineText.isEmpty ? placeholder : lineText;
    final replaced = '$prefix$body$suffix';
    final nextText = text.replaceRange(lineStart, lineEnd, replaced);
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: lineStart + prefix.length,
        extentOffset: lineStart + prefix.length + body.length,
      ),
    );
  }

  Widget _buildModeTab(String label, {required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? widget.accentColor : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: AppTypography.style(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.appTextSecondary,
          ),
        ),
      ),
    );
  }

  Future<void> _promptInsertMedia({
    required String title,
    required String urlHint,
    required String Function(String url, String label) formatBuilder,
    bool askLabel = false,
    bool isYoutube = false,
  }) async {
    final result = await showDialog<({String url, String label})>(
      context: context,
      builder: (_) => _BioLinkInputDialog(
        title: title,
        urlHint: urlHint,
        askLabel: askLabel,
        isYoutube: isYoutube,
        accentColor: widget.accentColor,
        fgOnAccent: _fgOnAccent,
      ),
    );
    if (result != null && result.url.isNotEmpty) {
      final rawInput = result.url;
      final resolvedUrl = isYoutube
          ? (YoutubeUrlUtil.extractVideoId(rawInput) ?? rawInput)
          : rawInput;
      final snippet = formatBuilder(
        resolvedUrl,
        result.label.isEmpty ? 'Link' : result.label,
      );
      _wrapSelection(snippet, '', placeholder: '');
    }
  }

  Future<void> _applyStarterTemplate(String template) async {
    HapticFeedback.selectionClick();
    if (_controller.text.trim().isEmpty) {
      setState(() => _controller.text = template);
      return;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appSurface,
        title: const Text('Apply Starter Template?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Replace your current draft with this template?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.accentColor,
              foregroundColor: _fgOnAccent,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (replace == true && mounted) {
      setState(() => _controller.text = template);
    }
  }

  Widget _buildFormatToolChip({
    required String label,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: context.appInputSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.appBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13.5, color: widget.accentColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: AppTypography.style(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: context.appTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _isSaving = true);
    final ok = await widget.onSave(_controller.text);
    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        constraints: BoxConstraints(maxHeight: (screenH - bottomInset) * 0.88),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.appBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit AniList Bio',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 32,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: context.appInputSurface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildModeTab(
                        'Write',
                        selected: !_isPreview,
                        onTap: () => setState(() => _isPreview = false),
                      ),
                      _buildModeTab(
                        'Preview',
                        selected: _isPreview,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() => _isPreview = true);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (!_isPreview) ...[
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildFormatToolChip(
                      label: 'B',
                      onTap: () => _wrapSelection('__', '__', placeholder: 'bold text'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'I',
                      onTap: () => _wrapSelection('_', '_', placeholder: 'italic text'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'H3',
                      onTap: () => _applyLineFormat('### ', '', placeholder: 'Heading'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'Center',
                      icon: Icons.format_align_center_rounded,
                      onTap: () => _applyLineFormat('~~~', '~~~', placeholder: 'centered text'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'Quote',
                      icon: Icons.format_quote_rounded,
                      onTap: () => _applyLineFormat('> ', '', placeholder: 'quoted text'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'Image',
                      icon: Icons.image_outlined,
                      onTap: () => _promptInsertMedia(
                        title: 'Insert Image',
                        urlHint: 'https://example.com/image.png',
                        formatBuilder: (url, _) => 'img220($url)',
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'Link',
                      icon: Icons.link_rounded,
                      onTap: () => _promptInsertMedia(
                        title: 'Insert Link',
                        urlHint: 'https://anilist.co',
                        askLabel: true,
                        formatBuilder: (url, label) => '[$label]($url)',
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'Spoiler',
                      icon: Icons.visibility_off_outlined,
                      onTap: () => _wrapSelection('~!', '!~', placeholder: 'spoiler'),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'WebM',
                      icon: Icons.videocam_outlined,
                      onTap: () => _promptInsertMedia(
                        title: 'Insert WebM Video',
                        urlHint: 'https://example.com/clip.webm',
                        formatBuilder: (url, _) => 'webm($url)',
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: 'YT',
                      icon: Icons.smart_display_outlined,
                      onTap: () => _promptInsertMedia(
                        title: 'Insert YouTube Video',
                        urlHint: 'https://youtu.be/... or Video ID',
                        isYoutube: true,
                        formatBuilder: (url, _) => 'youtube($url)',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 28,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Center(
                      child: Text(
                        'Templates: ',
                        style: AppTypography.style(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: context.appTextMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _buildFormatToolChip(
                      label: '🌸 Hero Club',
                      onTap: () => _applyStarterTemplate(
                        _EditBioBottomSheet.heroClubTemplate,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: '🎴 Anime Card',
                      onTap: () => _applyStarterTemplate(
                        _EditBioBottomSheet.animeCardTemplate,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildFormatToolChip(
                      label: '✨ Minimal',
                      onTap: () => _applyStarterTemplate(
                        _EditBioBottomSheet.minimalTemplate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Flexible(
              child: _isPreview
                  ? Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 150),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.appInputSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Scrollbar(
                        child: SingleChildScrollView(
                          child: _controller.text.trim().isEmpty
                              ? Text(
                                  'Nothing to preview yet. Switch to Write and type your bio!',
                                  style: AppTypography.style(
                                    fontSize: 12.5,
                                    color: context.appTextMuted,
                                  ),
                                )
                              : AniListBioWidget(
                                  bio: _controller.text,
                                  accentColor: widget.accentColor,
                                  isOwn: false,
                                  alwaysExpanded: true,
                                ),
                        ),
                      ),
                    )
                  : TextField(
                      controller: _controller,
                      maxLines: 8,
                      minLines: 5,
                      onChanged: (_) => setState(() {}),
                      style: AppTypography.style(
                        fontSize: 13,
                        color: context.appTextPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Supports AniList Markdown, ~~~center~~~, img220(url), webm(url), youtube(url)',
                        hintStyle: AppTypography.style(
                          fontSize: 12,
                          color: context.appTextMuted,
                        ),
                        filled: true,
                        fillColor: context.appInputSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: context.appBorder),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${_controller.text.length} chars',
                  style: AppTypography.style(
                    fontSize: 11,
                    color: context.appTextMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_controller.text.isNotEmpty)
                  TextButton(
                    onPressed: _isSaving ? null : () => setState(() => _controller.clear()),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.appTextSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: _fgOnAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: _isSaving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _fgOnAccent),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  _isSaving ? 'Saving Bio...' : 'Save Bio to AniList',
                  style: AppTypography.style(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _fgOnAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BioLinkInputDialog extends StatefulWidget {
  final String title;
  final String urlHint;
  final bool askLabel;
  final bool isYoutube;
  final Color accentColor;
  final Color fgOnAccent;

  const _BioLinkInputDialog({
    required this.title,
    required this.urlHint,
    required this.askLabel,
    required this.isYoutube,
    required this.accentColor,
    required this.fgOnAccent,
  });

  @override
  State<_BioLinkInputDialog> createState() => _BioLinkInputDialogState();
}

class _BioLinkInputDialogState extends State<_BioLinkInputDialog> {
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _labelCtrl = TextEditingController();

  @override
  void dispose() {
    _urlCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop((
      url: _urlCtrl.text.trim(),
      label: _labelCtrl.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final detectedYtId =
        widget.isYoutube ? YoutubeUrlUtil.extractVideoId(_urlCtrl.text) : null;
    return AlertDialog(
      backgroundColor: context.appSurface,
      title: Text(
        widget.title,
        style: AppTypography.style(fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.askLabel) ...[
            TextField(
              controller: _labelCtrl,
              decoration: InputDecoration(
                labelText: 'Link Text',
                hintText: 'My Link',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _urlCtrl,
            autofocus: true,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (widget.isYoutube) setState(() {});
            },
            decoration: InputDecoration(
              labelText: widget.isYoutube ? 'YouTube URL or Video ID' : 'URL',
              hintText: widget.urlHint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          if (widget.isYoutube && detectedYtId != null) ...[
            const SizedBox(height: 6),
            Text(
              '✓ Detected Video ID: $detectedYtId',
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: widget.accentColor,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.accentColor,
            foregroundColor: widget.fgOnAccent,
          ),
          child: const Text('Insert', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
