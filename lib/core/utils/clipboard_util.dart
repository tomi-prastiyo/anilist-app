import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';

/// Centralized clipboard helper ensuring consistent haptics and feedback.
class ClipboardUtil {
  ClipboardUtil._();

  /// Copies [text] to the system clipboard and displays a themed SnackBar.
  ///
  /// Does nothing when [text] is blank after trimming.
  static Future<bool> copy(
    BuildContext context,
    String text, {
    String? label,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: trimmed));
    if (!context.mounted) return true;

    final accent = context.appAccent;
    final fg = AppColors.foregroundOn(accent);
    final message = (label != null && label.trim().isNotEmpty)
        ? 'Copied ${label.trim()} to clipboard'
        : 'Copied to clipboard';

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 17, color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    return true;
  }
}
