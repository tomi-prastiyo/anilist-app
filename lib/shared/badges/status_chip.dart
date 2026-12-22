import 'package:flutter/material.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/media_status_util.dart';
import '../../core/utils/text_util.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusChip({
    super.key,
    required this.status,
    this.fontSize = 10.0,
  });

  @override
  Widget build(BuildContext context) {
    final color = MediaStatusUtil.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: AppSpacing.borderRadius4,
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.8),
      ),
      child: Text(
        TextUtil.toTitleCase(status),
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
