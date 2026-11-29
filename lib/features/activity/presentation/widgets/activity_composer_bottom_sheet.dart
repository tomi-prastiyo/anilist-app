import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/anilist_bio_widget.dart';
import '../../data/activity_repository.dart';

/// Modal bottom sheet to create a new AniList [TextActivity] status post or
/// edit an existing status post with markdown/spoiler toolbar & live preview.
class ActivityComposerBottomSheet extends ConsumerStatefulWidget {
  final int? initialActivityId;
  final String? initialText;
  final Color accentColor;

  const ActivityComposerBottomSheet({
    super.key,
    this.initialActivityId,
    this.initialText,
    required this.accentColor,
  });

  @override
  ConsumerState<ActivityComposerBottomSheet> createState() =>
      _ActivityComposerBottomSheetState();
}

class _ActivityComposerBottomSheetState
    extends ConsumerState<ActivityComposerBottomSheet> {
  late final TextEditingController _controller;
  bool _isPreview = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialActivityId != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText ?? '');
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
    final replacement = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(
        offset: start + prefix.length + selected.length + suffix.length,
      ),
    );
  }

  Future<void> _submit() async {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    HapticFeedback.lightImpact();

    try {
      final saved = await ref.read(activityRepositoryProvider).saveTextActivity(
            id: widget.initialActivityId,
            text: trimmed,
          );
      if (saved.isEmpty) {
        throw Exception('Empty response from AniList');
      }
      ref.read(activityMutatedRevisionProvider.notifier).state++;
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to post status: $e'),
          backgroundColor: AppColors.statusDropped,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final fgOnAccent =
        accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.p16,
        12,
        AppSpacing.p16,
        bottomInset + 16,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.35)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: context.appBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isEditing ? Icons.edit_note_rounded : Icons.edit_square,
                  size: 17,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Status' : 'New Status Post',
                  style: AppTypography.style(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              Container(
                height: 30,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: context.appInputSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.appBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _modeButton('Write', !_isPreview, accent, () {
                      setState(() => _isPreview = false);
                    }),
                    _modeButton('Preview', _isPreview, accent, () {
                      setState(() => _isPreview = true);
                    }),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (!_isPreview) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _formatChip(
                    icon: Icons.format_bold_rounded,
                    label: 'Bold',
                    onTap: () => _wrapSelection('__', '__', placeholder: 'bold'),
                  ),
                  const SizedBox(width: 6),
                  _formatChip(
                    icon: Icons.format_italic_rounded,
                    label: 'Italic',
                    onTap: () => _wrapSelection('*', '*', placeholder: 'italic'),
                  ),
                  const SizedBox(width: 6),
                  _formatChip(
                    icon: Icons.visibility_off_outlined,
                    label: 'Spoiler',
                    onTap: () => _wrapSelection('~!', '!~', placeholder: 'spoiler'),
                  ),
                  const SizedBox(width: 6),
                  _formatChip(
                    icon: Icons.link_rounded,
                    label: 'Link',
                    onTap: () =>
                        _wrapSelection('[', '](https://anilist.co)', placeholder: 'title'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: AppTypography.style(
                fontSize: 13.5,
                height: 1.45,
                color: context.appTextPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Share an anime thought, episode reaction, or quote...',
                hintStyle: AppTypography.style(
                  fontSize: 13,
                  color: context.appTextMuted,
                ),
                filled: true,
                fillColor: context.appInputSurface,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.appBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.appBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 1.5),
                ),
              ),
            ),
          ] else
            Container(
              constraints: const BoxConstraints(minHeight: 112, maxHeight: 240),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.appInputSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.appBorder),
              ),
              child: _controller.text.trim().isEmpty
                  ? Center(
                      child: Text(
                        'Nothing to preview yet.',
                        style: AppTypography.style(
                          fontSize: 12.5,
                          color: context.appTextMuted,
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      child: AniListBioWidget(
                        bio: _controller.text,
                        accentColor: accent,
                        alwaysExpanded: true,
                      ),
                    ),
            ),

          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${_controller.text.trim().length} chars',
                style: AppTypography.style(
                  fontSize: 11.5,
                  color: context.appTextMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: context.appTextSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: (_isSubmitting || _controller.text.trim().isEmpty)
                    ? null
                    : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: fgOnAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _isSubmitting
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: fgOnAccent,
                        ),
                      )
                    : Icon(
                        _isEditing ? Icons.check_rounded : Icons.send_rounded,
                        size: 16,
                      ),
                label: Text(
                  _isEditing ? 'Save Changes' : 'Post Status',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeButton(
    String label,
    bool selected,
    Color accent,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? context.appSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? accent : context.appTextSecondary,
          ),
        ),
      ),
    );
  }

  Widget _formatChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: context.appInputSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.appBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: widget.accentColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.style(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.appTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
