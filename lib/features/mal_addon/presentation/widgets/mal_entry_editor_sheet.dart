import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/mal_api_client.dart';
import '../../data/mal_models.dart';
import '../../data/mal_sync_mapper.dart';

class MalEntryEditorResult {
  final MalListEntry? savedEntry;
  final bool deleted;

  const MalEntryEditorResult({this.savedEntry, this.deleted = false});
}

Future<MalEntryEditorResult?> showMalEntryEditorSheet(
  BuildContext context, {
  required MalListEntry entry,
}) {
  return showModalBottomSheet<MalEntryEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MalEntryEditorBottomSheet(entry: entry),
  );
}

/// Direct MyAnimeList entry editor for MAL-only tracking and catalog items.
class MalEntryEditorBottomSheet extends ConsumerStatefulWidget {
  final MalListEntry entry;

  const MalEntryEditorBottomSheet({super.key, required this.entry});

  @override
  ConsumerState<MalEntryEditorBottomSheet> createState() =>
      _MalEntryEditorBottomSheetState();
}

class _MalEntryEditorBottomSheetState
    extends ConsumerState<MalEntryEditorBottomSheet> {
  static const Color _malBlue = Color(0xFF2E51A2);

  late String _status;
  late bool _isRepeating;
  late int _progress;
  late int _progressVolumes;
  late int _score;
  late int _repeat;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _status = e.listStatus?.isNotEmpty == true
        ? e.listStatus!
        : (e.isManga ? 'reading' : 'watching');
    _isRepeating = e.isRepeating;
    _progress = e.progress;
    _progressVolumes = e.progressVolumes;
    _score = e.score.clamp(0, 10);
    _repeat = e.repeat;
  }

  List<({String key, String label})> get _statusOptions {
    if (widget.entry.isManga) {
      return const [
        (key: 'reading', label: 'Reading'),
        (key: 'completed', label: 'Completed'),
        (key: 'on_hold', label: 'On Hold'),
        (key: 'dropped', label: 'Dropped'),
        (key: 'plan_to_read', label: 'Plan to Read'),
      ];
    }
    return const [
      (key: 'watching', label: 'Watching'),
      (key: 'completed', label: 'Completed'),
      (key: 'on_hold', label: 'On Hold'),
      (key: 'dropped', label: 'Dropped'),
      (key: 'plan_to_watch', label: 'Plan to Watch'),
    ];
  }

  Future<void> _promptNumber({
    required String title,
    required int currentValue,
    required int? maxValue,
    required ValueChanged<int> onConfirmed,
  }) async {
    final nextVal = await showDialog<int>(
      context: context,
      builder: (_) => _MalNumericInputDialog(
        title: title,
        currentValue: currentValue,
        maxValue: maxValue,
      ),
    );
    if (nextVal != null && mounted) {
      onConfirmed(nextVal);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final isManga = widget.entry.isManga;
      final fields = <String, dynamic>{
        'status': _status,
        'score': _score.clamp(0, 10),
        isManga ? 'num_chapters_read' : 'num_watched_episodes': _progress,
        isManga ? 'is_rereading' : 'is_rewatching': _isRepeating,
        isManga ? 'num_times_reread' : 'num_times_rewatched': _repeat,
      };
      if (isManga) {
        fields['num_volumes_read'] = _progressVolumes;
      }

      await ref.read(malApiClientProvider).updateMediaListStatus(
            isManga: isManga,
            malId: widget.entry.malId,
            fields: fields,
          );

      final updated = widget.entry.copyWith(
        listStatus: _status,
        score: _score,
        progress: _progress,
        progressVolumes: _progressVolumes,
        isRepeating: _isRepeating,
        repeat: _repeat,
      );
      if (mounted) {
        Navigator.of(context).pop(MalEntryEditorResult(savedEntry: updated));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to update MAL entry: $e'),
              backgroundColor: AppColors.statusDropped,
            ),
          );
      }
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.appSurface,
        title: const Text('Remove from MyAnimeList?'),
        content: Text(
          'Remove "${widget.entry.title}" from your MyAnimeList list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDropped,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(malApiClientProvider).deleteMediaListStatus(
            isManga: widget.entry.isManga,
            malId: widget.entry.malId,
          );
      if (mounted) {
        Navigator.of(context).pop(const MalEntryEditorResult(deleted: true));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to delete MAL entry: $e'),
              backgroundColor: AppColors.statusDropped,
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final maxProg = e.maxProgress;
    final maxVols = e.totalVolumes;
    final accent = context.appAccent;

    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: context.appBorder),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.appBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: _malBlue.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'MAL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF6B98FF),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                if (e.isInList)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.statusDropped,
                    ),
                    tooltip: 'Remove from MAL',
                    onPressed: _isSaving ? null : _delete,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'STATUS',
              style: AppTypography.style(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.appTextMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _statusOptions.map((opt) {
                final selected = _status == opt.key;
                return ChoiceChip(
                  label: Text(opt.label),
                  selected: selected,
                  selectedColor: accent.withValues(alpha: 0.22),
                  labelStyle: AppTypography.style(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? accent : context.appTextSecondary,
                  ),
                  onSelected: (_) => setState(() {
                    _status = opt.key;
                    if (_status == 'completed' && maxProg != null && maxProg > 0) {
                      _progress = maxProg;
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isRepeating,
              activeTrackColor: accent,
              title: Text(
                e.isManga ? 'Currently Rereading' : 'Currently Rewatching',
                style: AppTypography.style(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.appTextPrimary,
                ),
              ),
              onChanged: (v) => setState(() => _isRepeating = v),
            ),
            const SizedBox(height: 8),
            _StepperRow(
              label: e.isManga ? 'Chapters Read' : 'Episodes Watched',
              valueText:
                  maxProg != null && maxProg > 0 ? '$_progress / $maxProg' : '$_progress',
              onDecrement: _progress > 0 ? () => setState(() => _progress--) : null,
              onIncrement: (maxProg == null || maxProg == 0 || _progress < maxProg)
                  ? () => setState(() => _progress++)
                  : null,
              onTapValue: () => _promptNumber(
                title: e.isManga ? 'Chapters Read' : 'Episodes Watched',
                currentValue: _progress,
                maxValue: maxProg,
                onConfirmed: (v) => setState(() => _progress = v),
              ),
            ),
            if (e.isManga) ...[
              const SizedBox(height: 10),
              _StepperRow(
                label: 'Volumes Read',
                valueText: maxVols != null && maxVols > 0
                    ? '$_progressVolumes / $maxVols'
                    : '$_progressVolumes',
                onDecrement: _progressVolumes > 0
                    ? () => setState(() => _progressVolumes--)
                    : null,
                onIncrement: (maxVols == null || maxVols == 0 || _progressVolumes < maxVols)
                    ? () => setState(() => _progressVolumes++)
                    : null,
                onTapValue: () => _promptNumber(
                  title: 'Volumes Read',
                  currentValue: _progressVolumes,
                  maxValue: maxVols,
                  onConfirmed: (v) => setState(() => _progressVolumes = v),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SCORE (0–10)',
                  style: AppTypography.style(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: context.appTextMuted,
                  ),
                ),
                Text(
                  _score == 0 ? 'Unscored' : '$_score / 10',
                  style: AppTypography.style(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _score == 0 ? context.appTextMuted : accent,
                  ),
                ),
              ],
            ),
            Slider(
              value: _score.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              activeColor: accent,
              label: _score == 0 ? 'Unscored' : '$_score',
              onChanged: (v) => setState(() => _score = v.round()),
            ),
            _StepperRow(
              label: e.isManga ? 'Times Reread' : 'Times Rewatched',
              valueText: '$_repeat',
              onDecrement: _repeat > 0 ? () => setState(() => _repeat--) : null,
              onIncrement: () => setState(() => _repeat++),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _malBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save to MyAnimeList (${MalSyncMapper.formatMalStatusLabel(_status, isManga: e.isManga, isRepeating: _isRepeating)})',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onTapValue;

  const _StepperRow({
    required this.label,
    required this.valueText,
    this.onDecrement,
    this.onIncrement,
    this.onTapValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.style(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.appTextPrimary,
            ),
          ),
        ),
        IconButton(
          onPressed: onDecrement,
          icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
          color: context.appTextSecondary,
          visualDensity: VisualDensity.compact,
        ),
        InkWell(
          onTap: onTapValue,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.appInputSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.appBorder),
            ),
            child: Text(
              valueText,
              style: AppTypography.style(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: context.appTextPrimary,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onIncrement,
          icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
          color: context.appAccent,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _MalNumericInputDialog extends StatefulWidget {
  final String title;
  final int currentValue;
  final int? maxValue;

  const _MalNumericInputDialog({
    required this.title,
    required this.currentValue,
    required this.maxValue,
  });

  @override
  State<_MalNumericInputDialog> createState() => _MalNumericInputDialogState();
}

class _MalNumericInputDialogState extends State<_MalNumericInputDialog> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    final initial = '${widget.currentValue}';
    _textCtrl = TextEditingController(text: initial);
    _textCtrl.selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_textCtrl.text.trim()) ?? widget.currentValue;
    final maxVal = widget.maxValue;
    final clamped = (maxVal != null && maxVal > 0)
        ? parsed.clamp(0, maxVal)
        : (parsed < 0 ? 0 : parsed);
    Navigator.of(context).pop(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final maxVal = widget.maxValue;
    final hasPositiveMax = maxVal != null && maxVal > 0;
    return AlertDialog(
      backgroundColor: context.appSurface,
      title: Text(widget.title),
      content: TextField(
        controller: _textCtrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          hintText: hasPositiveMax ? '0 - $maxVal' : '0+',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
