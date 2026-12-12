import 'package:flutter/material.dart';
import '../../../../shared/widgets/mankai_confirm_dialog.dart';

/// Shared confirmation prompt for deleting the signed-in user's activity.
Future<bool> showDeleteActivityConfirmDialog(BuildContext context) {
  return showMankaiConfirmDialog(
    context: context,
    title: 'Delete Activity?',
    message: 'This activity will be permanently removed from AniList.',
    confirmLabel: 'Delete',
    isDestructive: true,
  );
}
