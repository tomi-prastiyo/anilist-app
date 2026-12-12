import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../../../shared/widgets/mankai_confirm_dialog.dart';
import '../../data/mal_api_client.dart';
import '../../data/mal_models.dart';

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
    final confirmed = await showMankaiConfirmDialog(
      context: context,
      title: 'Remove from MyAnimeList?',
      message: 'Remove "${widget.entry.title}" from your MyAnimeList list?',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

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
    final onAccent = AppColors.foregroundOn(accent);
    final malBadgeFg = context.isDark ? const Color(0xFF8DB2FF) : _malBlue;

    return MankaiBottomSheet(
      maxHeightFraction: 0.88,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sticky Top Header (matching AniList MediaEditorBottomSheet)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: _malBlue.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'MAL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: malBadgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(
                      fontSize: 16,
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
                    visualDensity: VisualDensity.compact,
                    onPressed: _isSaving ? null : _delete,
                  ),
                const SizedBox(width: 4),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: onAccent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: onAccent,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: context.appBorder, height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status',
                    style: AppTypography.style(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.appTextSecondary,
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
                        showCheckmark: false,
                        selectedColor: accent,
                        backgroundColor: context.appInputSurface,
                        side: BorderSide(
                          color: selected ? accent : context.appBorder,
                        ),
                        labelStyle: AppTypography.style(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected
                              ? onAccent
                              : context.appTextSecondary,
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _status = opt.key;
                            if (_status == 'completed' &&
                                maxProg != null &&
                                maxProg > 0) {
                              _progress = maxProg;
                            }
                          });
                        },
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
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _isRepeating = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  _StepperCard(
                    label: e.isManga ? 'Chapters Read' : 'Episodes Watched',
                    currentValue: _progress,
                    maxValue: maxProg,
                    onDecrement: _progress > 0
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _progress--);
                          }
                        : null,
                    onIncrement: (maxProg == null ||
                            maxProg == 0 ||
                            _progress < maxProg)
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _progress++);
                          }
                        : null,
                    onMaxTap: (maxProg != null &&
                            maxProg > 0 &&
                            _progress < maxProg)
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _progress = maxProg);
                          }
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
                    _StepperCard(
                      label: 'Volumes Read',
                      currentValue: _progressVolumes,
                      maxValue: maxVols,
                      onDecrement: _progressVolumes > 0
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _progressVolumes--);
                            }
                          : null,
                      onIncrement: (maxVols == null ||
                              maxVols == 0 ||
                              _progressVolumes < maxVols)
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _progressVolumes++);
                            }
                          : null,
                      onMaxTap: (maxVols != null &&
                              maxVols > 0 &&
                              _progressVolumes < maxVols)
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _progressVolumes = maxVols);
                            }
                          : null,
                      onTapValue: () => _promptNumber(
                        title: 'Volumes Read',
                        currentValue: _progressVolumes,
                        maxValue: maxVols,
                        onConfirmed: (v) =>
                            setState(() => _progressVolumes = v),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Score (0–10)',
                        style: AppTypography.style(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.appTextSecondary,
                        ),
                      ),
                      Text(
                        _score == 0 ? 'No Score' : '$_score / 10',
                        style: AppTypography.style(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: _score == 0 ? context.appTextMuted : accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: _score > 0
                            ? () {
                                HapticFeedback.selectionClick();
                                setState(() => _score--);
                              }
                            : null,
                        constraints:
                            const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.remove_rounded, size: 18),
                      ),
                      Expanded(
                        child: Slider(
                          value: _score.toDouble(),
                          min: 0,
                          max: 10,
                          divisions: 10,
                          activeColor: accent,
                          inactiveColor: context.appBorder,
                          label: _score == 0 ? 'No Score' : '$_score',
                          onChanged: (v) => setState(() => _score = v.round()),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: _score < 10
                            ? () {
                                HapticFeedback.selectionClick();
                                setState(() => _score++);
                              }
                            : null,
                        constraints:
                            const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          backgroundColor: accent.withValues(alpha: 0.16),
                          foregroundColor: accent,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _StepperCard(
                    label: e.isManga ? 'Times Reread' : 'Times Rewatched',
                    currentValue: _repeat,
                    onDecrement: _repeat > 0
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _repeat--);
                          }
                        : null,
                    onIncrement: () {
                      HapticFeedback.selectionClick();
                      setState(() => _repeat++);
                    },
                    onTapValue: () => _promptNumber(
                      title: e.isManga ? 'Times Reread' : 'Times Rewatched',
                      currentValue: _repeat,
                      maxValue: null,
                      onConfirmed: (v) => setState(() => _repeat = v),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperCard extends StatelessWidget {
  final String label;
  final int currentValue;
  final int? maxValue;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onMaxTap;
  final VoidCallback onTapValue;

  const _StepperCard({
    required this.label,
    required this.currentValue,
    this.maxValue,
    this.onDecrement,
    this.onIncrement,
    this.onMaxTap,
    required this.onTapValue,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final hasMax = maxValue != null && maxValue! > 0;
    final valueText = hasMax ? '$currentValue / $maxValue' : '$currentValue';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appInputSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.style(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.appTextSecondary,
                  ),
                ),
              ),
              if (onMaxTap != null)
                GestureDetector(
                  onTap: onMaxTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      'Max',
                      style: AppTypography.style(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: onDecrement,
                constraints:
                    const BoxConstraints.tightFor(width: 34, height: 34),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: onTapValue,
                  child: Center(
                    child: Text(
                      valueText,
                      style: AppTypography.style(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                        decoration: TextDecoration.underline,
                        decorationColor: context.appBorder,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: onIncrement,
                constraints:
                    const BoxConstraints.tightFor(width: 34, height: 34),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: accent.withValues(alpha: 0.16),
                  foregroundColor: accent,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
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
    final accent = context.appAccent;
    return AlertDialog(
      backgroundColor: context.appSurface,
      title: Text(
        widget.title,
        style: AppTypography.style(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: context.appTextPrimary,
        ),
      ),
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
          child: Text(
            'Cancel',
            style: TextStyle(color: context.appTextSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: AppColors.foregroundOn(accent),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Apply',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
