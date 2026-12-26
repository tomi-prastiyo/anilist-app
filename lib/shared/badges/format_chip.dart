import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';

class FormatChip extends StatelessWidget {
  final String format;
  final double fontSize;
  final bool overImage;

  const FormatChip({
    super.key,
    required this.format,
    this.fontSize = 10.0,
    this.overImage = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final bgColor = overImage
        ? Colors.black.withValues(alpha: 0.78)
        : accent.withValues(alpha: 0.14);
    final borderColor = overImage
        ? Colors.white.withValues(alpha: 0.16)
        : accent.withValues(alpha: 0.35);
    final textColor = overImage
        ? (context.isAnimeTheme ? accent : AppColors.brandBlue)
        : accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.borderRadius4,
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Text(
        format.replaceAll('_', ' '),
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
