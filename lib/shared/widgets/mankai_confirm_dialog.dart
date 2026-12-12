import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Shared confirmation dialog preserving [ThemeData.dialogTheme] borders
/// across Light, Dark, and YuYuYu • Mankai themes while keeping button
/// styling and contrast consistent.
Future<bool> showMankaiConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  bool isDestructive = false,
  Color? confirmColor,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      final bg = confirmColor ??
          (isDestructive ? AppColors.statusDropped : dialogCtx.appAccent);
      final fg = isDestructive && confirmColor == null
          ? Colors.white
          : AppColors.foregroundOn(bg);

      return AlertDialog(
        backgroundColor: dialogCtx.appSurface,
        title: Text(
          title,
          style: TextStyle(
            fontFamily: 'Overpass',
            fontWeight: FontWeight.w800,
            color: dialogCtx.appTextPrimary,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            fontFamily: 'Overpass',
            color: dialogCtx.appTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(
              cancelLabel,
              style: TextStyle(
                color: dialogCtx.appTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: bg,
              foregroundColor: fg,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    },
  );
  return result == true;
}
