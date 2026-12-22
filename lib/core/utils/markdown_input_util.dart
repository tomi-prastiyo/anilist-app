import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared text-selection helpers for Markdown / AniList bio editors.
class MarkdownInputUtil {
  MarkdownInputUtil._();

  /// Wraps the current selection (or [placeholder]) with [prefix] and [suffix].
  static void wrapSelection(
    TextEditingController controller,
    String prefix,
    String suffix, {
    String placeholder = 'text',
    bool selectInserted = false,
  }) {
    HapticFeedback.selectionClick();
    final value = controller.value;
    final text = value.text;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;

    final selected = start < end ? text.substring(start, end) : placeholder;
    final replacement = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    final innerStart = start + prefix.length;

    controller.value = TextEditingValue(
      text: nextText,
      selection: selectInserted
          ? TextSelection(
              baseOffset: innerStart,
              extentOffset: innerStart + selected.length,
            )
          : TextSelection.collapsed(
              offset: innerStart + selected.length + suffix.length,
            ),
    );
  }
}
