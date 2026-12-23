import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/clipboard_util.dart';

/// Labelled row whose value can be copied with a single tap.
class CopyableTextRow extends StatelessWidget {
  final String label;
  final String value;
  final String? copyLabel;
  final double labelWidth;

  const CopyableTextRow({
    super.key,
    required this.label,
    required this.value,
    this.copyLabel,
    this.labelWidth = 70,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveCopyLabel = copyLabel ?? '$label title';
    return Tooltip(
      message: 'Copy $effectiveCopyLabel',
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => ClipboardUtil.copy(
          context,
          value,
          label: effectiveCopyLabel,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.appTextSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: context.appTextMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact chip that copies its text value on a single tap.
class CopyableChip extends StatelessWidget {
  final String text;
  final String? copyLabel;

  const CopyableChip({
    super.key,
    required this.text,
    this.copyLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Copy ${copyLabel ?? text}',
      child: Material(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => ClipboardUtil.copy(
            context,
            text,
            label: copyLabel ?? '"$text"',
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.appBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Icon(
                  Icons.copy_rounded,
                  size: 12,
                  color: context.appTextMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Subtle header icon button for copying a section's text in one tap.
class CopyIconButton extends StatelessWidget {
  final String text;
  final String label;
  final String? tooltip;
  final Color? color;
  final double size;

  const CopyIconButton({
    super.key,
    required this.text,
    required this.label,
    this.tooltip,
    this.color,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip ?? 'Copy $label',
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      visualDensity: VisualDensity.compact,
      icon: Icon(
        Icons.copy_rounded,
        size: size,
        color: color ?? context.appTextMuted,
      ),
      onPressed: () => ClipboardUtil.copy(context, text, label: label),
    );
  }
}
