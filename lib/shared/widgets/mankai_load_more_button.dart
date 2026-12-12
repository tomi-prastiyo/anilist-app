import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Shared full-width Load More button aligned with Activity & Home feed styling.
class MankaiLoadMoreButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool hasMore;
  final String? endLabel;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  const MankaiLoadMoreButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.hasMore = true,
    this.endLabel,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAccent = accentColor ?? context.appAccent;

    if (!hasMore) {
      final resolvedEnd = endLabel?.trim() ?? '';
      if (resolvedEnd.isEmpty) return const SizedBox.shrink();
      return Center(
        child: Padding(
          padding: padding,
          child: Text(
            resolvedEnd,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.appTextSecondary.withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: context.appSurface,
            side: BorderSide(color: resolvedAccent.withValues(alpha: 0.3)),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: isLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: resolvedAccent,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: resolvedAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: resolvedAccent,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
